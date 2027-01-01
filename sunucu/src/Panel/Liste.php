<?php
declare(strict_types=1);

namespace Matematik\Panel;

use Matematik\Cekirdek\Vt;

/** Süzgeçli, sayfalı ve CSV'ye aktarılan kayıt listesi */
final class Liste
{
    private const BOYUT = 50;
    /** Bundan çok kayıt tam sayılmaz ("10.000+"): büyük tabloda her sayfada COUNT yapılmasın */
    private const SAYIM = 10000;

    /** @var list<string> */
    private array $kosul = [];
    /** @var list<mixed> */
    private array $p = [];

    /** @param array<string,string> $sakla adreste taşınan süzgeçler */
    public function __construct(private readonly string $adres, private readonly array $sakla = [])
    {
    }

    /** @param list<mixed> $p */
    public function kosul(string $sql, array $p = []): self
    {
        $this->kosul[] = $sql;
        array_push($this->p, ...$p);
        return $this;
    }

    private function nerede(): string
    {
        return $this->kosul === [] ? '' : ' WHERE ' . implode(' AND ', $this->kosul);
    }

    public static function csvMi(): bool
    {
        return ($_GET['bicim'] ?? '') === 'csv';
    }

    /**
     * @param string $sec "a, b" @param string $tablo "olaylar o" @param string $bag yalnızca gösterim için JOIN'ler (sayıma girmez)
     * @param callable(array<string,mixed>):list<string> $satir @param list<string> $basliklar
     */
    public function html(string $sec, string $tablo, string $bag, string $sira, array $basliklar, callable $satir, string $bos): string
    {
        $toplam = (int) Vt::deger("SELECT COUNT(*) FROM (SELECT 1 FROM $tablo" . $this->nerede() . ' LIMIT ' . (self::SAYIM + 1) . ') s', $this->p);
        if ($toplam === 0) {
            return Gorunum::bos($bos);
        }
        $cok = $toplam > self::SAYIM;
        $sayfalar = (int) ceil(min($toplam, self::SAYIM) / self::BOYUT);
        $s = max(1, min($sayfalar, (int) (is_string($_GET['s'] ?? null) ? $_GET['s'] : 1)));
        $r = Vt::hepsi("SELECT $sec FROM $tablo $bag" . $this->nerede() . " ORDER BY $sira LIMIT " . self::BOYUT . ' OFFSET ' . ($s - 1) * self::BOYUT, $this->p);
        $h = '<div class="liste-bas"><p>' . Gorunum::n(min($toplam, self::SAYIM)) . ($cok ? '+' : '') . ' kayıt' . ($cok ? '; eskileri görmek için tarih aralığını daraltın' : '') . '</p><a class="dugme sade" href="' . $this->bag(['bicim' => 'csv']) . '">CSV indir</a></div>'
            . Gorunum::tablo($basliklar, array_map($satir, $r));
        if ($sayfalar > 1) {
            $h .= '<nav class="sayfalama" aria-label="Sayfalar">' . ($s > 1 ? '<a class="dugme sade" href="' . $this->bag(['s' => $s - 1]) . '">Daha yeni</a>' : '<span></span>')
                . '<span>' . $s . ' / ' . $sayfalar . '</span>' . ($s < $sayfalar ? '<a class="dugme sade" href="' . $this->bag(['s' => $s + 1]) . '">Daha eski</a>' : '<span></span>') . '</nav>';
        }
        return $h;
    }

    /** @param array<string,mixed> $ek */
    private function bag(array $ek): string
    {
        return Gorunum::e(Panel::KOK . $this->adres . '?' . http_build_query(array_filter($this->sakla, static fn (string $x): bool => $x !== '') + $ek));
    }

    /**
     * CSV'yi satır satır gönderir (bellekte biriktirmez). Ayraç ";" ve BOM: Türkçe Excel doğrudan açar.
     * @param list<string> $basliklar @param callable(array<string,mixed>):list<mixed> $satir
     */
    public function csv(string $ad, string $sec, string $tablo, string $bag, string $sira, array $basliklar, callable $satir): never
    {
        // Arama metni üyenin adresi olabilir; günlükte yalnızca arama yapıldığı yazar
        Oturum::gunluge('csv', $ad, http_build_query(array_filter(['q' => ''] + $this->sakla, 'strlen') + (($this->sakla['q'] ?? '') !== '' ? ['arama' => 'var'] : [])));
        while (ob_get_level() > 0) {
            ob_end_clean();
        }
        set_time_limit(300);
        header('Content-Type: text/csv; charset=utf-8');
        header('Content-Disposition: attachment; filename="' . $ad . '-' . gmdate('Y-m-d') . '.csv"');
        header('Cache-Control: no-store');
        header('X-Robots-Tag: noindex');
        header('X-Content-Type-Options: nosniff');
        $c = fopen('php://output', 'wb');
        fwrite($c, "\xEF\xBB\xBF");
        fputcsv($c, $basliklar, ';', '"', '');
        Vt::pdo()->setAttribute(\PDO::MYSQL_ATTR_USE_BUFFERED_QUERY, false);
        $st = Vt::calistir("SELECT $sec FROM $tablo $bag" . $this->nerede() . " ORDER BY $sira", $this->p);
        while (($r = $st->fetch()) !== false) {
            // =, +, -, @ ile başlayan metin tablolama programında formül sayılır
            fputcsv($c, array_map(static fn ($d) => is_string($d) && preg_match('/^[=+\-@\t\r]/', $d) === 1 ? "'" . $d : $d, $satir($r)), ';', '"', '');
        }
        fclose($c);
        exit;
    }

    /** Süzgeç satırı: dönem düğmelerinin altında tek sıra @param list<string> $alanlar Form parçaları */
    public static function suzgec(string $adres, Donem $d, array $alanlar): string
    {
        return '<form class="suzgec" method="get" action="' . Panel::KOK . $adres . '">' . implode('', $alanlar)
            . Form::metin('Başlangıç', 'bas', $d->bas, '', '', 'date') . Form::metin('Bitiş', 'son', $d->son, '', '', 'date') . '<button class="dugme" type="submit">Süz</button></form>';
    }
}
