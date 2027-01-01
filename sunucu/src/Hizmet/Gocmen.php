<?php
declare(strict_types=1);

namespace Matematik\Hizmet;

use Matematik\Cekirdek\Vt;

/** database/gocler/NNN_ad.php adımlarını sırayla ve yalnızca bir kez uygular. Adım SQL metni ya da fonksiyon döndürür. */
final class Gocmen
{
    /** Yarıda kalmış bir adım yeniden çalışınca: 1050 tablo var, 1060 sütun var, 1061 dizin var, 1826 kısıt var */
    private const ZATEN_VAR = [1050, 1060, 1061, 1826];

    /** @return array<string,string> ad => dosya */
    private static function dosyalar(): array
    {
        $o = [];
        foreach (glob(MM_KOK . '/database/gocler/*.php') ?: [] as $d) {
            $o[basename($d, '.php')] = $d;
        }
        ksort($o);
        return $o;
    }

    /** @return list<string> */
    public static function bekleyen(): array
    {
        Vt::pdo()->exec('CREATE TABLE IF NOT EXISTS gocler (ad VARCHAR(100) NOT NULL PRIMARY KEY, zaman DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4');
        $olan = array_column(Vt::hepsi('SELECT ad FROM gocler'), 'ad');
        return array_values(array_diff(array_keys(self::dosyalar()), $olan));
    }

    /** @return list<string> uygulanan adımlar */
    public static function uygula(): array
    {
        $dosyalar = self::dosyalar();
        $yapilan = [];
        foreach (self::bekleyen() as $ad) {
            $adim = require $dosyalar[$ad];
            if (is_callable($adim)) {
                $adim(Vt::pdo());
            } else {
                $sql = preg_replace('/^\s*--.*$/m', '', (string) $adim) ?? '';
                foreach (array_filter(array_map('trim', preg_split('/;\s*$/m', $sql) ?: [])) as $komut) {
                    try {
                        Vt::pdo()->exec($komut);
                    } catch (\PDOException $e) {
                        if (!in_array((int) ($e->errorInfo[1] ?? 0), self::ZATEN_VAR, true)) {
                            throw $e;
                        }
                    }
                }
            }
            Vt::ekle('gocler', ['ad' => $ad]);
            $yapilan[] = $ad;
        }
        return $yapilan;
    }
}
