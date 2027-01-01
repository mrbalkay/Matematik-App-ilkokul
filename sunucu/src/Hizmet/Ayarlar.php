<?php
declare(strict_types=1);

namespace Matematik\Hizmet;

use Matematik\Cekirdek\Vt;

/** Panelden değiştirilen ayarlar (ayarlar tablosu, JSON değer) */
final class Ayarlar
{
    public const VARSAYILAN = [
        'bildirim_etkin' => true,
        'duyuru' => ['etkin' => false, 'baslik' => '', 'metin' => ''],
        'en_dusuk_surum' => '',
        'magaza_ios' => '',
        'magaza_android' => '',
        // Ham olay ve ziyaret kayıtlarının saklandığı ay. Gizlilik metni en çok 13 ay der; üst sınır budur.
        'saklama_ay' => 13,
        'izinli_ip' => [],
        'son_gunluk_gorev' => '',
    ];

    /** @var array<string,mixed>|null */
    private static ?array $veri = null;

    public static function al(string $ad): mixed
    {
        if (self::$veri === null) {
            self::$veri = self::VARSAYILAN;
            foreach (Vt::hepsi('SELECT ad, deger FROM ayarlar') as $r) {
                self::$veri[$r['ad']] = json_decode((string) $r['deger'], true);
            }
        }
        return self::$veri[$ad] ?? null;
    }

    public static function koy(string $ad, mixed $deger): void
    {
        Vt::calistir(
            'INSERT INTO ayarlar (ad, deger) VALUES (?, ?) ON DUPLICATE KEY UPDATE deger = VALUES(deger)',
            [$ad, json_encode($deger, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR)]
        );
        self::$veri = null;
    }

    public static function saklamaAy(): int
    {
        return max(1, min(13, (int) self::al('saklama_ay')));
    }

    /** GET /ayar yanıtı @return array<string,mixed> */
    public static function uygulama(): array
    {
        $etkin = (bool) self::al('bildirim_etkin');
        $d = self::al('duyuru');
        return [
            'bildirimler' => [
                'etkin' => $etkin,
                'kaliplar' => $etkin ? Vt::hepsi('SELECT kod, baslik, metin, dilim FROM bildirim_kaliplari WHERE etkin = 1 ORDER BY sira, kod') : [],
            ],
            'duyuru' => !empty($d['etkin']) && ($d['baslik'] ?? '') !== '' ? ['baslik' => $d['baslik'], 'metin' => $d['metin']] : null,
            'en_dusuk_surum' => self::al('en_dusuk_surum') ?: null,
        ];
    }
}
