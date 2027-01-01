<?php
declare(strict_types=1);

namespace Matematik\Panel\Sayfalar;

use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;
use Matematik\Panel\Donem;
use Matematik\Panel\Form;
use Matematik\Panel\Gorunum;
use Matematik\Panel\Grafik;
use Matematik\Panel\Liste;
use Matematik\Panel\Panel;

final class Ziyaretler
{
    private const CIHAZ = ['telefon' => 'Telefon', 'tablet' => 'Tablet', 'bilgisayar' => 'Bilgisayar', 'diger' => 'Diğer'];

    public static function goster(): void
    {
        $d = new Donem(7);
        $kim = Panel::suz('kim', ['insan', 'bot', 'belirsiz']);
        $yol = Panel::suz('yol', ['/', '/gizlilik', '/destek', '/hesap-silme']);
        $l = new Liste('/ziyaretler', $d->parametre() + ['kim' => $kim, 'yol' => $yol]);
        $l->kosul('z.zaman >= ? AND z.zaman < ?', $d->anlar());
        if ($kim !== '') {
            $l->kosul(['insan' => 'z.insan = 1', 'bot' => 'z.bot IS NOT NULL', 'belirsiz' => 'z.insan = 0 AND z.bot IS NULL'][$kim]);
        }
        if ($yol !== '') {
            $l->kosul('z.yol = ?', [$yol]);
        }
        $tur = static fn (array $r): string => $r['bot'] !== null ? 'Bot: ' . $r['bot'] : ($r['insan'] ? 'İnsan' : 'Belirsiz');
        if (Liste::csvMi()) {
            $l->csv('ziyaretler', 'z.*', 'ziyaretler z', '', 'z.zaman DESC', ['Zaman', 'Sayfa', 'Geldiği site', 'Ziyaretçi', 'Cihaz', 'Tarayıcı', 'İşletim sistemi'], static fn (array $r): array => [
                Zaman::goster($r['zaman'], 'd.m.Y H:i:s'), $r['yol'], $r['kaynak'] ?? '', $tur($r), self::CIHAZ[$r['cihaz']], $r['tarayici'], $r['isletim'],
            ]);
        }
        $t = Vt::satir('SELECT SUM(ziyaret) ziyaret, SUM(ziyaret_tekil) tekil, SUM(ziyaret_bot) bot FROM gunluk WHERE gun BETWEEN ? AND ?', [$d->bas, $d->son]);
        $n = [Gorunum::class, 'n'];
        $kir = static function (string $alan, callable $ad, string $ek = '') use ($d, $n): string {
            $r = Vt::hepsi("SELECT $alan a, COUNT(*) n FROM ziyaretler WHERE gun BETWEEN ? AND ? AND insan = 1 $ek GROUP BY a ORDER BY n DESC LIMIT 10", [$d->bas, $d->son]);
            return Grafik::yatay(array_map(static fn (array $x): array => [$ad($x['a']), (int) $x['n'], $n($x['n'])], $r));
        };
        $gunler = $d->gun < 7 ? null : $d->gunler();
        $h = Gorunum::bilgi(['Ziyaret' => $n($t['ziyaret']), 'Tekil ziyaretçi' => $n($t['tekil']) . ' <small>her gün ayrı sayılır</small>', 'Bot' => $n($t['bot'])]);
        $sayfalar = Gorunum::bolum('Sayfalar', $kir('yol', static fn ($x): string => Gorunum::e($x)));
        if ($gunler === null) {
            $h .= '<div class="uc">' . $sayfalar;
        } else {
            $v = array_column(Vt::hepsi('SELECT gun, ziyaret FROM gunluk WHERE gun BETWEEN ? AND ?', [$d->bas, $d->son]), 'ziyaret', 'gun');
            $h .= '<div class="iki">' . Gorunum::bolum('Günlük ziyaret', Grafik::cubuk('Günlük ziyaret', $gunler, ['Ziyaret' => array_map(static fn (string $g): int => (int) ($v[$g] ?? 0), $gunler)])) . $sayfalar;
        }
        $h .= Gorunum::bolum('Geldiği site', $kir('kaynak', static fn ($x): string => $x === null ? 'Doğrudan ya da bilinmiyor' : Gorunum::e($x)))
            . Gorunum::bolum('Cihaz', $kir('cihaz', static fn ($x): string => self::CIHAZ[$x])) . '</div>'
            . Gorunum::bolum('Kayıtlar', Liste::suzgec('/ziyaretler', $d, [
                Form::secim('Ziyaretçi', 'kim', ['' => 'Hepsi', 'insan' => 'İnsan', 'bot' => 'Bot', 'belirsiz' => 'Belirsiz'], $kim),
                Form::secim('Sayfa', 'yol', ['' => 'Hepsi', '/' => 'Ana sayfa', '/gizlilik' => '/gizlilik', '/destek' => '/destek', '/hesap-silme' => '/hesap-silme'], $yol),
            ]) . $l->html('z.*', 'ziyaretler z', '', 'z.zaman DESC', ['Zaman', 'Sayfa', 'Geldiği site', 'Ziyaretçi', 'Cihaz', 'Tarayıcı'], static fn (array $r): array => [
                Zaman::goster($r['zaman']), Gorunum::e($r['yol']), $r['kaynak'] === null ? '<span class="soluk">—</span>' : Gorunum::e($r['kaynak']), Gorunum::rozet($tur($r), $r['insan'] ? 'iyi' : 'notr'), self::CIHAZ[$r['cihaz']], Gorunum::e($r['tarayici'] . ', ' . $r['isletim']),
            ], 'Bu süzgeçle ziyaret yok.') . '<p class="soluk">Sayfadaki betiği çalıştıranlar insan, kendini tanıtan tarayıcı robotları bot sayılır. “İzlenmek istemiyorum” ayarı açık olanlar hiç kaydedilmez. IP adresi tutulmaz.</p>');
        Gorunum::sayfa('ziyaretler', 'Ziyaretler', $h, $d->sekmeler('/ziyaretler', array_filter(['kim' => $kim, 'yol' => $yol], 'strlen')));
    }
}
