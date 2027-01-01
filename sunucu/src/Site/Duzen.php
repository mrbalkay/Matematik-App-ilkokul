<?php
declare(strict_types=1);

namespace Matematik\Site;

use Matematik\Cekirdek\Ayar;

/** Site sayfalarının ortak düzeni. Dış kaynak, satır içi betik ve stil yoktur. */
final class Duzen
{
    public static function e(mixed $s): string
    {
        return htmlspecialchars((string) $s, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    }

    /** src/Site/cizim/ içindeki SVG */
    public static function cizim(string $ad, string $sinif = ''): string
    {
        $s = (string) file_get_contents(__DIR__ . '/cizim/' . $ad . '.svg');
        return $sinif === '' ? $s : preg_replace('/<svg /', '<svg class="' . $sinif . '" ', $s, 1);
    }

    /** Dosya değişince adresi de değişir: tarayıcı eski biçimi kullanmaz */
    public static function varlik(string $yol): string
    {
        $d = is_dir(MM_KOK . '/public') ? MM_KOK . '/public' : MM_KOK;
        return $yol . '?s=' . substr(hash('sha256', (string) @filemtime($d . $yol) . @filesize($d . $yol)), 0, 8);
    }

    public static function basliklar(int $durum): void
    {
        http_response_code($durum);
        header('Content-Type: text/html; charset=utf-8');
        header("Content-Security-Policy: default-src 'none'; script-src 'self'; style-src 'self'; img-src 'self' data:; font-src 'self'; connect-src 'self'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'");
        header('X-Content-Type-Options: nosniff');
        header('X-Frame-Options: DENY');
        header('Permissions-Policy: camera=(), microphone=(), geolocation=()');
    }

    /** Sayfalar/$dosya.php bir dizi döndürür: baslik, tanim, govde, ayrıca durum, sade, gizli, ust */
    public static function sayfa(string $dosya, ?string $ziyaretNo): void
    {
        $s = require __DIR__ . '/Sayfalar/' . $dosya . '.php';
        self::yaz($s + ['durum' => 200, 'tanim' => '', 'gizli' => false, 'genis' => false], $ziyaretNo);
    }

    public static function mesaj(string $baslik, string $metin, int $durum): void
    {
        self::yaz([
            'baslik' => $baslik, 'tanim' => '', 'durum' => $durum, 'gizli' => true, 'genis' => false,
            'govde' => '<div class="mesaj">' . self::cizim('mirnav-atki') . '<h1>' . self::e($baslik) . '</h1><p>' . self::e($metin) . '</p>'
                . ($durum === 503 ? '' : '<p><a class="dugme" href="/">Ana sayfaya dön</a></p>') . '</div>',
        ], null);
    }

    /** @param array<string,mixed> $s */
    private static function yaz(array $s, ?string $no): void
    {
        self::basliklar($s['durum']);
        header('Cache-Control: ' . ($s['gizli'] ? 'no-store' : 'private, no-cache'));
        header('Referrer-Policy: ' . ($s['gizli'] ? 'no-referrer' : 'strict-origin-when-cross-origin'));
        if ($s['gizli']) {
            header('X-Robots-Tag: noindex');
        }
        $baslik = $s['genis'] ? 'Matematik Macerası: ilkokul için oyunlarla matematik' : $s['baslik'] . ' | Matematik Macerası';
        $adres = Ayar::metin('site.adres');
        echo '<!DOCTYPE html><html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">'
            . '<title>' . self::e($baslik) . '</title>' . ($s['tanim'] !== '' ? '<meta name="description" content="' . self::e($s['tanim']) . '">' : '')
            . '<meta name="theme-color" content="#7FDCEB"><meta property="og:title" content="' . self::e($baslik) . '"><meta property="og:image" content="' . self::e($adres) . '/assets/simge-512.png"><meta property="og:locale" content="tr_TR">'
            . '<link rel="icon" type="image/png" href="/favicon.png"><link rel="apple-touch-icon" href="/assets/simge-192.png">'
            . '<link rel="preload" href="/assets/yazi/Baloo2-800.woff2" as="font" type="font/woff2" crossorigin>'
            . '<link rel="stylesheet" href="' . self::varlik('/assets/site.css') . '">'
            . '<script src="' . self::varlik('/assets/site.js') . '" defer' . ($no !== null ? ' data-n="' . $no . '"' : '') . '></script></head>'
            . '<body' . ($s['genis'] ? ' class="ana"' : '') . '><a class="atla" href="#icerik">İçeriğe geç</a>'
            . '<header class="ust"><a class="marka" href="/"><img src="/assets/simge-192.png" width="44" height="44" alt=""><span>Matematik Macerası</span></a>'
            . '<nav aria-label="Ana menü"><a href="/destek">Destek</a><a href="/gizlilik">Gizlilik</a></nav></header>'
            . '<main id="icerik"' . ($s['genis'] ? '' : ' class="kagit"') . '>' . $s['govde'] . '</main>'
            . '<footer class="alt"><div><strong>Matematik Macerası</strong><nav aria-label="Alt menü"><a href="/gizlilik">Gizlilik ve KVKK</a><a href="/destek">Destek</a><a href="/hesap-silme">Hesap silme</a></nav>'
            . (Ayar::metin('yasal.ad') !== '' ? '<p>' . self::e(Ayar::metin('yasal.ad')) . '</p>' : '') . '</div></footer></body></html>';
    }
}
