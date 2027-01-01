<?php
declare(strict_types=1);

// Kullanım: php database/goc.php
// gocler/ klasöründeki adımları sırayla ve yalnızca bir kez uygular.
if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}
require dirname(__DIR__) . '/src/baslat.php';

try {
    $yapilan = \Matematik\Hizmet\Gocmen::uygula();
} catch (\Throwable $e) {
    fwrite(STDERR, 'HATA: ' . $e->getMessage() . "\n");
    exit(1);
}
foreach ($yapilan as $ad) {
    echo "$ad uygulandı\n";
}
echo $yapilan === [] ? "Veritabanı güncel.\n" : count($yapilan) . " adım uygulandı.\n";
