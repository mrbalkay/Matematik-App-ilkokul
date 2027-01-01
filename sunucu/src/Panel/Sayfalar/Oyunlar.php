<?php
declare(strict_types=1);

namespace Matematik\Panel\Sayfalar;

use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;
use Matematik\Hizmet\Mufredat;
use Matematik\Panel\Donem;
use Matematik\Panel\Form;
use Matematik\Panel\Gorunum;
use Matematik\Panel\Grafik;
use Matematik\Panel\Liste;
use Matematik\Panel\Panel;

final class Oyunlar
{
    public static function goster(): void
    {
        $d = new Donem(7);
        $oyun = Panel::suz('oyun', array_keys(Mufredat::OYUNLAR));
        $sinif = Panel::suz('sinif', [1, 2, 3, 4]);
        $uye = Panel::suz('uye', ['0', '1']);
        $sonuc = Panel::suz('sonuc', ['bitti', 'birakildi']);
        $suzgec = ['oyun' => $oyun, 'sinif' => $sinif, 'uye' => $uye, 'sonuc' => $sonuc];
        $l = new Liste('/oyunlar', $d->parametre() + $suzgec);
        $l->kosul('o.liste = 2 AND o.zaman >= ? AND o.zaman < ?', $d->anlar());
        $nerede = 'gun BETWEEN ? AND ?';
        $p = [$d->bas, $d->son];
        foreach (['oyun' => $oyun, 'sinif' => $sinif, 'uye' => $uye] as $s => $v) {
            if ($v !== '') {
                $l->kosul("o.$s = ?", [$v]);
                $nerede .= " AND $s = ?";
                $p[] = $v;
            }
        }
        if ($sonuc !== '') {
            $l->kosul('o.tur = ?', ["oyun_$sonuc"]);
        }
        $sec = 'o.zaman, o.kurulum_id, o.uye, o.uye_id, o.tur, o.ada, o.oyun, o.sinif, o.yildiz, o.dogru, o.yanlis, o.soru, o.saniye, k.uuid';
        $bag = 'LEFT JOIN kurulumlar k ON k.id = o.kurulum_id';
        if (Liste::csvMi()) {
            $l->csv('oyunlar', $sec, 'olaylar o', $bag, 'o.zaman DESC', ['Zaman', 'Kurulum', 'Sınıf', 'Ada', 'Oyun', 'Sonuç', 'Yıldız', 'Doğru', 'Yanlış', 'Bırakılan soru', 'Saniye', 'Üyelik'], static fn (array $r): array => [
                Zaman::goster($r['zaman'], 'd.m.Y H:i:s'), $r['uuid'] === null ? '' : strtoupper(bin2hex(substr($r['uuid'], 0, 3))), $r['sinif'], Mufredat::ada((string) $r['ada']), Mufredat::oyun($r['oyun']),
                $r['tur'] === 'oyun_bitti' ? 'Tamamlandı' : 'Bırakıldı', $r['yildiz'], $r['dogru'], $r['yanlis'], $r['soru'], $r['saniye'], $r['uye'] ? 'Üye' : 'Üyesiz',
            ]);
        }
        $n = [Gorunum::class, 'n'];
        $t = 'SUM(basladi) basladi, SUM(bitti) bitti, SUM(birakildi) birakildi, SUM(yildiz) yildiz, SUM(dogru) dogru, SUM(yanlis) yanlis, SUM(saniye) saniye';
        $genel = array_map('intval', Vt::satir("SELECT $t FROM gunluk_oyun WHERE $nerede", $p));
        $h = Liste::suzgec('/oyunlar', $d, [
            Form::secim('Oyun', 'oyun', ['' => 'Hepsi'] + Mufredat::OYUNLAR, $oyun),
            Form::secim('Sınıf', 'sinif', ['' => 'Hepsi', '1' => '1. sınıf', '2' => '2. sınıf', '3' => '3. sınıf', '4' => '4. sınıf'], $sinif),
            Form::secim('Üyelik', 'uye', ['' => 'Hepsi', '1' => 'Üye', '0' => 'Üyesiz'], $uye),
            Form::secim('Sonuç (liste)', 'sonuc', ['' => 'Hepsi', 'bitti' => 'Tamamlandı', 'birakildi' => 'Bırakıldı'], $sonuc),
        ]);
        $oynanan = $genel['bitti'] + $genel['birakildi'];
        if ($oynanan > 0) {
            $h .= Gorunum::bilgi([
                'Oynanan' => $n($oynanan), 'Tamamlanan' => $n($genel['bitti']) . ' <small>' . Gorunum::yuzde($genel['bitti'], $oynanan) . '</small>', 'Doğru cevap oranı' => Gorunum::yuzde($genel['dogru'], $genel['dogru'] + $genel['yanlis']),
                'Ortalama yıldız' => $genel['bitti'] > 0 ? number_format($genel['yildiz'] / $genel['bitti'], 1, ',', '.') : '—', 'Ortalama süre' => Gorunum::sure($genel['saniye'] / $oynanan),
            ]);
            $konu = [];
            foreach (Vt::hepsi("SELECT * FROM (SELECT SUBSTRING(ada, 3) konu, SUM(dogru) d, SUM(dogru + yanlis) t FROM gunluk_oyun WHERE $nerede GROUP BY konu) x WHERE t > 0 ORDER BY d / t", $p) as $r) {
                $konu[] = [Gorunum::e(Mufredat::KONULAR[$r['konu']] ?? $r['konu']), $r['d'] / $r['t'] * 100, Gorunum::yuzde($r['d'], $r['t']) . ' <small>' . $n($r['t']) . ' cevap</small>'];
            }
            $oyunlar = array_map(
                static fn (array $r): array => [Gorunum::e(Mufredat::oyun($r['oyun'])), (int) $r['n'], $n($r['n']) . ' <small>' . Gorunum::yuzde($r['bitti'], $r['n']) . ' tamamlandı</small>'],
                Vt::hepsi("SELECT * FROM (SELECT oyun, SUM(bitti + birakildi) n, SUM(bitti) bitti FROM gunluk_oyun WHERE $nerede GROUP BY oyun) x WHERE n > 0 ORDER BY n DESC", $p)
            );
            $h .= '<div class="iki">' . Gorunum::bolum('En zorlanılan konular', Grafik::yatay($konu, 100.0), '<span class="soluk">Doğru cevap oranı, düşükten yükseğe</span>')
                . Gorunum::bolum('Oyunlara göre', Grafik::yatay($oyunlar), '<span class="soluk">Oynanma sayısı</span>') . '</div>'
                . Gorunum::bolum('Adalar', self::adalar($nerede, $p, $t, $d), '<span class="soluk">Bırakılma oranı yüksek olan üstte</span>');
        }
        $h .= Gorunum::bolum('Tek tek oyunlar', $l->html($sec, 'olaylar o', $bag, 'o.zaman DESC', ['Zaman', 'Oyun', 'Ada', 'Sonuç', '#Doğru', '#Yanlış', '#Süre', 'Üyelik', 'Kurulum'], static fn (array $r): array => [
            Zaman::goster($r['zaman']), Gorunum::e(Mufredat::oyun($r['oyun'])), self::ada((string) $r['ada']), self::sonuc($r), $r['dogru'] === null ? '—' : $n($r['dogru']), $r['yanlis'] === null ? '—' : $n($r['yanlis']),
            Gorunum::sure($r['saniye']), Gorunum::uyelik($r['uye'], $r['uye_id']), Gorunum::kurulum($r['kurulum_id'], $r['uuid']),
        ], 'Bu süzgeçle oyun kaydı yok.'));
        Gorunum::sayfa('oyunlar', 'Oyunlar', $h, $d->sekmeler('/oyunlar', array_filter($suzgec, 'strlen')));
    }

