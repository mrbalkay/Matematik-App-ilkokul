<?php
declare(strict_types=1);

namespace Matematik\Hizmet;

use Matematik\Cekirdek\Istek;
use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;

/**
 * Çerezsiz site ziyareti sayımı. IP saklanmaz: ziyaretçi yalnızca HMAC(günlük tuz, IP + tarayıcı) ile ayırt edilir,
 * tuz gün bitince silinir. Do Not Track / Global Privacy Control gönderenler hiç kaydedilmez.
 * Sayfadaki küçük betik çalışınca (POST /z) görüntüleme "insan" sayılır.
 */
final class Ziyaret
{
    public const ONAY_DAKIKA = 30;

    private const BOTLAR = [
        'Googlebot', 'bingbot', 'YandexBot', 'Baiduspider', 'DuckDuckBot', 'Applebot', 'AhrefsBot', 'SemrushBot', 'MJ12bot', 'DotBot',
        'PetalBot', 'Bytespider', 'GPTBot', 'ClaudeBot', 'CCBot', 'facebookexternalhit', 'Twitterbot', 'LinkedInBot', 'WhatsApp',
        'TelegramBot', 'Slackbot', 'Discordbot', 'curl', 'Wget', 'python', 'Go-http-client', 'okhttp', 'Java/', 'HeadlessChrome',
        'Lighthouse', 'UptimeRobot', 'zgrab', 'Nmap', 'masscan', 'bot', 'crawler', 'spider',
    ];

    /** Görüntülemeyi kaydeder; sayfaya konacak numara ya da null */
    public static function kaydet(string $yol): ?string
    {
        if (($_SERVER['HTTP_DNT'] ?? '') === '1' || ($_SERVER['HTTP_SEC_GPC'] ?? '') === '1') {
            return null;
        }
        try {
            $ua = substr((string) ($_SERVER['HTTP_USER_AGENT'] ?? ''), 0, 512);
            $c = self::coz($ua);
            $no = random_bytes(16);
            Vt::ekle('ziyaretler', [
                'no' => $no, 'gun' => Zaman::gun(), 'zaman' => Zaman::utc(), 'ziyaretci' => self::ozet(Istek::istemciIp(), $ua),
                'yol' => mb_substr($yol, 0, 60), 'kaynak' => self::kaynak((string) ($_SERVER['HTTP_REFERER'] ?? '')),
            ] + $c);
            if ($c['bot'] !== null) {
                Gunluk::arttir(Zaman::gun(), ['ziyaret_bot' => 1]);
            }
            return bin2hex($no);
        } catch (\Throwable $e) {
            // Sayım hiçbir zaman sayfayı bozmamalı
            error_log('[matematik] ziyaret: ' . $e->getMessage());
            return null;
        }
    }

    /** POST /z: sayfadaki betiğin onayı */
    public static function onayla(mixed $no): void
    {
        if (!is_string($no) || preg_match('/^[a-f0-9]{32}$/D', $no) !== 1) {
            return;
        }
        Vt::islem(static function () use ($no): void {
            $no = hex2bin($no);
            $r = Vt::satir('SELECT id, gun, ziyaretci FROM ziyaretler WHERE no = ? AND insan = 0 AND bot IS NULL AND zaman > UTC_TIMESTAMP() - INTERVAL ' . self::ONAY_DAKIKA . ' MINUTE FOR UPDATE', [$no]);
            if ($r === null) {
                return;
            }
            $tekil = Vt::deger('SELECT 1 FROM ziyaretler WHERE gun = ? AND ziyaretci = ? AND insan = 1 LIMIT 1', [$r['gun'], $r['ziyaretci']]) === null;
            Vt::calistir('UPDATE ziyaretler SET insan = 1 WHERE id = ?', [$r['id']]);
            Gunluk::arttir((string) $r['gun'], ['ziyaret' => 1, 'ziyaret_tekil' => $tekil ? 1 : 0]);
        });
    }

    public static function ozet(string $ip, string $ua): string
    {
        $gun = Zaman::gun();
        $tuz = Vt::deger('SELECT tuz FROM ziyaret_tuzlari WHERE gun = ?', [$gun]);
        if ($tuz === null) {
            Vt::calistir('INSERT IGNORE INTO ziyaret_tuzlari (gun, tuz) VALUES (?, ?)', [$gun, random_bytes(32)]);
            // Söz cron'a bağlı kalmasın: yeni günün tuzu oluşurken eskiler silinir
            Vt::calistir('DELETE FROM ziyaret_tuzlari WHERE gun < ?', [$gun]);
            $tuz = Vt::deger('SELECT tuz FROM ziyaret_tuzlari WHERE gun = ?', [$gun]);
        }
        return substr(hash_hmac('sha256', $ip . '|' . $ua, (string) $tuz, true), 0, 16);
    }

    /** @return array{cihaz:string,tarayici:string,isletim:string,bot:?string} */
    public static function coz(string $ua): array
    {
        $var = static fn (string ...$a): bool => array_filter($a, static fn (string $x): bool => stripos($ua, $x) !== false) !== [];
        $bot = trim($ua) === '' ? 'kimliksiz' : null;
        foreach ($bot === null ? self::BOTLAR : [] as $b) {
            if ($var($b)) {
                $bot = $b;
                break;
            }
        }
        $isletim = match (true) {
            $var('iPhone', 'iPad', 'iPod') => 'iOS',
            $var('Android') => 'Android',
            $var('Windows') => 'Windows',
            $var('CrOS') => 'ChromeOS',
            $var('Macintosh', 'Mac OS X') => 'macOS',
            $var('Linux', 'X11') => 'Linux',
            default => 'Diğer',
        };
        $tarayici = match (true) {
            $var('Edg/', 'EdgA/', 'EdgiOS/') => 'Edge',
            $var('OPR/', 'Opera') => 'Opera',
            $var('SamsungBrowser') => 'Samsung Internet',
            $var('YaBrowser') => 'Yandex',
            $var('Firefox/', 'FxiOS/') => 'Firefox',
            $var('Chrome/', 'CriOS/') => 'Chrome',
            $var('Safari/') => 'Safari',
            default => 'Diğer',
        };
        $cihaz = match (true) {
            $var('iPad', 'Tablet') || ($var('Android') && !$var('Mobile')) => 'tablet',
            $var('Mobi', 'iPhone', 'iPod', 'Android') => 'telefon',
            in_array($isletim, ['Windows', 'macOS', 'Linux', 'ChromeOS'], true) => 'bilgisayar',
            default => 'diger',
        };
        return ['cihaz' => $cihaz, 'tarayici' => $tarayici, 'isletim' => $isletim, 'bot' => $bot];
    }

    /** Gelinen sitenin yalnızca alan adı; kendi sitemizse null */
    private static function kaynak(string $adres): ?string
    {
        $h = strtolower((string) parse_url($adres, PHP_URL_HOST));
        $kendi = strtolower(explode(':', (string) ($_SERVER['HTTP_HOST'] ?? ''))[0]);
        return $h === '' || $h === $kendi || preg_match('/^[a-z0-9.-]{1,190}$/D', $h) !== 1 ? null : $h;
    }
}
