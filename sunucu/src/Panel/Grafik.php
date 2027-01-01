<?php
declare(strict_types=1);

namespace Matematik\Panel;

use Matematik\Cekirdek\Zaman;

/** Satır içi SVG grafikler. Renkler CSS sınıfından (s1, s2) gelir; her grafiğin tablo görünümü vardır. */
final class Grafik
{
    /**
     * Günlük çubuk grafik; birden çok seri üst üste yığılır. Geniş ve dar ekran için iki ayrı çizim üretilir: yazılar küçülmez.
     * @param list<string> $gunler "Y-m-d" @param array<string,list<int>> $seriler etiket => değerler @param list<string> $siniflar seri renkleri
     */
    public static function cubuk(string $baslik, array $gunler, array $seriler, array $siniflar = ['s1', 's2'], ?callable $bicim = null): string
    {
        $bicim ??= [Gorunum::class, 'n'];
        $toplam = array_map(static fn (int $i): int => array_sum(array_column($seriler, $i)), array_keys($gunler));
        if (max($toplam ?: [0]) === 0) {
            return Gorunum::bos('Bu dönemde kayıt yok.');
        }
        $h = '';
        if (count($seriler) > 1) {
            foreach (array_keys($seriler) as $i => $ad) {
                $h .= '<li><i class="' . $siniflar[$i] . '"></i>' . Gorunum::e($ad) . '</li>';
            }
            $h = '<ul class="gosterge">' . $h . '</ul>';
        }
        $h .= self::ciz($baslik, $gunler, $seriler, $siniflar, $toplam, $bicim, 540, 220, 'genis') . self::ciz($baslik, $gunler, $seriler, $siniflar, $toplam, $bicim, 340, 200, 'dar');
        $satir = [];
        foreach (array_reverse($gunler, true) as $i => $g) {
            $satir[] = [Zaman::kisaGun($g), ...array_map(static fn (array $d): string => $bicim($d[$i]), array_values($seriler))];
        }
        return '<div class="grafik">' . $h . '<details><summary>Tablo olarak göster</summary>' . Gorunum::tablo(['Gün', ...array_map(static fn (string $s): string => '#' . $s, array_keys($seriler))], $satir) . '</details></div>';
    }

