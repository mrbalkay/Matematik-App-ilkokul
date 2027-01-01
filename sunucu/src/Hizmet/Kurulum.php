<?php
declare(strict_types=1);

namespace Matematik\Hizmet;

use Matematik\Cekirdek\Dogrula;
use Matematik\Cekirdek\Hata;
use Matematik\Cekirdek\Kasa;
use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;

/** Uygulama kurulumları: rastgele numara, kurulum jetonu ve üye bağı */
final class Kurulum
{
    /** POST /kurulum: yeni kurulumu kaydeder ya da (kendi jetonuyla) bilgilerini tazeler. @return string jeton */
    public static function kaydet(\stdClass $v, ?string $jeton): string
    {
        $uuid = Dogrula::uuid($v->kurulum ?? null, 'kurulum');
        if (is_int($v->isletim ?? null)) {
            $v->isletim = (string) $v->isletim;
        }
        $satir = [
            'platform' => Dogrula::biri($v, 'platform', ['android', 'ios', 'web']),
            'surum' => Dogrula::desen($v, 'surum', '/^\d{1,3}\.\d{1,3}\.\d{1,3}(\+\d{1,9})?$/D'),
            'dil' => Dogrula::desen($v, 'dil', '/^[a-z]{2}(-[A-Z]{2})?$/D'),
            // Yalnızca ana sürüm: "14", "iOS 18", "web". Ayrıntılı sürüm cihazı ayırt etmeye yarar; başka metin kabul edilmez.
            'isletim' => Dogrula::desen($v, 'isletim', '/^(((iOS|Android) )?\d{1,3}|web)$/D'),
            'model_turu' => Dogrula::biri($v, 'model_turu', ['telefon', 'tablet', 'web']),
        ];
        $var = Vt::satir('SELECT id, jeton_ozet FROM kurulumlar WHERE uuid = ?', [$uuid]);
        if ($var !== null) {
            if ($jeton === null || !hash_equals((string) $var['jeton_ozet'], Kasa::ozet($jeton))) {
                throw self::numaraDolu();
            }
            Vt::calistir(
                'UPDATE kurulumlar SET platform = ?, surum = ?, dil = ?, isletim = ?, model_turu = ? WHERE id = ?',
                [...array_values($satir), $var['id']]
            );
            return $jeton;
        }
        $jeton = Kasa::jeton();
        try {
            Vt::islem(static function () use ($uuid, $jeton, $satir): void {
                Vt::ekle('kurulumlar', ['uuid' => $uuid, 'jeton_ozet' => Kasa::ozet($jeton)] + $satir + ['ilk' => Zaman::utc(), 'son' => Zaman::utc()]);
                Gunluk::arttir(Zaman::gun(), ['yeni_kurulum' => 1]);
            });
        } catch (\PDOException $e) {
            throw Vt::tekrarMi($e) ? self::numaraDolu() : $e;
        }
        return $jeton;
    }

    private static function numaraDolu(): Hata
    {
        return new Hata(409, 'kurulum_var', 'Bu kurulum numarası kayıtlı. Yeni bir numara üretin.');
    }

    /** @return array<string,mixed>|null */
    public static function bul(?string $jeton): ?array
    {
        return $jeton === null ? null : Vt::satir('SELECT id, platform, surum, uye_id FROM kurulumlar WHERE jeton_ozet = ?', [Kasa::ozet($jeton)]);
    }

    /** @return array<string,mixed> */
    public static function gerekli(?string $jeton): array
    {
        return self::bul($jeton) ?? throw Hata::yetkisiz('Kurulum jetonu geçersiz. Kurulumu yeniden kaydedin.', 'kurulum_gecersiz');
    }

    /**
     * Kurulumu oturumun üyesine bağlar. Bağ, oturumun açıldığı andan başlar: daha önce oynanıp sonra
     * gönderilen oyunlar üyesiz sayılır. İşlem (transaction) içinde, kurulum satırı kilitliyken çağrılır.
     * @param array{id:int|string,uye_id:int|string,olusturma:string} $oturum
     */
    public static function bagla(int $id, array $oturum): void
    {
        $son = Vt::satir('SELECT id, uye_id, oturum_id, bitis FROM kurulum_uye WHERE kurulum_id = ? ORDER BY baslangic DESC, id DESC LIMIT 1', [$id]);
        $ayniUye = $son !== null && $son['bitis'] === null && (int) $son['uye_id'] === (int) $oturum['uye_id'];
        if ($ayniUye) {
            if ((int) $son['oturum_id'] !== (int) $oturum['id']) {
                Vt::calistir('UPDATE kurulum_uye SET oturum_id = ? WHERE id = ?', [$oturum['id'], $son['id']]);
            }
        } else {
            Vt::calistir('UPDATE kurulum_uye SET bitis = GREATEST(baslangic, ?) WHERE kurulum_id = ? AND bitis IS NULL', [$oturum['olusturma'], $id]);
            Vt::ekle('kurulum_uye', ['kurulum_id' => $id, 'uye_id' => $oturum['uye_id'], 'oturum_id' => $oturum['id'], 'baslangic' => $oturum['olusturma']]);
        }
        Vt::calistir('UPDATE kurulumlar SET uye_id = ? WHERE id = ?', [$oturum['uye_id'], $id]);
    }

    /** Oturumu kapanmış (çıkış, süre sonu, şifre değişimi, askı) üye bağlarını bitirir */
    public static function kopukBaglariBitir(?int $id = null, ?int $uyeId = null): void
    {
        $kosul = ($id === null ? '' : ' AND b.kurulum_id = ' . $id) . ($uyeId === null ? '' : ' AND b.uye_id = ' . $uyeId);
        Vt::calistir(
            'UPDATE kurulum_uye b JOIN kurulumlar k ON k.id = b.kurulum_id LEFT JOIN uye_oturumlari o ON o.id = b.oturum_id
                SET b.bitis = UTC_TIMESTAMP(), k.uye_id = NULL WHERE b.bitis IS NULL AND o.id IS NULL' . $kosul
        );
    }
}
