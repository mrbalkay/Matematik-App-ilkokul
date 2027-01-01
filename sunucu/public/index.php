<?php
declare(strict_types=1);

// Matematik Macerası ön denetleyicisi: dosya olmayan her istek buradan geçer.
// nginx: try_files $uri $uri/ /index.php?$args · Apache: .htaccess · Geliştirme: php -S … tests/gelistirme.php

// PHP 8.1 öncesinde kod derlenmez; boş 500 yerine nedeni söyle
if (PHP_VERSION_ID < 80100) {
    http_response_code(500);
    header('Content-Type: text/plain; charset=utf-8');
    echo 'Bu site PHP 8.1 veya üstünü gerektirir; çalışan sürüm ' . PHP_VERSION . ".\nHestia > Web > alan adı > Düzenle bölümünden PHP sürümünü değiştirin.\n";
    exit(1);
}

// Düz yerleşimde (public_html) src bu klasörde, depo yerleşiminde bir üsttedir
require __DIR__ . (is_dir(__DIR__ . '/src') ? '' : '/..') . '/src/baslat.php';

\Matematik\Site\Yonlendirici::calistir($_SERVER['REQUEST_METHOD'] ?? 'GET', $_SERVER['REQUEST_URI'] ?? '/');
