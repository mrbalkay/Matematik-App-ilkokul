<?php
declare(strict_types=1);

namespace Matematik\Hizmet;

use Matematik\Cekirdek\Dogrula;
use Matematik\Cekirdek\Hata;
use Matematik\Cekirdek\Kasa;
use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;

/**
 * Üyenin ilerleme yedeği. Çocukların takma adlarını içerdiği için şifreli durur; panelde yalnızca tarihi görünür.
 * İyimser sürüm: istemci en son gördüğü sürümü gönderir (hiç yedek yoksa 0), sunucuda başkası varsa 409 döner.
 */
final class Yedek
{
    public const EN_BUYUK = 262144;

    /** @return array<string,mixed> surum 0 ve veri null: yedek yok */
    public static function al(int $uyeId): array
    {
        $r = Vt::satir('SELECT surum, kutu, guncelleme FROM yedekler WHERE uye_id = ?', [$uyeId]);
        return [
            'surum' => (int) ($r['surum'] ?? 0),
            'veri' => $r === null ? null : json_decode(Kasa::ac((string) $r['kutu'], 'yedek:' . $uyeId), false, 64, JSON_THROW_ON_ERROR),
            'zaman' => Zaman::iso($r['guncelleme'] ?? null),
        ];
    }

    /** @return int yeni sürüm */
    public static function koy(int $uyeId, \stdClass $v): int
    {
        $surum = Dogrula::tam($v, 'surum', 0, 2_000_000_000);
        if (!($v->veri ?? null) instanceof \stdClass) {
            throw Hata::gecersiz("'veri' bir nesne olmalıdır.");
        }
        $metin = (string) json_encode($v->veri, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_PRESERVE_ZERO_FRACTION);
        if (strlen($metin) > self::EN_BUYUK) {
            throw new Hata(413, 'cok_buyuk', 'Yedek en çok 256 KB olabilir.');
        }
        $kutu = Kasa::kilitle($metin, 'yedek:' . $uyeId);
        if ($surum === 0) {
            $oldu = Vt::calistir('INSERT IGNORE INTO yedekler (uye_id, surum, kutu, guncelleme) VALUES (?, 1, ?, UTC_TIMESTAMP())', [$uyeId, $kutu])->rowCount() === 1;
        } else {
            $oldu = Vt::calistir('UPDATE yedekler SET surum = surum + 1, kutu = ?, guncelleme = UTC_TIMESTAMP() WHERE uye_id = ? AND surum = ?', [$kutu, $uyeId, $surum])->rowCount() === 1;
        }
        if (!$oldu) {
            throw new Hata(409, 'yedek_cakismasi', 'Yedek başka bir cihazda değişmiş.', self::al($uyeId));
        }
        return $surum + 1;
    }
}
