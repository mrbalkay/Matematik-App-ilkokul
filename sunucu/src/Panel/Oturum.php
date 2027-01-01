<?php
declare(strict_types=1);

namespace Matematik\Panel;

use Matematik\Cekirdek\Kasa;
use Matematik\Cekirdek\Sinir;
use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;
use Matematik\Hizmet\Ayarlar;
use Matematik\Site\Yonlendirici;

/** Yönetici oturumu: sunucuda saklanan opak jeton, 12 saat işlem yapılmayınca biter. Her POST CSRF jetonu ister. */
final class Oturum
{
    public const CEREZ = '__Host-mm_oturum';
    private const GIRIS_CEREZI = '__Host-mm_giris';
    private const BOS_SURE = 43200;
    /** Açık oturum hiç kapanmadan en çok bu kadar sürer */
    private const TAM_SURE = 30 * 86400;

    /** @var array<string,mixed>|null */
    private static ?array $yonetici = null;
    private static int $oturumId = 0;
    private static string $csrf = '';

    public static function ip(): string
    {
        return (string) ($_SERVER['REMOTE_ADDR'] ?? '');
    }

    /** İzinli IP listesi doluysa dışarıdan gelene sitenin olağan 404'ü gösterilir */
    public static function ipDenetle(): void
    {
        $liste = (array) Ayarlar::al('izinli_ip');
        if ($liste !== [] && !IpListesi::iceriyor($liste, self::ip())) {
            Yonlendirici::yok();
            throw new Dur();
        }
    }

    /** @return array<string,mixed>|null */
    public static function yonetici(): ?array
    {
        if (self::$yonetici !== null) {
            return self::$yonetici;
        }
        $jeton = $_COOKIE[self::CEREZ] ?? '';
        if (!is_string($jeton) || strlen($jeton) !== 43) {
            return null;
        }
        $r = Vt::satir(
            'SELECT o.id AS oturum, o.csrf, o.bitis, y.id, y.kullanici, y.totp_gizli IS NOT NULL AS totp, y.son_giris FROM yonetici_oturumlari o JOIN yoneticiler y ON y.id = o.yonetici_id
              WHERE o.jeton_ozet = ? AND o.bitis > UTC_TIMESTAMP() AND o.olusturma > ? AND y.devre_disi = 0',
            [Kasa::ozet($jeton), Zaman::utc(-self::TAM_SURE)]
        );
        if ($r === null) {
            return null;
        }
        if ($r['bitis'] < Zaman::utc(self::BOS_SURE - 300)) {
            Vt::calistir('UPDATE yonetici_oturumlari SET bitis = ? WHERE id = ?', [Zaman::utc(self::BOS_SURE), $r['oturum']]);
        }
        self::$oturumId = (int) $r['oturum'];
        self::$csrf = (string) $r['csrf'];
        return self::$yonetici = ['id' => (int) $r['id'], 'kullanici' => (string) $r['kullanici'], 'totp' => (bool) $r['totp'], 'son_giris' => $r['son_giris']];
    }

