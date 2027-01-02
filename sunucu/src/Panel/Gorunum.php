<?php
declare(strict_types=1);

namespace Matematik\Panel;

use Matematik\Cekirdek\Kasa;
use Matematik\Cekirdek\Surum;
use Matematik\Cekirdek\Zaman;
use Matematik\Site\Duzen;

/** Panelin düzeni ve küçük parçaları. Dış kaynak, satır içi betik ve stil yoktur. */
final class Gorunum
{
    private const MENU = [
        'ozet' => ['/', 'Özet', 'M4 13h6V4H4zM4 20h6v-4H4zM14 20h6v-9h-6zM14 4v4h6V4z'],
        'acilislar' => ['/acilislar', 'Açılışlar', 'M8 5v14l11-7z'],
        'oyunlar' => ['/oyunlar', 'Oyunlar', 'M12 3l2.7 5.6 6.1.8-4.5 4.2 1.2 6.1L12 16.700l-5.500 3 1.200-6.100L3.200 9.400l6.100-.8z'],
        'kurulumlar' => ['/kurulumlar', 'Kurulumlar', 'M7 3h10v18H7zM11 18h2'],
        'uyeler' => ['/uyeler', 'Üyeler', 'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4 20c0-3.500 3.500-5.500 8-5.500s8 2 8 5.500z'],
        'kodlar' => ['/kodlar', 'Hediye Pro kodları', 'M4 6h16v4a2 2 0 0 0 0 4v4H4v-4a2 2 0 0 0 0-4zM14 8v8'],
        'ziyaretler' => ['/ziyaretler', 'Ziyaretler', 'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18'],
        'bildirimler' => ['/bildirimler', 'Bildirimler', 'M6 17V11a6 6 0 0 1 12 0v6l1.500 1.500h-15zM10 21h4'],
        'ayarlar' => ['/ayarlar', 'Ayarlar', 'M4 7h9M17 7h3M4 17h3M11 17h9M15 5v4M9 15v4'],
        'yoneticiler' => ['/yoneticiler', 'Yöneticiler', 'M12 3l8 3v6c0 5-3.500 8-8 9-4.500-1-8-4-8-9V6z'],
        'gunluk' => ['/gunluk', 'İşlem günlüğü', 'M5 6h14M5 12h14M5 18h9'],
    ];

    private const BILDIRI = [
        'kaydedildi' => 'Kaydedildi.', 'pro' => 'Pro üyelik güncellendi.', 'pro-bitti' => 'Pro üyelik sonlandırıldı.', 'askida' => 'Üye askıya alındı, oturumları kapatıldı.',
        'askidan' => 'Üye yeniden etkin.', 'uye-silindi' => 'Üye, yedeği ve bağlı kullanım kayıtları silindi.', 'kurulum-silindi' => 'Kurulum ve kullanım kayıtları silindi.',
        'oturumlar' => 'Üyenin bütün oturumları kapatıldı.', 'kod-kapandi' => 'Kod kullanıma kapatıldı.', 'kod-acildi' => 'Kod yeniden kullanıma açıldı.', 'eklendi' => 'Eklendi.', 'silindi' => 'Silindi.',
        'sifre' => 'Şifreniz değişti, diğer oturumlarınız kapatıldı.', 'totp-acik' => 'İki aşamalı doğrulama açıldı.', 'totp-kapali' => 'İki aşamalı doğrulama kapatıldı.', 'yonetici' => 'Yönetici güncellendi.',
    ];

