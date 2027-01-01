<?php
declare(strict_types=1);

namespace Matematik\Hizmet;

use Matematik\Cekirdek\Ayar;
use Matematik\Cekirdek\Ertelenen;
use Matematik\Cekirdek\Hata;
use Matematik\Cekirdek\Kasa;
use Matematik\Cekirdek\Sinir;
use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;

/** Ebeveyn üyeliği: hesap, oturum, e-posta bağlantıları, üyelik kodu. Çocuğa ait bilgi tutulmaz. */
final class Uyelik
{
    private const OTURUM_SANIYE = 180 * 86400;
    /** tür => [geçerlilik saniyesi, sayfa] */
    private const BAGLANTI = ['dogrula' => [7 * 86400, '/dogrula'], 'sifre' => [3600, '/sifre-sifirla'], 'sil' => [3600, '/hesap-silme/onay']];

    public static function kayit(string $eposta, string $sifre, string $metinSurumu): int
    {
        try {
            $id = Vt::islem(static function () use ($eposta, $sifre, $metinSurumu): int {
                $id = Vt::ekle('uyeler', [
                    'eposta' => $eposta, 'sifre' => Kasa::sifrele($sifre), 'metin_surumu' => $metinSurumu,
                    'onay' => Zaman::utc(), 'son_giris' => Zaman::utc(), 'olusturma' => Zaman::utc(),
                ]);
                Gunluk::arttir(Zaman::gun(), ['yeni_uye' => 1]);
                return $id;
            });
        } catch (\PDOException $e) {
            throw Vt::tekrarMi($e) ? new Hata(409, 'eposta_kullanimda', 'Bu e-posta adresiyle bir hesap var. Giriş yapın ya da şifrenizi sıfırlayın.') : $e;
        }
        self::dogrulamaGonder($id, $eposta);
        return $id;
    }

    /** Giriş bilgileri doğruysa üye numarası. Yanlışta hep aynı ileti döner. */
    public static function giris(string $eposta, string $sifre): int
    {
        Sinir::ip('giris:' . $eposta, 8, 900);
        Sinir::say('giris-eposta:' . $eposta, 50, 3600);
        $u = Vt::satir('SELECT id, sifre, askida FROM uyeler WHERE eposta = ?', [$eposta]);
        if (!Kasa::sifreDogru($sifre, $u['sifre'] ?? null) || $u === null) {
            throw new Hata(401, 'giris_hatali', 'E-posta adresi ya da şifre hatalı.');
        }
        if ($u['askida']) {
            throw self::askida();
        }
        Vt::calistir('UPDATE uyeler SET son_giris = UTC_TIMESTAMP() WHERE id = ?', [$u['id']]);
        return (int) $u['id'];
    }

    private static function askida(): Hata
    {
        return new Hata(403, 'hesap_askida', 'Bu hesap askıya alınmış. Destek sayfasından bize yazabilirsiniz.');
    }

    /** @return array{jeton:string,oturum:array{id:int,uye_id:int,olusturma:string}} */
    public static function oturumAc(int $uyeId): array
    {
        $jeton = Kasa::jeton();
        $o = ['uye_id' => $uyeId, 'jeton_ozet' => Kasa::ozet($jeton), 'olusturma' => Zaman::utc(), 'son_kullanim' => Zaman::utc(), 'bitis' => Zaman::utc(self::OTURUM_SANIYE)];
        $id = Vt::ekle('uye_oturumlari', $o);
        return ['jeton' => $jeton, 'oturum' => ['id' => $id, 'uye_id' => $uyeId, 'olusturma' => $o['olusturma']]];
    }

    /** Geçerli oturum ve üyesi; yoksa null @return array<string,mixed>|null */
    public static function oturum(?string $jeton): ?array
    {
        if ($jeton === null) {
            return null;
        }
        $o = Vt::satir(
            'SELECT o.id, o.uye_id, o.olusturma, o.son_kullanim, u.eposta, u.dogrulandi, u.pro_bitis, u.askida, u.sifre
               FROM uye_oturumlari o JOIN uyeler u ON u.id = o.uye_id WHERE o.jeton_ozet = ? AND o.bitis > UTC_TIMESTAMP() AND u.askida = 0',
            [Kasa::ozet($jeton)]
        );
        if ($o !== null && $o['son_kullanim'] < Zaman::utc(-3600)) {
            Vt::calistir('UPDATE uye_oturumlari SET son_kullanim = UTC_TIMESTAMP(), bitis = ? WHERE id = ?', [Zaman::utc(self::OTURUM_SANIYE), $o['id']]);
        }
        return $o;
    }

