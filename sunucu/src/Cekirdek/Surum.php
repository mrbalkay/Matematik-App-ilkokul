<?php
declare(strict_types=1);

namespace Matematik\Cekirdek;

/** Çalışan paketin sürümü (config/surum.php dosyasını deploy/paketle.sh yazar) */
final class Surum
{
    /** @return array{surum:string,commit:string,derlendi:string} */
    public static function bilgi(): array
    {
        static $b = null;
        if ($b === null) {
            $d = MM_KOK . '/config/surum.php';
            $v = is_file($d) ? require $d : [];
            $b = ['surum' => (string) ($v['surum'] ?? 'geliştirme'), 'commit' => (string) ($v['commit'] ?? ''), 'derlendi' => (string) ($v['derlendi'] ?? '')];
        }
        return $b;
    }

    public static function metin(): string
    {
        $b = self::bilgi();
        return $b['surum'] . ($b['commit'] !== '' ? ' · ' . substr($b['commit'], 0, 7) : '');
    }
}