    /** @param list<string> $gunler @param array<string,list<int>> $seriler @param list<string> $siniflar @param list<int> $toplam */
    private static function ciz(string $baslik, array $gunler, array $seriler, array $siniflar, array $toplam, callable $bicim, int $w, int $h, string $sinif): string
    {
        $sol = 58;
        $ust = 12;
        $pw = $w - $sol - 4;
        $ph = $h - $ust - 26;
        $n = count($gunler);
        $tavan = self::tavan(max($toplam), $bicim !== [Gorunum::class, 'n']);
        $adim = $pw / $n;
        $en = max(1.5, min(24.0, $adim - 2));
        $taban = $ust + $ph;
        $s = '<svg class="cizim ' . $sinif . '" viewBox="0 0 ' . $w . ' ' . $h . '" role="img" aria-label="' . Gorunum::e($baslik) . ', günlük. Değerler tabloda.">';
        foreach ([0, .5, 1] as $o) {
            $y = round($taban - $o * $ph, 1);
            $s .= '<path class="' . ($o === 0 ? 'taban' : 'izgara') . '" d="M' . $sol . ' ' . $y . 'H' . $w . '"/><text x="' . ($sol - 8) . '" y="' . ($y + 4) . '" text-anchor="end">' . $bicim($tavan * $o) . '</text>';
        }
        $aralik = max(1, (int) ceil($n / ($w > 400 ? 7 : 4)));
        $adlar = array_keys($seriler);
        foreach ($gunler as $i => $g) {
            $x = $sol + $i * $adim + ($adim - $en) / 2;
            $y = (float) $taban;
            $cubuk = '';
            $ipucu = Zaman::kisaGun($g);
            $dolu = array_keys(array_filter($adlar, static fn (string $a): bool => $seriler[$a][$i] > 0));
            foreach ($adlar as $k => $ad) {
                $v = $seriler[$ad][$i];
                $ipucu .= "\n" . (count($adlar) > 1 ? $ad . ': ' : '') . $bicim($v);
                if ($v <= 0) {
                    continue;
                }
                $boy = max(1.5, $v / $tavan * $ph - ($y < $taban ? 2 : 0)); // yığılan parçalar arasında 2 birim boşluk
                $y -= $boy + ($y < $taban ? 2 : 0);
                $r = $k === end($dolu) ? min(4.0, $en / 2, $boy) : 0.0;
                $cubuk .= sprintf('<path class="%s" d="M%.1f %.1fv%.1fq0 %.1f %.1f %.1fh%.1fq%.1f 0 %.1f %.1fv%.1fz"/>', $siniflar[$k], $x, $y + $boy, -($boy - $r), -$r, $r, -$r, $en - 2 * $r, $r, $r, $r, $boy - $r);
            }
            $s .= '<g data-ipucu="' . Gorunum::e($ipucu) . '"><rect x="' . round($sol + $i * $adim, 1) . '" y="' . $ust . '" width="' . round($adim, 1) . '" height="' . $ph . '"/>' . $cubuk . '</g>';
            if (($n - 1 - $i) % $aralik === 0) {
                $orta = $x + $en / 2;
                $s .= '<text x="' . round(min($orta, $w - 2), 1) . '" y="' . ($h - 7) . '" text-anchor="' . ($orta > $w - 18 ? 'end' : 'middle') . '">' . Zaman::kisaGun($g) . '</text>';
            }
        }
        return $s . '</svg>';
    }

    /** Yarısı da yuvarlak çıkan üst sınır; sürede tam dakika ya da saat */
    private static function tavan(int $v, bool $sure): float
    {
        if ($sure) {
            foreach ([120, 600, 1200, 3600, 7200] as $t) {
                if ($v <= $t) {
                    return $t;
                }
            }
            return self::tavan((int) ceil($v / 3600), false) * 3600;
        }
        $b = 10 ** floor(log10(max(1, $v)));
        foreach ([1, 2, 4, 6, 8, 10] as $k) {
            if ($v <= $k * $b && ($k * $b) % 2 === 0) {
                return $k * $b;
            }
        }
        return 10 * $b;
    }

    /** Yatay çubuklu sıralı liste @param list<array{0:string,1:float|int,2:string}> $s [güvenli HTML etiket, değer, gösterilen] */
    public static function yatay(array $s, ?float $tavan = null, string $bos = 'Bu dönemde kayıt yok.'): string
    {
        if ($s === []) {
            return Gorunum::bos($bos);
        }
        $t = $tavan ?? max(1, ...array_column($s, 1));
        $h = '';
        foreach ($s as [$ad, $v, $m]) {
            $h .= '<li><span>' . $ad . '</span><b>' . $m . '</b><svg viewBox="0 0 100 6" preserveAspectRatio="none" aria-hidden="true"><rect class="zemin" width="100" height="6"/><rect class="s1" width="' . round($v / $t * 100, 1) . '" height="6"/></svg></li>';
        }
        return '<ul class="yatay">' . $h . '</ul>';
    }

    /** Önceki döneme göre değişim */
    public static function degisim(int $simdi, int $once, callable $bicim): string
    {
        if ($once === 0) {
            return '<span class="degisim">Önceki dönem: 0</span>';
        }
        $o = (int) round(($simdi - $once) / $once * 100);
        return '<span class="degisim">' . ($o === 0 ? 'Önceki dönemle aynı' : '<b class="' . ($o > 0 ? 'artis' : 'dusus') . '">' . ($o > 0 ? '+' : '−') . '%' . Gorunum::n(abs($o)) . '</b> önceki: ' . $bicim($once)) . '</span>';
    }
}
