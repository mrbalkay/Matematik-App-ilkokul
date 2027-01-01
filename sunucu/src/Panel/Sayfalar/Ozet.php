<?php
declare(strict_types=1);

namespace Matematik\Panel\Sayfalar;

use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;
use Matematik\Panel\Donem;
use Matematik\Panel\Gorunum;
use Matematik\Panel\Grafik;
use Matematik\Panel\Panel;

final class Ozet
{
    private const KAYNAK = ['simge' => 'Simgeden', 'bildirim' => 'Bildirimden'];
    private const SAYFA = ['harita' => 'Harita', 'cikartmalar' => 'Çıkartmalar', 'dolap' => 'Dolap', 'ebeveyn' => 'Ebeveyn bölümü'];

    public static function goster(): void
    {
        $d = new Donem(7);
        $s = self::toplam($d->bas, $d->son);
        $o = self::toplam(...$d->onceki());
        $n = [Gorunum::class, 'n'];
        // Bağlantı, kutudaki sayının kayıtlarını listeler: gereken ek süzgeç son öğededir
        $kutular = [
            ['Uygulama açılışı', 'acilis', '/acilislar', $n, $s['acilis_uye'] > 0 ? Gorunum::n($s['acilis_uye']) . ' tanesi üye girişiyle' : ''],
            ['Oynanan oyun', 'oyun', '/oyunlar', $n, ''],
            ['Üye olmadan oynanan', 'oyun_uyesiz', '/oyunlar', $n, 'Oyunların ' . Gorunum::yuzde($s['oyun_uyesiz'], $s['oyun']), ['uye' => '0']],
            ['Oyun süresi', 'oyun_saniye', '/oyunlar', [Gorunum::class, 'sure'], $s['oyun'] > 0 ? 'Oyun başına ' . Gorunum::sure($s['oyun_saniye'] / $s['oyun']) : ''],
            ['Aktif kurulum', 'aktif', '/kurulumlar', $n, 'Uygulamayı en az bir kez kullanan'],
            ['Yeni kurulum', 'yeni_kurulum', '/kurulumlar', $n, '', ['olcut' => 'ilk']],
            ['Yeni üye', 'yeni_uye', '/uyeler', $n, 'Toplam ' . Gorunum::n(Vt::deger('SELECT COUNT(*) FROM uyeler'))],
            ['Web ziyareti', 'ziyaret', '/ziyaretler', $n, Gorunum::n($s['ziyaret_tekil']) . ' tekil ziyaretçi'],
        ];
        $h = '<ul class="olcumler">';
        foreach ($kutular as $kutu) {
            [$ad, $k, $adres, $bicim, $not] = $kutu;
            $q = '?' . http_build_query($d->parametre() + ($kutu[5] ?? []));
            // Bugün henüz bitmedi: yüzde yanıltır, dünün toplamı olduğu gibi yazılır
            $degisim = $d->hazir === 1 ? '<span class="degisim">Dün: ' . $bicim($o[$k]) . '</span>' : Grafik::degisim($s[$k], $o[$k], $bicim);
            $h .= '<li><a href="' . Panel::KOK . $adres . Gorunum::e($q) . '"><span class="ad">' . $ad . '</span><strong data-k="' . $k . '">' . $bicim($s[$k]) . '</strong>' . $degisim . '<span class="not">' . $not . '</span></a></li>';
        }
        $h .= '</ul>';

        // Tek günlük grafik bir şey anlatmaz: Bugün seçiliyken son 14 gün çizilir
        $bas = $d->gun < 7 ? Zaman::gunEkle($d->son, -13) : $d->bas;
        $gunler = [];
        for ($g = $bas; $g <= $d->son; $g = Zaman::gunEkle($g, 1)) {
            $gunler[] = $g;
        }
        $v = array_column(Vt::hepsi('SELECT gun, acilis, acilis_uye, oyun, oyun_uyesiz, oyun_saniye, aktif, yeni_kurulum, ziyaret FROM gunluk WHERE gun BETWEEN ? AND ?', [$bas, $d->son]), null, 'gun');
        $al = static fn (string $k): array => array_map(static fn (string $g): int => (int) ($v[$g][$k] ?? 0), $gunler);
        $fark = static fn (array $a, array $b): array => array_map(static fn (int $x, int $y): int => max(0, $x - $y), $a, $b);
        $aralik = '<span class="soluk">' . Zaman::kisaGun($bas) . ' - ' . Zaman::kisaGun($d->son) . '</span>';
        $h .= '<div class="iki">'
            . Gorunum::bolum('Oynanan oyunlar', Grafik::cubuk('Oynanan oyunlar', $gunler, ['Üyesiz' => $al('oyun_uyesiz'), 'Üye' => $fark($al('oyun'), $al('oyun_uyesiz'))]), $aralik)
            . Gorunum::bolum('Uygulama açılışları', Grafik::cubuk('Uygulama açılışları', $gunler, ['Üyesiz' => $fark($al('acilis'), $al('acilis_uye')), 'Üye' => $al('acilis_uye')]), $aralik)
            . Gorunum::bolum('Aktif kurulumlar', Grafik::cubuk('Aktif kurulumlar', $gunler, ['Aktif kurulum' => $al('aktif')]), $aralik)
            . Gorunum::bolum('Oyun süresi', Grafik::cubuk('Oyun süresi', $gunler, ['Süre' => $al('oyun_saniye')], ['s1'], [Gorunum::class, 'sure']), $aralik)
            . Gorunum::bolum('Yeni kurulumlar', Grafik::cubuk('Yeni kurulumlar', $gunler, ['Yeni kurulum' => $al('yeni_kurulum')]), $aralik)
            . Gorunum::bolum('Web ziyaretleri', Grafik::cubuk('Web ziyaretleri', $gunler, ['Ziyaret' => $al('ziyaret')]), $aralik) . '</div>'
            . '<div class="uc">' . Gorunum::bolum('Platform', self::sayac($d, 'platform', [Gorunum::class, 'platform']))
            . Gorunum::bolum('Açılış kaynağı', self::sayac($d, 'kaynak', static fn (string $x): string => self::KAYNAK[$x] ?? Gorunum::e($x)))
            . Gorunum::bolum('Açılan ekranlar', self::sayac($d, 'sayfa', static fn (string $x): string => self::SAYFA[$x] ?? Gorunum::e($x))) . '</div>';
        Gorunum::sayfa('ozet', 'Özet', $h, $d->sekmeler('/'));
    }