    /** Doğruysa true, yanlışsa false; şifre doğru ama iki aşamalı kod eksik ya da yanlışsa "kod" */
    public static function giris(string $ad, string $sifre, string $kod): bool|string
    {
        $ad = mb_substr(strtolower(trim($ad)), 0, 40);
        Sinir::ip('panel-giris', 10, 900);
        // Bütün adreslerin ortak sınırı çok daha yüksektir: adı bilen biri tek adresten yöneticiyi dışarıda bırakamaz
        Sinir::say('panel-giris:' . $ad, 100, 3600);
        $r = Vt::satir('SELECT id, kullanici, sifre, totp_gizli FROM yoneticiler WHERE kullanici = ? AND devre_disi = 0', [$ad]);
        if (!Kasa::sifreDogru($sifre, $r['sifre'] ?? null) || $r === null) {
            // Kayıtlı olmayan ad yazılmaz: kişi yanlışlıkla e-postasını ya da şifresini yazmış olabilir
            self::gunluge('giris.basarisiz', $r['kullanici'] ?? null, $r === null ? 'kayıtlı olmayan ya da kapalı ad' : '');
            return false;
        }
        if ($r['totp_gizli'] !== null) {
            $sayac = Totp::esles((string) $r['totp_gizli'], $kod);
            // Kullanılmış kod ikinci kez geçmez; tek koşullu UPDATE olduğu için aynı anda iki istekten yalnızca biri girer
            if ($sayac === null || Vt::calistir('UPDATE yoneticiler SET totp_sayac = ? WHERE id = ? AND (totp_sayac IS NULL OR totp_sayac < ?)', [$sayac, $r['id'], $sayac])->rowCount() !== 1) {
                self::gunluge('giris.basarisiz', $ad, 'iki aşamalı kod');
                return 'kod';
            }
        }
        Sinir::sifirla('panel-giris:' . $ad, 3600);
        $jeton = Kasa::jeton();
        $csrf = Kasa::jeton();
        $id = Vt::ekle('yonetici_oturumlari', ['yonetici_id' => $r['id'], 'jeton_ozet' => Kasa::ozet($jeton), 'csrf' => $csrf, 'olusturma' => Zaman::utc(), 'bitis' => Zaman::utc(self::BOS_SURE)]);
        Vt::calistir('UPDATE yoneticiler SET son_giris = UTC_TIMESTAMP() WHERE id = ?', [$r['id']]);
        self::cerez(self::CEREZ, $jeton);
        self::cerez(self::GIRIS_CEREZI, '');
        self::$yonetici = ['id' => (int) $r['id'], 'kullanici' => (string) $r['kullanici'], 'totp' => $r['totp_gizli'] !== null, 'son_giris' => null];
        self::$oturumId = $id;
        self::$csrf = $csrf;
        self::gunluge('giris', (string) $r['kullanici']);
        return true;
    }

    public static function cikis(): void
    {
        self::gunluge('cikis', (string) (self::$yonetici['kullanici'] ?? ''));
        Vt::calistir('DELETE FROM yonetici_oturumlari WHERE id = ?', [self::$oturumId]);
        self::cerez(self::CEREZ, '');
        self::$yonetici = null;
    }

    public static function digerleriniKapat(int $yoneticiId): void
    {
        Vt::calistir('DELETE FROM yonetici_oturumlari WHERE yonetici_id = ? AND id <> ?', [$yoneticiId, self::$oturumId]);
    }

    /** Hassas işlemden önce yöneticinin kendi şifresi yeniden istenir */
    public static function sifreOnayi(string $sifre): bool
    {
        Sinir::say('panel-onay:' . (int) self::$yonetici['id'], 10, 900);
        return Kasa::sifreDogru($sifre, (string) Vt::deger('SELECT sifre FROM yoneticiler WHERE id = ?', [self::$yonetici['id']]));
    }

    public static function csrf(): string
    {
        return self::$csrf;
    }

    /** Oturumsuz giriş formunun jetonu: çerez ve form alanı aynı olmalı */
    public static function girisCsrf(): string
    {
        $j = $_COOKIE[self::GIRIS_CEREZI] ?? '';
        if (!is_string($j) || strlen($j) !== 43) {
            $j = Kasa::jeton();
            self::cerez(self::GIRIS_CEREZI, $j);
        }
        return $j;
    }

    public static function csrfDenetle(bool $giris = false): void
    {
        $beklenen = $giris ? ($_COOKIE[self::GIRIS_CEREZI] ?? '') : self::$csrf;
        $gelen = $_POST['csrf'] ?? '';
        if (!is_string($beklenen) || !is_string($gelen) || strlen($beklenen) !== 43 || !hash_equals($beklenen, $gelen)) {
            Gorunum::mesaj('Form yenilenmeli', 'Sayfanın süresi dolmuş. Geri dönüp sayfayı yenileyin, sonra yeniden deneyin.', 400);
            throw new Dur();
        }
    }

    public static function gunluge(string $islem, ?string $hedef = null, string $ayrinti = ''): void
    {
        Vt::ekle('islem_gunlugu', [
            'yonetici_id' => self::$yonetici['id'] ?? null, 'islem' => $islem, 'hedef' => $hedef === null ? null : mb_substr($hedef, 0, 190),
            'ayrinti' => $ayrinti === '' ? null : mb_substr($ayrinti, 0, 1000), 'ip' => self::ip(), 'zaman' => Zaman::utc(),
        ]);
    }

    private static function cerez(string $ad, string $deger): void
    {
        setcookie($ad, $deger, ['expires' => $deger === '' ? 1 : 0, 'path' => '/', 'secure' => true, 'httponly' => true, 'samesite' => 'Strict']);
    }
}
