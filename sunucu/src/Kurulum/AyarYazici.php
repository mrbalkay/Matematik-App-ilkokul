<?php
declare(strict_types=1);

namespace Matematik\Kurulum;

use Matematik\Cekirdek\Ayar;

/** Ayar klasörüne PHP dosyası yazar: önce geçici dosya, sonra taşıma (yarım dosya kalmaz), izin 0640. */
final class AyarYazici
{
    /** Klasör yoksa oluşturur; root çalıştırdıysa sahibini site kullanıcısı yapar (PHP-FPM okuyabilsin) */
    public static function klasor(): string
    {
        $d = Ayar::dizin();
        if (!is_dir($d) && !@mkdir($d, 0750, true) && !is_dir($d)) {
            throw new \RuntimeException("Ayar klasörü oluşturulamadı: $d");
        }
        self::sahiplendir($d, dirname($d));
        return $d;
    }

    private static function sahiplendir(string $yol, string $ornek): void
    {
        if (function_exists('posix_getuid') && posix_getuid() === 0) {
            @chown($yol, (int) fileowner($ornek));
            @chgrp($yol, (int) filegroup($ornek));
        }
    }

    /** @param array<string,mixed> $veri */
    public static function yaz(string $ad, array $veri, string $aciklama): void
    {
        $d = self::klasor();
        $gecici = @tempnam($d, '.ayar-');
        if ($gecici === false || dirname($gecici) !== $d) {
            throw new \RuntimeException("Ayar klasörüne yazılamıyor: $d");
        }
        $tamam = file_put_contents($gecici, "<?php\n// $aciklama\nreturn " . var_export($veri, true) . ";\n") !== false
            && chmod($gecici, 0640) && rename($gecici, "$d/$ad");
        if (!$tamam) {
            @unlink($gecici);
            throw new \RuntimeException("$ad yazılamadı: $d");
        }
        self::sahiplendir("$d/$ad", $d);
        if (function_exists('opcache_invalidate')) {
            @opcache_invalidate("$d/$ad", true);
        }
    }

    /** @return array<string,mixed> */
    public static function oku(string $ad): array
    {
        $y = Ayar::dizin() . '/' . $ad;
        if (!is_file($y)) {
            return [];
        }
        if (!is_readable($y)) {
            throw new \RuntimeException("$ad okunamıyor. Dosya büyük olasılıkla root'a ait; sahibini site kullanıcısı yapın: $y");
        }
        if (function_exists('opcache_invalidate')) {
            @opcache_invalidate($y, true);
        }
        $v = require $y;
        return is_array($v) ? $v : [];
    }

    /** @param array<string,mixed> $deger var olan ayar.php ile birleştirilir */
    public static function birlestir(array $deger): void
    {
        $yeni = array_replace_recursive(self::oku('ayar.php'), $deger);
        self::yaz('ayar.php', $yeni, 'Matematik Macerası sunucu ayarları. Kurulum sihirbazı yazdı. Bu dosyayı ayrıca yedekleyin.');
        Ayar::yukle();
    }
}