    /** @return array<string,mixed> */
    public static function gerekli(?string $jeton): array
    {
        return self::oturum($jeton) ?? throw Hata::yetkisiz();
    }

    /** @param int $gecen çıkıştan bu yana geçen saniye: internetsiz çıkış sonradan bildirilir, üyelik çıkış anında biter */
    public static function oturumKapat(int $uyeId, int $oturumId, int $gecen = 0): void
    {
        Vt::calistir('UPDATE kurulum_uye SET bitis = GREATEST(baslangic, ?) WHERE oturum_id = ? AND bitis IS NULL', [Zaman::utc(-$gecen), $oturumId]);
        Vt::calistir('UPDATE kurulumlar k SET k.uye_id = NULL WHERE k.uye_id = ? AND NOT EXISTS (SELECT 1 FROM kurulum_uye b WHERE b.kurulum_id = k.id AND b.bitis IS NULL)', [$uyeId]);
        Vt::calistir('DELETE FROM uye_oturumlari WHERE id = ?', [$oturumId]);
        Kurulum::kopukBaglariBitir(null, $uyeId);
    }

    public static function oturumlariKapat(int $uyeId, int $haric = 0): void
    {
        Vt::calistir('DELETE FROM uye_oturumlari WHERE uye_id = ? AND id <> ?', [$uyeId, $haric]);
        Kurulum::kopukBaglariBitir(null, $uyeId);
    }

    /** API'deki üye nesnesi @param array<string,mixed> $u @return array<string,mixed> */
    public static function gorunum(array $u): array
    {
        $pro = $u['pro_bitis'] !== null && $u['pro_bitis'] > Zaman::utc();
        return ['eposta' => $u['eposta'], 'dogrulandi' => $u['dogrulandi'] !== null, 'plan' => $pro ? 'pro' : 'ucretsiz', 'pro_bitis' => $pro ? Zaman::iso($u['pro_bitis']) : null];
    }

    public static function sifreDegistir(int $uyeId, string $yeni, int $haricOturum = 0): void
    {
        Vt::calistir('UPDATE uyeler SET sifre = ? WHERE id = ?', [Kasa::sifrele($yeni), $uyeId]);
        Vt::calistir("DELETE FROM eposta_jetonlari WHERE uye_id = ? AND tur = 'sifre'", [$uyeId]);
        self::oturumlariKapat($uyeId, $haricOturum);
        Posta::gonder(
            (string) Vt::deger('SELECT eposta FROM uyeler WHERE id = ?', [$uyeId]),
            'Şifreniz değişti',
            "Matematik Macerası hesabınızın şifresi değişti. Diğer cihazlardaki oturumlar kapatıldı.\n\nBunu siz yapmadıysanız hemen yeni bir şifre belirleyin: uygulamada giriş ekranından \"Şifremi unuttum\"u seçin."
        );
    }

    // --- E-postayla gönderilen bağlantılar -------------------------------------------------------

    private static function baglanti(int $uyeId, string $tur): string
    {
        [$sure, $sayfa] = self::BAGLANTI[$tur];
        $jeton = Kasa::jeton();
        Vt::calistir('DELETE FROM eposta_jetonlari WHERE uye_id = ? AND tur = ?', [$uyeId, $tur]);
        Vt::ekle('eposta_jetonlari', ['uye_id' => $uyeId, 'tur' => $tur, 'jeton_ozet' => Kasa::ozet($jeton), 'bitis' => Zaman::utc($sure)]);
        return Ayar::metin('site.adres') . $sayfa . '?j=' . $jeton;
    }

    /** Bağlantının üyesi; geçersiz ya da süresi dolmuşsa null. $tuket: bağlantı bir daha kullanılamaz. */
    public static function baglantiUyesi(string $jeton, string $tur, bool $tuket = false): ?int
    {
        if (preg_match('/^[A-Za-z0-9_-]{43}$/D', $jeton) !== 1) {
            return null;
        }
        $r = Vt::satir('SELECT id, uye_id FROM eposta_jetonlari WHERE jeton_ozet = ? AND tur = ? AND bitis > UTC_TIMESTAMP()', [Kasa::ozet($jeton), $tur]);
        if ($r === null || ($tuket && Vt::calistir('DELETE FROM eposta_jetonlari WHERE id = ?', [$r['id']])->rowCount() !== 1)) {
            return null;
        }
        return (int) $r['uye_id'];
    }

    public static function dogrulamaGonder(int $uyeId, string $eposta): void
    {
        Posta::gonder($eposta, 'E-posta adresinizi doğrulayın', "Merhaba,\n\nMatematik Macerası'nda bir ebeveyn hesabı açtınız. E-posta adresinizi doğrulamak için bağlantıyı açın (7 gün geçerli):\n\n"
            . self::baglanti($uyeId, 'dogrula') . "\n\nHesabı siz açmadıysanız bu e-postayı yok sayabilirsiniz.");
    }

