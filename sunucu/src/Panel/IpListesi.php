<?php
declare(strict_types=1);

namespace Matematik\Panel;

/** İzinli IP listesi: tek adres (IPv4/IPv6) veya CIDR bloğu. */
final class IpListesi
{
    /** @return array{0:list<string>,1:list<string>} [geçerli girdiler, geçersiz girdiler] */
    public static function coz(string $metin): array
    {
        $iyi = [];
        $kotu = [];
        foreach (preg_split('/[\s,;]+/', trim($metin)) ?: [] as $oge) {
            if ($oge === '') {
                continue;
            }
            if (self::gecerli($oge)) {
                $iyi[] = $oge;
            } else {
                $kotu[] = $oge;
            }
        }
        return [array_values(array_unique($iyi)), $kotu];
    }

    public static function gecerli(string $girdi): bool
    {
        [$ip, $bit] = array_pad(explode('/', $girdi, 2), 2, null);
        $ikili = @inet_pton((string) $ip);
        if ($ikili === false) {
            return false;
        }
        if ($bit === null) {
            return true;
        }
        return ctype_digit($bit) && (int) $bit <= strlen($ikili) * 8;
    }

    /** @param list<string> $liste */
    public static function iceriyor(array $liste, string $ip): bool
    {
        $adres = @inet_pton($ip);
        if ($adres === false) {
            return false;
        }
        foreach ($liste as $girdi) {
            [$ag, $bit] = array_pad(explode('/', (string) $girdi, 2), 2, null);
            $agIkili = @inet_pton((string) $ag);
            if ($agIkili === false || strlen($agIkili) !== strlen($adres)) {
                continue;
            }
            $bit = $bit === null ? strlen($adres) * 8 : (int) $bit;
            $tam = intdiv($bit, 8);
            if (substr($adres, 0, $tam) !== substr($agIkili, 0, $tam)) {
                continue;
            }
            $kalan = $bit % 8;
            if ($kalan === 0) {
                return true;
            }
            $maske = (0xFF << (8 - $kalan)) & 0xFF;
            if ((ord($adres[$tam]) & $maske) === (ord($agIkili[$tam]) & $maske)) {
                return true;
            }
        }
        return false;
    }
}
