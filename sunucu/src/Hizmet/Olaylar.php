<?php
declare(strict_types=1);

namespace Matematik\Hizmet;

use Matematik\Cekirdek\Dogrula;
use Matematik\Cekirdek\Hata;
use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;

/**
 * Uygulama olaylarını doğrular, kaydeder ve günlük toplamlara ekler.
 * Yalnızca aşağıda adı geçen alanlar okunur; başka alan gelirse saklanmaz. Serbest metin kabul eden alan yoktur:
 * çocuğun takma adı yanlışlıkla gönderilse bile kayda geçemez.
 */
final class Olaylar
{
    public const EN_COK = 100;
    private const EN_ESKI = 30 * 86400;
    private const SAYFALAR = ['harita', 'cikartmalar', 'dolap', 'ebeveyn'];
    private const IZINLER = ['verildi', 'reddedildi', 'kapatildi', 'sorulmadi', 'acik', 'kapali', 'gecici', 'belirsiz'];

    /**
     * @param array<string,mixed> $kurulum Kurulum::gerekli() satırı
     * @param array<string,mixed>|null $oturum X-Uye oturumu. Yoksa yalnızca bitmiş bağlara bakılır: internetsiz çıkış
     *   sunucuya henüz ulaşmadıysa bağ açık kalır, çıkıştan sonra oynananlar hesaba yazılmaz.
     * @return array{kabul:int,reddedilen:list<array{sira:int,mesaj:string}>}
     */
    public static function kaydet(array $kurulum, ?array $oturum, mixed $olaylar): array
    {
        if (!is_array($olaylar) || $olaylar === [] || count($olaylar) > self::EN_COK) {
            throw Hata::gecersiz("'olaylar' 1-" . self::EN_COK . ' öğeli bir dizi olmalıdır.');
        }
        $satirlar = [];
        $red = [];
        foreach ($olaylar as $i => $o) {
            try {
                $satirlar[] = self::coz($o);
            } catch (Hata $h) {
                $red[] = ['sira' => $i, 'mesaj' => $h->getMessage()];
            }
        }
        if ($satirlar !== []) {
            $id = (int) $kurulum['id'];
            Vt::islem(static function () use ($id, $oturum, $satirlar): void {
                // Aynı kurulumun eşzamanlı istekleri sıraya girer: yinelenen olay iki kez sayılmaz
                $k = Vt::satir('SELECT id, platform, surum FROM kurulumlar WHERE id = ? FOR UPDATE', [$id]);
                if ($k === null) {
                    return;
                }
                if ($oturum !== null) {
                    Kurulum::bagla($id, $oturum);
                }
                Kurulum::kopukBaglariBitir($id);
                self::yaz($k, $satirlar, $oturum !== null);
            });
        }
        return ['kabul' => count($satirlar), 'reddedilen' => $red];
    }

    /** @return array<string,mixed> olaylar tablosunun sütunları */
    private static function coz(mixed $o): array
    {
        if (!$o instanceof \stdClass) {
            throw Hata::gecersiz('Olay bir nesne olmalıdır.');
        }
        $zaman = $o->zaman ?? null;
        if (!is_string($zaman) || preg_match('/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(\.\d{1,9})?(Z|[+-]\d\d:\d\d)$/D', $zaman) !== 1 || ($an = strtotime($zaman)) === false) {
            throw Hata::gecersiz("'zaman' ISO 8601 UTC olmalıdır.");
        }
        // Cihazın saati ileriyse şimdiye çekilir
        $an = min($an, time());
        if ($an < time() - self::EN_ESKI) {
            throw Hata::gecersiz('30 günden eski olay kabul edilmez.');
        }
        $tur = $o->tur ?? '';
        $v = ($o->veri ?? null) instanceof \stdClass ? $o->veri : new \stdClass();
        $ek = match ($tur) {
            'acilis' => ['liste' => 1, 'deger' => Dogrula::biri($v, 'kaynak', ['simge', 'bildirim'])],
            'oturum' => ['saniye' => Dogrula::tam($v, 'saniye', 0, 86400)],
            'oyun_basladi' => self::oyun($v),
            'oyun_bitti' => ['liste' => 2] + self::oyun($v) + [
                'yildiz' => Dogrula::tam($v, 'yildiz', 0, 3),
                'dogru' => Dogrula::tam($v, 'dogru', 0, 500),
                'yanlis' => Dogrula::tam($v, 'yanlis', 0, 500),
                'saniye' => Dogrula::tam($v, 'saniye', 0, 86400),
            ],
            'oyun_birakildi' => ['liste' => 2] + self::oyun($v) + [
                'soru' => Dogrula::tam($v, 'soru', 0, 500),
                'saniye' => Dogrula::tam($v, 'saniye', 0, 86400),
            ],
            'profil_eklendi' => ['sinif' => Dogrula::tam($v, 'sinif', 1, 4), 'deger' => Dogrula::biri($v, 'karakter', array_keys(Mufredat::KARAKTERLER))],
            'bildirim_izni' => ['deger' => Dogrula::biri($v, 'durum', self::IZINLER)],
            'bildirim_acildi' => ['deger' => self::kalip($v)],
            'sayfa' => ['deger' => Dogrula::biri($v, 'ad', self::SAYFALAR)],
            default => throw Hata::gecersiz('Bilinmeyen olay türü.'),
        };
        return ['no' => Dogrula::uuid($o->no ?? null, 'no'), 'tur' => $tur, 'zaman' => gmdate('Y-m-d H:i:s', $an), 'gun' => Zaman::gun($an)] + $ek;
    }