    /** @return array<string,int> */
    private static function toplam(string $bas, string $son): array
    {
        $r = Vt::satir(
            'SELECT SUM(acilis) acilis, SUM(acilis_uye) acilis_uye, SUM(oyun) oyun, SUM(oyun_uyesiz) oyun_uyesiz, SUM(oyun_saniye) oyun_saniye, SUM(yeni_kurulum) yeni_kurulum, SUM(yeni_uye) yeni_uye,
                    SUM(ziyaret) ziyaret, SUM(ziyaret_tekil) ziyaret_tekil FROM gunluk WHERE gun BETWEEN ? AND ?',
            [$bas, $son]
        );
        $r['aktif'] = Vt::deger('SELECT COUNT(DISTINCT kurulum_id) FROM gunluk_kurulum WHERE gun BETWEEN ? AND ?', [$bas, $son]);
        return array_map('intval', $r);
    }

    /** gunluk_sayac kırılımı, yatay çubuklarla */
    public static function sayac(Donem $d, string $tur, callable $ad, string $bos = 'Bu dönemde kayıt yok.'): string
    {
        $r = Vt::hepsi('SELECT deger, SUM(sayi) n FROM gunluk_sayac WHERE gun BETWEEN ? AND ? AND tur = ? GROUP BY deger ORDER BY n DESC LIMIT 12', [$d->bas, $d->son, $tur]);
        $t = array_sum(array_column($r, 'n'));
        return Grafik::yatay(array_map(static fn (array $x): array => [$ad((string) $x['deger']), (int) $x['n'], Gorunum::n($x['n']) . ' <small>' . Gorunum::yuzde($x['n'], $t) . '</small>'], $r), (float) max(1, $t), $bos);
    }
}