    /** Hesap yoksa da aynı davranır: iş yanıttan sonra yapılır */
    public static function sifirlamaIste(string $eposta): void
    {
        self::hesapVarsa($eposta, static function (int $id) use ($eposta): void {
            Posta::gonder($eposta, 'Şifre sıfırlama', "Merhaba,\n\nYeni bir şifre belirlemek için bağlantıyı açın (1 saat geçerli):\n\n"
                . self::baglanti($id, 'sifre') . "\n\nBunu siz istemediyseniz bir şey yapmanız gerekmez; şifreniz değişmez.");
        });
    }

    public static function silmeIste(string $eposta): void
    {
        self::hesapVarsa($eposta, static function (int $id) use ($eposta): void {
            Posta::gonder($eposta, 'Hesap silme onayı', "Merhaba,\n\nHesabınızı, ilerleme yedeğini ve kullanım kayıtlarını kalıcı olarak silmek için bağlantıyı açıp onaylayın (1 saat geçerli):\n\n"
                . self::baglanti($id, 'sil') . "\n\nBunu siz istemediyseniz bir şey yapmanız gerekmez; hesabınız silinmez.");
        });
    }

    /** @param callable(int):void $is */
    private static function hesapVarsa(string $eposta, callable $is): void
    {
        Ertelenen::ekle(static function () use ($eposta, $is): void {
            $id = Vt::deger('SELECT id FROM uyeler WHERE eposta = ?', [$eposta]);
            if ($id !== null) {
                $is((int) $id);
            }
        });
    }

    // --- Pro üyelik ------------------------------------------------------------------------------

    /** Pro süresini uzatır: süren üyelikte bitişe, yoksa bugüne eklenir */
    public static function proEkle(int $uyeId, int $gun, string $kaynak): void
    {
        Vt::calistir(
            'UPDATE uyeler SET pro_bitis = LEAST(GREATEST(COALESCE(pro_bitis, UTC_TIMESTAMP()), UTC_TIMESTAMP()) + INTERVAL ? DAY, UTC_TIMESTAMP() + INTERVAL 10 YEAR), pro_kaynak = ? WHERE id = ?',
            [$gun, $kaynak, $uyeId]
        );
    }

    public static function kodSadelestir(string $kod): string
    {
        return strtoupper(preg_replace('/[^A-Za-z0-9]/', '', $kod) ?? '');
    }

    /** Üyelik kodunu kullanır. @return int eklenen gün */
    public static function kodKullan(int $uyeId, string $kod): int
    {
        $kod = self::kodSadelestir($kod);
        return Vt::islem(static function () use ($uyeId, $kod): int {
            $k = Vt::satir('SELECT id, gun, hak, kullanilan, son_tarih, devre_disi FROM uyelik_kodlari WHERE kod = ? FOR UPDATE', [$kod]);
            if ($k === null || $k['devre_disi'] || ($k['son_tarih'] !== null && $k['son_tarih'] < Zaman::utc())) {
                throw new Hata(404, 'kod_gecersiz', 'Bu kod geçerli değil ya da süresi dolmuş.');
            }
            if (Vt::deger('SELECT 1 FROM kod_kullanimlari WHERE kod_id = ? AND uye_id = ?', [$k['id'], $uyeId]) !== null) {
                throw new Hata(409, 'kod_kullanildi', 'Bu kodu daha önce kullandınız.');
            }
            if ($k['kullanilan'] >= $k['hak']) {
                throw new Hata(404, 'kod_gecersiz', 'Bu kod geçerli değil ya da süresi dolmuş.');
            }
            Vt::calistir('UPDATE uyelik_kodlari SET kullanilan = kullanilan + 1 WHERE id = ?', [$k['id']]);
            Vt::ekle('kod_kullanimlari', ['kod_id' => $k['id'], 'uye_id' => $uyeId, 'zaman' => Zaman::utc()]);
            self::proEkle($uyeId, (int) $k['gun'], 'kod');
            return (int) $k['gun'];
        });
    }

    /** Okunurken karışan harf ve rakamlar (0 O 1 I L) kullanılmaz */
    public static function kodUret(): string
    {
        $abc = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
        $k = 'MM';
        for ($i = 0; $i < 10; $i++) {
            $k .= $abc[random_int(0, strlen($abc) - 1)];
        }
        return $k;
    }

    public static function kodGoster(string $kod): string
    {
        return implode('-', str_split($kod, 4));
    }
}
