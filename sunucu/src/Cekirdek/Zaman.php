<?php
declare(strict_types=1);

namespace Matematik\Cekirdek;

/** UTC saatler ve Türkiye günleri */
final class Zaman
{
    private const AY = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];

    /** Şu an (UTC) + $saniye: "Y-m-d H:i:s" */
    public static function utc(int $saniye = 0): string
    {
        return gmdate('Y-m-d H:i:s', time() + $saniye);
    }

    public static function dilim(): \DateTimeZone
    {
        static $d = null;
        return $d ??= new \DateTimeZone('Europe/Istanbul');
    }

    /** Türkiye günü "Y-m-d"; $an: Unix zamanı */
    public static function gun(?int $an = null): string
    {
        return (new \DateTimeImmutable('@' . ($an ?? time())))->setTimezone(self::dilim())->format('Y-m-d');
    }

    public static function gunEkle(string $gun, int $fark): string
    {
        return (new \DateTimeImmutable($gun))->modify(($fark >= 0 ? '+' : '') . $fark . ' days')->format('Y-m-d');
    }

    /** Türkiye gününün başladığı UTC an */
    public static function gunBasi(string $gun): string
    {
        return (new \DateTimeImmutable($gun . ' 00:00:00', self::dilim()))->setTimezone(new \DateTimeZone('UTC'))->format('Y-m-d H:i:s');
    }

    /** UTC → panelde "06.12.2026 14:05" */
    public static function goster(?string $utc, string $bicim = 'd.m.Y H:i'): string
    {
        if ($utc === null || $utc === '') {
            return '—';
        }
        return (new \DateTimeImmutable($utc, new \DateTimeZone('UTC')))->setTimezone(self::dilim())->format($bicim);
    }

    /** UTC → API'de "2026-12-06T11:05:00Z" */
    public static function iso(?string $utc): ?string
    {
        return $utc === null ? null : str_replace(' ', 'T', substr($utc, 0, 19)) . 'Z';
    }

    /** "2026-12-06" → "6 Ara" */
    public static function kisaGun(string $gun): string
    {
        [, $a, $g] = explode('-', $gun);
        return (int) $g . ' ' . self::AY[(int) $a - 1];
    }
}
