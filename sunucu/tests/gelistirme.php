<?php
// Yalnızca geliştirme ve test:  php -S 127.0.0.1:8080 -t public tests/gelistirme.php
// nginx'teki gibi var olan dosyayı doğrudan sunar, gerisini ön denetleyiciye verir.
$yol = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
if ($yol === '/setup.php' || (!str_ends_with($yol, '.php') && is_file($_SERVER['DOCUMENT_ROOT'] . $yol))) {
    return false;
}
require $_SERVER['DOCUMENT_ROOT'] . '/index.php';