    /** @return array{ada:string,sinif:int,oyun:string} */
    private static function oyun(\stdClass $v): array
    {
        $sinif = Dogrula::tam($v, 'sinif', 1, 4);
        $ada = Dogrula::desen($v, 'ada', '/^[1-4]-[a-z]{2,12}$/D');
        // Yeni konu eklenince Mufredat::KONULAR da güncellenir; serbest metin kabul edilmez
        if ((int) $ada[0] !== $sinif || !isset(Mufredat::KONULAR[substr($ada, 2)])) {
            throw Hata::gecersiz("'ada' bilinmiyor ya da sınıfla uyuşmuyor.");
        }
        return ['ada' => $ada, 'sinif' => $sinif, 'oyun' => Dogrula::biri($v, 'tur', array_keys(Mufredat::OYUNLAR))];
    }

    /**
     * Kalıp kodu paneldeki metinlerden ya da uygulamanın içindeki hazır metinlerden gelir. Listede olmayan kod
     * (sonradan silinmiş bir metin olabilir) "diger" sayılır, kendisi yazılmaz.
     */
    private static function kalip(\stdClass $v): string
    {
        $kod = Dogrula::desen($v, 'kalip', '/^[a-z0-9]{1,20}([_-][a-z0-9]{1,16}){0,4}$/D');
        static $bilinen = null;
        $bilinen ??= array_fill_keys(array_merge(
            array_column(Vt::hepsi('SELECT kod FROM bildirim_kaliplari'), 'kod'),
            array_column(json_decode((string) file_get_contents(MM_KOK . '/database/bildirimler.json'), true) ?: [], 'kod')
        ), true);
        return isset($bilinen[$kod]) ? $kod : 'diger';
    }

