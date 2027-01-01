<?php
declare(strict_types=1);

// Kod kökü: depo yerleşiminde sunucu/, düz yerleşimde public_html/
if (!defined('MM_KOK')) {
    define('MM_KOK', dirname(__DIR__));
}

spl_autoload_register(static function (string $sinif): void {
    if (!str_starts_with($sinif, 'Matematik\\')) {
        return;
    }
    $yol = __DIR__ . '/' . str_replace('\\', '/', substr($sinif, 10)) . '.php';
    if (is_file($yol)) {
        require $yol;
    }
});

\Matematik\Cekirdek\Ayar::yukle();
date_default_timezone_set('UTC');
