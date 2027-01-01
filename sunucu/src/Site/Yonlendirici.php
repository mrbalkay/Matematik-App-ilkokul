<?php
declare(strict_types=1);

namespace Matematik\Site;

use Matematik\Api\Kapi;
use Matematik\Cekirdek\Ayar;
use Matematik\Cekirdek\Ertelenen;
use Matematik\Cekirdek\Hata;
use Matematik\Cekirdek\Yanit;
use Matematik\Hizmet\Ziyaret;
use Matematik\Panel\Panel;

/** Bütün istekleri dağıtır: API, yönetim paneli, tanıtım ve yasal sayfalar */
final class Yonlendirici
{
    /** Ziyareti sayılan sayfalar: yol => dosya */
    private const SAYFALAR = ['/' => 'ana', '/gizlilik' => 'gizlilik', '/destek' => 'destek', '/hesap-silme' => 'hesap-silme'];
    /** E-postadaki bağlantıların açtığı sayfalar: sayılmaz, dizine girmez */
    private const BAGLANTILAR = ['/hesap-silme/onay' => 'hesap-silme-onay', '/sifre-sifirla' => 'sifre-sifirla', '/dogrula' => 'dogrula'];

    public static function calistir(string $yontem, string $adres): void
    {
        try {
            self::dagit($yontem, $adres);
        } catch (\Throwable $e) {
            error_log('[matematik] ' . $e->getMessage() . ' @ ' . $e->getFile() . ':' . $e->getLine());
            if (!headers_sent()) {
                Duzen::mesaj('Bir şeyler ters gitti', 'Sayfa şu anda açılamıyor. Birkaç dakika sonra yeniden deneyin.', 500);
            }
        }
        Ertelenen::bitir();
    }

    private static function dagit(string $yontem, string $adres): void
    {
        $yol = rawurldecode((string) (parse_url($adres, PHP_URL_PATH) ?: '/'));
        $yol = $yol === '/index.php' ? '/' : (rtrim($yol, '/') ?: '/');
        $api = $yol === '/api' || str_starts_with($yol, '/api/');

        if (self::duzHttp()) {
            if ($api) {
                Yanit::hata(new Hata(403, 'https_gerekli', 'Bağlantı HTTPS olmalıdır.'))->gonder();
            } else {
                header('Location: ' . Ayar::metin('site.adres') . $yol, true, 301);
            }
            return;
        }
        header('Strict-Transport-Security: max-age=31536000');

        if (!Ayar::kurulu()) {
            header('Retry-After: 3600');
            if ($api) {
                Yanit::hata(new Hata(503, 'hazirlaniyor', 'Sunucu henüz hazır değil.'))->gonder();
            } else {
                Duzen::mesaj('Çok yakında', 'Adalar hazırlanıyor, Mırnav haritayı çiziyor.', 503);
            }
            return;
        }
        if ($api) {
            if (str_starts_with($yol, '/api/v1/')) {
                Kapi::calistir($yontem, substr($yol, 7));
            } else {
                Yanit::hata(new Hata(404, 'bulunamadi', 'Uç nokta bulunamadı.'))->gonder();
            }
            return;
        }
        if ($yol === '/mathx' || str_starts_with($yol, '/mathx/')) {
            Panel::calistir($yontem, substr($yol, 6) ?: '/');
            return;
        }
        if ($yol === '/z' && $yontem === 'POST') {
            Ziyaret::onayla($_POST['n'] ?? null);
            http_response_code(204);
            header('Cache-Control: no-store');
            return;
        }
        $post = $yontem === 'POST';
        if (isset(self::SAYFALAR[$yol]) && ($yontem === 'GET' || $yontem === 'HEAD' || ($post && $yol === '/hesap-silme'))) {
            if ($post && !self::ayniSite()) {
                Duzen::mesaj('Form gönderilemedi', 'Sayfayı yenileyip yeniden deneyin.', 400);
                return;
            }
            Duzen::sayfa(self::SAYFALAR[$yol], $yontem === 'GET' ? Ziyaret::kaydet($yol) : null);
            return;
        }
        if (isset(self::BAGLANTILAR[$yol]) && ($yontem === 'GET' || $post)) {
            Duzen::sayfa(self::BAGLANTILAR[$yol], null);
            return;
        }
        self::yok();
    }

    /** Her yerde aynı 404: gizli adreslerin varlığı buradan anlaşılmaz */
    public static function yok(): void
    {
        Duzen::mesaj('Bu ada haritada yok', 'Aradığınız sayfa bulunamadı. Ana sayfadan yolu bulabilirsiniz.', 404);
    }

    /** Başka bir siteden gönderilen form reddedilir */
    public static function ayniSite(): bool
    {
        $kaynak = (string) ($_SERVER['HTTP_ORIGIN'] ?? '');
        if ($kaynak === '' || $kaynak === 'null') {
            return in_array($_SERVER['HTTP_SEC_FETCH_SITE'] ?? 'same-origin', ['same-origin', 'none'], true);
        }
        $port = parse_url($kaynak, PHP_URL_PORT);
        return parse_url($kaynak, PHP_URL_HOST) . ($port !== null ? ":$port" : '') === (string) ($_SERVER['HTTP_HOST'] ?? '');
    }

    public static function https(): bool
    {
        $h = strtolower((string) ($_SERVER['HTTPS'] ?? ''));
        return ($h !== '' && $h !== 'off') || ($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') === 'https' || (string) ($_SERVER['SERVER_PORT'] ?? '') === '443';
    }

    /** Yalnızca kesin olarak 80 numaralı kapıdan gelen istek: yanlış algılama yönlendirme döngüsü yaratmasın */
    private static function duzHttp(): bool
    {
        return !self::https() && (string) ($_SERVER['SERVER_PORT'] ?? '') === '80';
    }
}
