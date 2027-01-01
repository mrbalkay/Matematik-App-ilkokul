<?php
declare(strict_types=1);

namespace Matematik\Panel;

use Matematik\Cekirdek\Zaman;

/** Sayfaların ortak tarih aralığı: ?g=1|7|30|90 ya da ?bas=…&son=… (Türkiye günleri, ikisi de dahil) */
final class Donem
{
    public const SECENEKLER = [1 => 'Bugün', 7 => '7 gün', 30 => '30 gün', 90 => '90 gün'];

    public readonly string $bas;
    public readonly string $son;
    /** Seçili hazır dönem; özel aralıkta 0 */
    public readonly int $hazir;
    public readonly int $gun;

    public function __construct(int $varsayilan = 30)
    {
        $bugun = Zaman::gun();
        $b = self::tarih('bas');
        $s = self::tarih('son');
        if ($b !== null || $s !== null) {
            $s = min($s ?? $bugun, $bugun);
            $b = min($b ?? Zaman::gunEkle($s, -29), $s);
            // En uzun saklama süresinden geniş aralık anlamsız
            $b = max($b, Zaman::gunEkle($s, -420));
            $this->hazir = 0;
        } else {
            $g = (int) (is_string($_GET['g'] ?? null) ? $_GET['g'] : $varsayilan);
            $this->hazir = isset(self::SECENEKLER[$g]) ? $g : $varsayilan;
            $s = $bugun;
            $b = Zaman::gunEkle($s, 1 - $this->hazir);
        }
        [$this->bas, $this->son] = [$b, $s];
        $this->gun = (int) (new \DateTimeImmutable($b))->diff(new \DateTimeImmutable($s))->days + 1;
    }

    /** Adreste dönem seçiliyse o, değilse null: süzülmemiş hâli bütün kayıtlar olan listeler için */
    public static function secili(): ?self
    {
        return self::tarih('bas') !== null || self::tarih('son') !== null || isset(self::SECENEKLER[(int) (is_string($_GET['g'] ?? null) ? $_GET['g'] : 0)]) ? new self() : null;
    }

    private static function tarih(string $ad): ?string
    {
        $t = $_GET[$ad] ?? '';
        $d = is_string($t) ? \DateTimeImmutable::createFromFormat('!Y-m-d', $t) : false;
        return $d !== false && $d->format('Y-m-d') === $t ? $t : null;
    }

    /** @return array{0:string,1:string} aynı uzunluktaki önceki aralık */
    public function onceki(): array
    {
        return [Zaman::gunEkle($this->bas, -$this->gun), Zaman::gunEkle($this->bas, -1)];
    }

    /** @return array{0:string,1:string} UTC an aralığı: [dahil, hariç) */
    public function anlar(): array
    {
        return [Zaman::gunBasi($this->bas), Zaman::gunBasi(Zaman::gunEkle($this->son, 1))];
    }

    /** @return list<string> */
    public function gunler(): array
    {
        $o = [];
        for ($g = $this->bas; $g <= $this->son; $g = Zaman::gunEkle($g, 1)) {
            $o[] = $g;
        }
        return $o;
    }

    /** Dönem düğmeleri @param array<string,string> $sakla adreste korunacak süzgeçler */
    public function sekmeler(string $adres, array $sakla = []): string
    {
        $h = '';
        foreach (self::SECENEKLER as $g => $ad) {
            $h .= '<a href="' . Gorunum::e(Panel::KOK . $adres . '?' . http_build_query(['g' => $g] + $sakla)) . '"' . ($g === $this->hazir ? ' aria-current="true"' : '') . '>' . $ad . '</a>';
        }
        return '<nav class="sekmeler" aria-label="Dönem">' . $h . '</nav>';
    }

    public function metin(): string
    {
        return $this->bas === $this->son ? Zaman::kisaGun($this->bas) : Zaman::kisaGun($this->bas) . ' - ' . Zaman::kisaGun($this->son);
    }

    /** @return array<string,string> bağlantılarda taşınacak dönem parametreleri */
    public function parametre(): array
    {
        return $this->hazir > 0 ? ['g' => (string) $this->hazir] : ['bas' => $this->bas, 'son' => $this->son];
    }
}