    /** @param array<string,mixed> $k @param non-empty-list<array<string,mixed>> $satirlar */
    private static function yaz(array $k, array $satirlar, bool $uyeli): void
    {
        $id = (int) $k['id'];
        $baglar = Vt::hepsi('SELECT uye_id, baslangic, bitis FROM kurulum_uye WHERE kurulum_id = ?' . ($uyeli ? '' : ' AND bitis IS NOT NULL') . ' ORDER BY baslangic DESC', [$id]);
        $sutunlar = ['no', 'liste', 'tur', 'zaman', 'gun', 'uye', 'uye_id', 'ada', 'oyun', 'sinif', 'yildiz', 'dogru', 'yanlis', 'soru', 'saniye', 'deger'];
        $ekle = Vt::pdo()->prepare(
            'INSERT INTO olaylar (kurulum_id, platform, surum, ' . implode(', ', $sutunlar) . ') VALUES (?, ?, ?' . str_repeat(', ?', count($sutunlar)) . ') ON DUPLICATE KEY UPDATE id = id'
        );
        $gunluk = $oyunlar = $birakma = $sayac = [];
        $toplam = ['acilis' => 0, 'oyun' => 0, 'saniye' => 0];
        foreach ($satirlar as $s) {
            $uyeId = null;
            foreach ($baglar as $b) {
                if ($s['zaman'] >= $b['baslangic'] && ($b['bitis'] === null || $s['zaman'] < $b['bitis'])) {
                    $uyeId = (int) $b['uye_id'];
                    break;
                }
            }
            $s += ['liste' => 0, 'uye' => $uyeId === null ? 0 : 1, 'uye_id' => $uyeId];
            $ekle->execute([$id, $k['platform'], $k['surum'], ...array_map(static fn (string $a): mixed => $s[$a] ?? null, $sutunlar)]);
            if ($ekle->rowCount() !== 1) {
                continue; // daha önce gelmiş
            }
            $g = $s['gun'];
            $gunluk[$g] ??= [];
            $arttir = static function (string $ad, int $n = 1) use (&$gunluk, $g): void {
                $gunluk[$g][$ad] = ($gunluk[$g][$ad] ?? 0) + $n;
            };
            $sayim = static function (string $tur, string $deger) use (&$sayac, $g): void {
                $sayac["$g|$tur|$deger"] = ($sayac["$g|$tur|$deger"] ?? 0) + 1;
            };
            switch ($s['tur']) {
                case 'acilis':
                    $toplam['acilis']++;
                    $arttir('acilis');
                    $arttir('acilis_uye', $s['uye']);
                    $sayim('kaynak', $s['deger']);
                    $sayim('platform', $k['platform']);
                    $sayim('surum', $k['surum']);
                    break;
                case 'oturum':
                    $arttir('oturum_saniye', $s['saniye']);
                    break;
                case 'oyun_basladi':
                case 'oyun_bitti':
                case 'oyun_birakildi':
                    $a = "$g|{$s['ada']}|{$s['oyun']}|{$s['uye']}";
                    $oyunlar[$a] ??= array_fill_keys(['basladi', 'bitti', 'birakildi', 'yildiz', 'dogru', 'yanlis', 'saniye'], 0);
                    $oyunlar[$a][substr($s['tur'], 5)]++;
                    if ($s['tur'] === 'oyun_basladi') {
                        break;
                    }
                    foreach (['yildiz', 'dogru', 'yanlis', 'saniye'] as $alan) {
                        $oyunlar[$a][$alan] += $s[$alan] ?? 0;
                    }
                    if ($s['tur'] === 'oyun_birakildi') {
                        $birakma["$g|{$s['ada']}|{$s['soru']}"] = ($birakma["$g|{$s['ada']}|{$s['soru']}"] ?? 0) + 1;
                    }
                    $toplam['oyun']++;
                    $toplam['saniye'] += $s['saniye'];
                    $arttir('oyun');
                    $arttir('oyun_uyesiz', 1 - $s['uye']);
                    $arttir('oyun_saniye', $s['saniye']);
                    break;
                case 'profil_eklendi':
                    $sayim('sinif', (string) $s['sinif']);
                    $sayim('karakter', $s['deger']);
                    break;
                default:
                    $sayim(['bildirim_izni' => 'izin', 'bildirim_acildi' => 'bildirim', 'sayfa' => 'sayfa'][$s['tur']], $s['deger']);
            }
        }

        // Satırlar hep aynı sırayla kilitlenir: eşzamanlı istekler birbirini kilitlemez
        ksort($gunluk);
        ksort($oyunlar);
        ksort($birakma);
        ksort($sayac);
        foreach ($gunluk as $g => $artis) {
            $yeniGun = Vt::calistir('INSERT IGNORE INTO gunluk_kurulum (gun, kurulum_id) VALUES (?, ?)', [$g, $id])->rowCount() === 1;
            Gunluk::arttir($g, $artis + ($yeniGun ? ['aktif' => 1] : []));
        }
        foreach ($oyunlar as $a => $t) {
            [$g, $ada, $oyun, $uye] = explode('|', $a);
            Vt::calistir(
                'INSERT INTO gunluk_oyun (gun, ada, oyun, uye, sinif, basladi, bitti, birakildi, yildiz, dogru, yanlis, saniye) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                 ON DUPLICATE KEY UPDATE basladi = basladi + VALUES(basladi), bitti = bitti + VALUES(bitti), birakildi = birakildi + VALUES(birakildi),
                   yildiz = yildiz + VALUES(yildiz), dogru = dogru + VALUES(dogru), yanlis = yanlis + VALUES(yanlis), saniye = saniye + VALUES(saniye)',
                [$g, $ada, $oyun, $uye, $ada[0], ...array_values($t)]
            );
        }
        foreach ($birakma as $a => $n) {
            Vt::calistir('INSERT INTO gunluk_birakma (gun, ada, soru, sayi) VALUES (?, ?, ?, ?) ON DUPLICATE KEY UPDATE sayi = sayi + VALUES(sayi)', [...explode('|', $a), $n]);
        }
        foreach ($sayac as $a => $n) {
            [$g, $tur, $deger] = explode('|', $a);
            Gunluk::sayac($g, $tur, $deger, $n);
        }
        Vt::calistir(
            'UPDATE kurulumlar SET acilis = acilis + ?, oyun = oyun + ?, saniye = saniye + ?, son = UTC_TIMESTAMP() WHERE id = ?',
            [$toplam['acilis'], $toplam['oyun'], $toplam['saniye'], $id]
        );
    }
}
