<?php
declare(strict_types=1);

namespace Matematik\Api;

use Matematik\Cekirdek\Dogrula;
use Matematik\Cekirdek\Hata;
use Matematik\Cekirdek\Istek;
use Matematik\Cekirdek\Kasa;
use Matematik\Cekirdek\Sinir;
use Matematik\Cekirdek\Surum;
use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Yanit;
use Matematik\Hizmet\Ayarlar;
use Matematik\Hizmet\Kurulum;
use Matematik\Hizmet\Olaylar;
use Matematik\Hizmet\Silme;
use Matematik\Hizmet\Uyelik;
use Matematik\Hizmet\Yedek;

/** /api/v1 uç noktaları (docs/API.md) */
final class Kapi
{
    private const YOLLAR = [
        '/saglik' => ['GET' => 'saglik'],
        '/kurulum' => ['POST' => 'kurulum', 'DELETE' => 'kurulumSil'],
        '/olay' => ['POST' => 'olay'],
        '/ayar' => ['GET' => 'ayar'],
        '/uye' => ['GET' => 'uye', 'DELETE' => 'uyeSil'],
        '/uye/kayit' => ['POST' => 'kayit'],
        '/uye/giris' => ['POST' => 'giris'],
        '/uye/cikis' => ['POST' => 'cikis'],
        '/uye/sifre' => ['POST' => 'sifre'],
        '/uye/sifre-unuttum' => ['POST' => 'sifreUnuttum'],
        '/uye/dogrulama' => ['POST' => 'dogrulama'],
        '/uye/kod' => ['POST' => 'kod'],
        '/yedek' => ['GET' => 'yedekAl', 'PUT' => 'yedekKoy'],
    ];

    /** @param string $yol /api/v1'den sonrası */
    public static function calistir(string $yontem, string $yol): void
    {
        try {
            $yontemler = self::YOLLAR[$yol] ?? throw new Hata(404, 'bulunamadi', 'Uç nokta bulunamadı.');
            $is = $yontemler[$yontem === 'HEAD' ? 'GET' : $yontem] ?? null;
            if ($is === null) {
                header('Allow: ' . implode(', ', array_keys($yontemler)));
                throw new Hata(405, 'yontem_gecersiz', 'Bu yöntem desteklenmiyor.');
            }
            $yanit = self::$is(Istek::olustur($yontem, $yol));
        } catch (Hata $h) {
            $yanit = Yanit::hata($h);
        } catch (\Throwable $e) {
            error_log('[matematik] API ' . $yol . ': ' . $e->getMessage() . ' @ ' . $e->getFile() . ':' . $e->getLine());
            $yanit = Yanit::hata(new Hata(500, 'sunucu_hatasi', 'Beklenmeyen bir hata oluştu.'));
        }
        $yanit->gonder();
    }

    private static function saglik(Istek $i): Yanit
    {
        Vt::deger('SELECT 1');
        return Yanit::tamam(['surum' => Surum::bilgi()['surum']]);
    }

    private static function ayar(Istek $i): Yanit
    {
        return new Yanit(['ok' => true] + Ayarlar::uygulama(), 200, 300);
    }

    private static function kurulum(Istek $i): Yanit
    {
        // Bir okulun bütün tabletleri aynı adresten çıkabilir
        Sinir::ip('kurulum', 120, 3600);
        return Yanit::tamam(['jeton' => Kurulum::kaydet($i->govde(), $i->jeton())]);
    }

    private static function kurulumSil(Istek $i): Yanit
    {
        Sinir::ip('kurulum-sil', 30, 3600);
        Silme::kurulum((int) Kurulum::gerekli($i->jeton())['id']);
        return Yanit::tamam();
    }

    private static function olay(Istek $i): Yanit
    {
        Sinir::ip('olay-ip', 3000, 3600);
        $k = Kurulum::gerekli($i->jeton());
        Sinir::say('olay:' . $k['id'], 120, 3600);
        $s = Olaylar::kaydet($k, Uyelik::oturum($i->uyeJetonu()), $i->govde(131072)->olaylar ?? null);
        return Yanit::tamam(['kabul' => $s['kabul']] + ($s['reddedilen'] === [] ? [] : ['reddedilen' => $s['reddedilen']]));
    }

    private static function kayit(Istek $i): Yanit
    {
        $v = $i->govde();
        $eposta = Dogrula::eposta($v->eposta ?? null);
        $sifre = Dogrula::yeniSifre($v->sifre ?? null);
        $metin = Dogrula::desen($v, 'metin_surumu', '/^[A-Za-z0-9._-]{1,20}$/D');
        if (($v->onay ?? null) !== true) {
            throw new Hata(400, 'onay_gerekli', 'Hesap açmak için aydınlatma metnini onaylamanız gerekir.');
        }
        Sinir::ip('kayit', 10, 3600);
        return self::oturumYaniti($i, Uyelik::kayit($eposta, $sifre, $metin));
    }

