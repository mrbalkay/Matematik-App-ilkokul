<?php
declare(strict_types=1);

// Kurulum sihirbazı.
// 1) SSH ile site klasöründe:  php setup.php anahtar
// 2) Tarayıcıda /setup.php adresini açıp anahtarı girin. Kurulum bitince bu sayfa kapanır (404).
if (PHP_VERSION_ID < 80100) {
    http_response_code(500);
    header('Content-Type: text/plain; charset=utf-8');
    echo 'Bu site PHP 8.1 veya üstünü gerektirir; çalışan sürüm ' . PHP_VERSION . ".\nHestia > Web > alan adı > Düzenle bölümünden PHP sürümünü değiştirin.\n";
    exit(1);
}
require __DIR__ . (is_dir(__DIR__ . '/src') ? '' : '/..') . '/src/baslat.php';

if (PHP_SAPI === 'cli') {
    exit(\Matematik\Kurulum\Komut::calistir($argv));
}
\Matematik\Kurulum\Sihirbaz::web();