    public static function e(mixed $s): string
    {
        return htmlspecialchars((string) $s, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    }

    public static function n(mixed $v): string
    {
        return number_format((float) $v, 0, ',', '.');
    }

    public static function yuzde(mixed $parca, mixed $tum): string
    {
        return $tum > 0 ? '%' . number_format((float) $parca / (float) $tum * 100, 0, ',', '.') : '—';
    }

    /** 75 → "1 dk 15 sn", 7320 → "2 sa 2 dk" */
    public static function sure(mixed $sn): string
    {
        $s = (int) $sn;
        return match (true) {
            $s < 60 => "$s sn",
            $s < 3600 => intdiv($s, 60) . ' dk' . ($s % 60 > 0 && $s < 600 ? ' ' . $s % 60 . ' sn' : ''),
            default => self::n(intdiv($s, 3600)) . ' sa' . ($s < 360000 && intdiv($s % 3600, 60) > 0 ? ' ' . intdiv($s % 3600, 60) . ' dk' : ''),
        };
    }

    public static function platform(?string $p): string
    {
        return ['android' => 'Android', 'ios' => 'iOS', 'web' => 'Web'][$p ?? ''] ?? self::e($p);
    }

    /** "Android 14, telefon"; işletim sistemi adı platformla aynıysa yinelenmez, 0 bilinmiyor demektir @param array<string,mixed> $r */
    public static function cihaz(array $r): string
    {
        $p = self::platform($r['platform'] ?? '');
        $i = (string) ($r['isletim'] ?? '');
        return ($i === '' || $i === '0' || strcasecmp($i, $p) === 0 ? $p : (stripos($i, $p) === 0 ? self::e($i) : $p . ' ' . self::e($i))) . (($r['model_turu'] ?? 'web') !== 'web' ? ', ' . $r['model_turu'] : '');
    }

    /** Kurulumun kısa kodu: bağlantıyla ayrıntısına gider */
    public static function kurulum(mixed $id, ?string $uuid): string
    {
        return $uuid === null ? '<span class="soluk">Silinmiş</span>' : '<a class="kod" href="' . Panel::KOK . '/kurulumlar/' . (int) $id . '">' . strtoupper(bin2hex(substr($uuid, 0, 3))) . '</a>';
    }

    public static function uyelik(mixed $uye, mixed $uyeId): string
    {
        return $uye ? ($uyeId !== null ? '<a class="rozet uye" href="' . Panel::KOK . '/uyeler/' . (int) $uyeId . '">Üye</a>' : self::rozet('Üye', 'uye')) : self::rozet('Üyesiz', 'uyesiz');
    }

    public static function yildiz(mixed $n): string
    {
        return '<span class="yildiz" role="img" aria-label="' . (int) $n . ' yıldız">' . str_repeat('<svg viewBox="0 0 24 24"><path d="M12 2.500l2.900 6 6.600.9-4.800 4.600 1.200 6.500-5.900-3.200-5.900 3.200 1.200-6.500L2.500 9.400l6.600-.9z"/></svg>', (int) $n)
            . str_repeat('<svg class="sonuk" viewBox="0 0 24 24"><path d="M12 2.500l2.900 6 6.600.9-4.800 4.600 1.200 6.500-5.900-3.200-5.900 3.200 1.200-6.500L2.500 9.400l6.600-.9z"/></svg>', 3 - (int) $n) . '</span>';
    }

    public static function rozet(string $m, string $tur = 'notr'): string
    {
        return '<span class="rozet ' . $tur . '">' . self::e($m) . '</span>';
    }

    public static function bos(string $m): string
    {
        return '<p class="bos">' . self::e($m) . '</p>';
    }

    public static function bolum(string $baslik, string $ic, string $sag = '', string $sinif = ''): string
    {
        return '<section class="bolum ' . $sinif . '"><div class="bolum-bas"><h2>' . self::e($baslik) . '</h2>' . ($sag !== '' ? '<div class="bolum-sag">' . $sag . '</div>' : '') . '</div>' . $ic . '</section>';
    }

    /** Etiket-değer listesi @param array<string,string> $s etiket => güvenli HTML */
    public static function bilgi(array $s): string
    {
        return '<dl class="bilgi">' . implode('', array_map(static fn ($k, $v): string => '<div><dt>' . self::e($k) . '</dt><dd>' . $v . '</dd></div>', array_keys($s), $s)) . '</dl>';
    }

    /**
     * Tablo; telefonda her satır etiketli bir karta döner.
     * @param list<string> $basliklar "#" ile başlayan sütun sayıdır, sağa yaslanır @param list<list<string>> $satirlar güvenli HTML
     */
    public static function tablo(array $basliklar, array $satirlar): string
    {
        $ad = array_map(static fn (string $b): string => self::e(ltrim($b, '#')), $basliklar);
        $c = array_map(static fn (string $b): string => str_starts_with($b, '#') ? ' class="sayi"' : '', $basliklar);
        $h = '<div class="kaydir"><table class="tablo"><thead><tr>';
        foreach ($ad as $i => $b) {
            $h .= '<th' . $c[$i] . ' scope="col">' . $b . '</th>';
        }
        $h .= '</tr></thead><tbody>';
        foreach ($satirlar as $s) {
            $h .= '<tr>';
            foreach ($s as $i => $d) {
                $h .= '<td' . $c[$i] . ' data-b="' . $ad[$i] . '">' . $d . '</td>';
            }
            $h .= '</tr>';
        }
        return $h . '</tbody></table></div>';
    }

    /** İki aşamalı doğrulama anahtarı: telefonda bağlantı, bilgisayarda elle giriş */
    public static function totpKutusu(string $gizli, string $kullanici): string
    {
        return '<p>Doğrulama uygulamasında “kurulum anahtarı gir”i seçip bu anahtarı yazın. Tür: zamana dayalı.</p><pre>' . implode(' ', str_split($gizli, 4)) . '</pre>'
            . '<p>Bu sayfa telefonda açıksa: <a href="' . self::e(Totp::adres($gizli, $kullanici)) . '">doğrulama uygulamasına ekle</a></p>';
    }

    // --- Sayfa düzeni ----------------------------------------------------------------------------

    private static string $nonce = '';

    public static function basliklar(int $durum): void
    {
        self::$nonce = Kasa::jeton();
        http_response_code($durum);
        header('Content-Type: text/html; charset=utf-8');
        header("Content-Security-Policy: default-src 'none'; script-src 'nonce-" . self::$nonce . "'; style-src 'self'; img-src 'self' data:; font-src 'self'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'");
        header('X-Robots-Tag: noindex, nofollow, noarchive');
        header('Cache-Control: no-store');
        header('X-Frame-Options: DENY');
        header('X-Content-Type-Options: nosniff');
        header('Referrer-Policy: no-referrer');
        header('Cross-Origin-Opener-Policy: same-origin');
        header('Permissions-Policy: camera=(), microphone=(), geolocation=()');
    }

    private static function bas(string $baslik, string $sinif): string
    {
        return '<!DOCTYPE html><html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><meta name="robots" content="noindex, nofollow"><title>' . self::e($baslik) . ' | Matematik Maceram</title>'
            . '<link rel="icon" type="image/png" href="/favicon.png"><link rel="stylesheet" href="' . Duzen::varlik('/assets/panel.css') . '">'
            . '<script nonce="' . self::$nonce . '" src="' . Duzen::varlik('/assets/panel.js') . '"></script></head><body class="' . $sinif . '">';
    }

    /** Menülü panel sayfası. $govde güvenli HTML. $sag başlığın yanındaki dönem seçici ya da düğme. */
    public static function sayfa(string $anahtar, string $baslik, string $govde, string $sag = '', int $durum = 200): void
    {
        self::basliklar($durum);
        $y = Oturum::yonetici();
        $menu = '';
        foreach (self::MENU as $a => [$adres, $ad, $simge]) {
            $menu .= '<a href="' . Panel::KOK . rtrim($adres, '/') . '"' . ($a === $anahtar ? ' aria-current="page"' : '') . '><svg viewBox="0 0 24 24" aria-hidden="true"><path d="' . $simge . '"/></svg>' . $ad . '</a>';
        }
        $m = self::BILDIRI[is_string($_GET['m'] ?? null) ? $_GET['m'] : ''] ?? '';
        echo self::bas($baslik, 'panel') . '<a class="atla" href="#icerik">İçeriğe geç</a><header class="cubuk"><button type="button" class="menu-ac" aria-expanded="false" aria-controls="menu"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 7h16M4 12h16M4 17h16"/></svg><span>Menü</span></button>'
            . '<a class="marka" href="' . Panel::KOK . '"><img src="/assets/simge-192.png" width="36" height="36" alt=""><span>Matematik Maceram</span></a></header>'
            . '<div class="menu" id="menu"><a class="marka" href="' . Panel::KOK . '"><img src="/assets/simge-192.png" width="42" height="42" alt=""><span>Matematik Maceram</span></a><nav aria-label="Panel">' . $menu . '</nav>'
            . '<div class="menu-alt"><p><strong>' . self::e($y['kullanici'] ?? '') . '</strong></p>' . Form::post('/cikis', '', 'Çıkış yap', 'sade') . '<p class="surum">Sunucu ' . self::e(Surum::metin()) . '</p></div></div>'
            . '<main id="icerik"><div class="sayfa-bas"><h1>' . self::e($baslik) . '</h1>' . $sag . '</div>' . ($m !== '' ? '<p class="bildiri iyi" role="status">' . $m . '</p>' : '') . $govde . '</main></body></html>';
    }

    /** Menüsüz tek kart: giriş, hata, kurulum sihirbazı */
    public static function kart(string $baslik, string $govde, ?int $durum = null, string $ust = '', string $sinif = 'dar'): void
    {
        if ($durum !== null) {
            self::basliklar($durum);
        }
        echo self::bas($baslik, 'tek') . '<main class="kart ' . $sinif . '"><div class="marka"><img src="/assets/simge-192.png" width="48" height="48" alt=""><span>Matematik Maceram</span></div>' . $ust . $govde . '</main></body></html>';
    }

    public static function mesaj(string $baslik, string $metin, int $durum): void
    {
        self::kart($baslik, '<h1>' . self::e($baslik) . '</h1><p>' . self::e($metin) . '</p><p><a class="dugme" href="' . Panel::KOK . '">Özete dön</a></p>', $durum);
    }
}