    private static function giris(Istek $i): Yanit
    {
        $v = $i->govde();
        Sinir::ip('giris-ip', 40, 900);
        $sifre = $v->sifre ?? null;
        if (!is_string($sifre) || $sifre === '' || strlen($sifre) > 200) {
            throw Hata::gecersiz("'sifre' alanı eksik ya da geçersiz.");
        }
        return self::oturumYaniti($i, Uyelik::giris(Dogrula::eposta($v->eposta ?? null), $sifre));
    }

    /** Oturum açar; istek kurulum jetonu taşıyorsa kurulum hemen üyeye bağlanır */
    private static function oturumYaniti(Istek $i, int $uyeId): Yanit
    {
        $o = Uyelik::oturumAc($uyeId);
        $k = Kurulum::bul($i->jeton());
        if ($k !== null) {
            Vt::islem(static function () use ($k, $o): void {
                Vt::calistir('SELECT id FROM kurulumlar WHERE id = ? FOR UPDATE', [$k['id']])->fetchAll();
                Kurulum::bagla((int) $k['id'], $o['oturum']);
            });
        }
        return Yanit::tamam(['jeton' => $o['jeton'], 'uye' => Uyelik::gorunum(Uyelik::gerekli($o['jeton']))]);
    }

    private static function cikis(Istek $i): Yanit
    {
        $o = Uyelik::oturum($i->jeton());
        if ($o !== null) {
            $g = $i->govde();
            Uyelik::oturumKapat((int) $o['uye_id'], (int) $o['id'], isset($g->gecen) ? min(Dogrula::tam($g, 'gecen', 0, PHP_INT_MAX), 400 * 86400) : 0);
        }
        return Yanit::tamam();
    }

    private static function uye(Istek $i): Yanit
    {
        return Yanit::tamam(['uye' => Uyelik::gorunum(Uyelik::gerekli($i->jeton()))]);
    }

    private static function uyeSil(Istek $i): Yanit
    {
        $o = Uyelik::gerekli($i->jeton());
        self::sifreSor($o, $i->govde()->sifre ?? null);
        Silme::uye((int) $o['uye_id']);
        return Yanit::tamam();
    }

    private static function sifre(Istek $i): Yanit
    {
        $o = Uyelik::gerekli($i->jeton());
        $v = $i->govde();
        $yeni = Dogrula::yeniSifre($v->yeni ?? null);
        self::sifreSor($o, $v->eski ?? null);
        Uyelik::sifreDegistir((int) $o['uye_id'], $yeni, (int) $o['id']);
        return Yanit::tamam();
    }

    /** @param array<string,mixed> $oturum */
    private static function sifreSor(array $oturum, mixed $sifre): void
    {
        Sinir::say('sifre-sor:' . $oturum['uye_id'], 8, 900);
        if (!is_string($sifre) || !Kasa::sifreDogru($sifre, (string) $oturum['sifre'])) {
            throw new Hata(403, 'sifre_hatali', 'Şifre hatalı.');
        }
    }

    private static function sifreUnuttum(Istek $i): Yanit
    {
        $eposta = Dogrula::eposta($i->govde()->eposta ?? null);
        Sinir::ip('sifre-unuttum', 10, 3600);
        Sinir::say('sifre-unuttum:' . $eposta, 3, 3600);
        Uyelik::sifirlamaIste($eposta);
        return Yanit::tamam(['mesaj' => 'Bu adresle bir hesap varsa sıfırlama bağlantısı gönderildi.']);
    }

    private static function dogrulama(Istek $i): Yanit
    {
        $o = Uyelik::gerekli($i->jeton());
        Sinir::say('dogrulama:' . $o['uye_id'], 3, 3600);
        if ($o['dogrulandi'] === null) {
            Uyelik::dogrulamaGonder((int) $o['uye_id'], (string) $o['eposta']);
        }
        return Yanit::tamam();
    }

    private static function kod(Istek $i): Yanit
    {
        $o = Uyelik::gerekli($i->jeton());
        Sinir::say('kod:' . $o['uye_id'], 10, 3600);
        Sinir::ip('kod', 30, 3600);
        $gun = Uyelik::kodKullan((int) $o['uye_id'], Dogrula::desen($i->govde(), 'kod', '/^[A-Za-z0-9 -]{4,40}$/D'));
        return Yanit::tamam(['gun' => $gun, 'uye' => Uyelik::gorunum(Uyelik::gerekli($i->jeton()))]);
    }

    private static function yedekAl(Istek $i): Yanit
    {
        $o = Uyelik::gerekli($i->jeton());
        Sinir::say('yedek:' . $o['uye_id'], 240, 3600);
        return Yanit::tamam(Yedek::al((int) $o['uye_id']));
    }

    private static function yedekKoy(Istek $i): Yanit
    {
        $o = Uyelik::gerekli($i->jeton());
        Sinir::say('yedek:' . $o['uye_id'], 240, 3600);
        return Yanit::tamam(['surum' => Yedek::koy((int) $o['uye_id'], $i->govde(Yedek::EN_BUYUK * 2))]);
    }
}