    public static function ada(string $ada): string
    {
        return Gorunum::e(Mufredat::ada($ada)) . ' <small>' . (int) $ada . '. sınıf</small>';
    }

    /** @param array<string,mixed> $r */
    public static function sonuc(array $r): string
    {
        return $r['tur'] === 'oyun_bitti' ? Gorunum::yildiz($r['yildiz']) : '<span class="soluk">' . (int) $r['soru'] . '. soruda bırakıldı</span>';
    }

    /** @param list<mixed> $p */
    private static function adalar(string $nerede, array $p, string $t, Donem $d): string
    {
        $soru = [];
        foreach (Vt::hepsi('SELECT ada, soru, SUM(sayi) n FROM gunluk_birakma WHERE gun BETWEEN ? AND ? GROUP BY ada, soru ORDER BY n DESC', [$d->bas, $d->son]) as $r) {
            $soru[$r['ada']] ??= (int) $r['soru'];
        }
        $s = [];
        foreach (Vt::hepsi("SELECT * FROM (SELECT ada, $t FROM gunluk_oyun WHERE $nerede GROUP BY ada) x WHERE bitti + birakildi > 0 ORDER BY birakildi / (bitti + birakildi) DESC, birakildi DESC", $p) as $r) {
            $o = $r['bitti'] + $r['birakildi'];
            $s[] = [self::ada((string) $r['ada']), Gorunum::n($o), Gorunum::yuzde($r['birakildi'], $o), isset($soru[$r['ada']]) ? $soru[$r['ada']] . '. soru' : '—',
                Gorunum::yuzde($r['dogru'], $r['dogru'] + $r['yanlis']), $r['bitti'] > 0 ? number_format($r['yildiz'] / $r['bitti'], 1, ',', '.') : '—', Gorunum::sure($r['saniye'] / $o)];
        }
        return Gorunum::tablo(['Ada', '#Oynanan', '#Bırakılan', '#En çok bırakılan yer', '#Doğru oranı', '#Yıldız', '#Ortalama süre'], $s);
    }
}
