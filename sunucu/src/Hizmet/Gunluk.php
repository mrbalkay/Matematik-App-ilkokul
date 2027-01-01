<?php
declare(strict_types=1);

namespace Matematik\Hizmet;

use Matematik\Cekirdek\Vt;

/** Günlük toplamlar: olay gelirken artırılır, panel bunlardan okur */
final class Gunluk
{
    /** @param array<string,int> $artis gunluk tablosunun sütunları (koddan gelir, istekten değil) */
    public static function arttir(string $gun, array $artis): void
    {
        $artis = array_filter($artis);
        if ($artis === []) {
            return;
        }
        $s = array_keys($artis);
        Vt::calistir(
            'INSERT INTO gunluk (gun, ' . implode(', ', $s) . ') VALUES (?' . str_repeat(', ?', count($s)) . ') ON DUPLICATE KEY UPDATE '
                . implode(', ', array_map(static fn (string $k): string => "$k = $k + VALUES($k)", $s)),
            [$gun, ...array_values($artis)]
        );
    }

    public static function sayac(string $gun, string $tur, string $deger, int $n = 1): void
    {
        Vt::calistir('INSERT INTO gunluk_sayac (gun, tur, deger, sayi) VALUES (?, ?, ?, ?) ON DUPLICATE KEY UPDATE sayi = sayi + VALUES(sayi)', [$gun, $tur, $deger, $n]);
    }
}
