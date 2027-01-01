<?php
declare(strict_types=1);

// Bütün testler:  MM_VT_SUNUCU=127.0.0.1 MM_VT_AD=mm_test MM_VT_KULLANICI=… MM_VT_SIFRE=… php tests/calistir.php [test adı]
// DİKKAT: verilen veritabanındaki bütün tabloları siler; bu yüzden adı "test" içermek zorundadır.
$vt = (string) getenv('MM_VT_AD');
if (!str_contains($vt, 'test')) {
    fwrite(STDERR, "MM_VT_AD 'test' içermeli (tablolar silinir).\n");
    exit(2);
}
$pdo = new PDO('mysql:host=' . (getenv('MM_VT_SUNUCU') ?: '127.0.0.1') . ';port=' . (getenv('MM_VT_PORT') ?: '3306') . ";dbname=$vt", (string) getenv('MM_VT_KULLANICI'), (string) getenv('MM_VT_SIFRE'), [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$kok = dirname(__DIR__);
$kaldi = 0;

foreach (glob(__DIR__ . '/' . ($argv[1] ?? '*') . '_test.php') as $sira => $dosya) {
    echo basename($dosya, '_test.php') . "\n";
    $pdo->exec('SET FOREIGN_KEY_CHECKS = 0');
    foreach ($pdo->query('SHOW TABLES')->fetchAll(PDO::FETCH_COLUMN) as $t) {
        $pdo->exec("DROP TABLE `$t`");
    }
    $pdo->exec('SET FOREIGN_KEY_CHECKS = 1');
    $gecici = sys_get_temp_dir() . '/mm-test-' . bin2hex(random_bytes(6));
    mkdir("$gecici/ayar", 0700, true);
    mkdir("$gecici/posta");
    $sihirbaz = str_contains($dosya, 'sihirbaz');
    $kapi = 8110 + $sira;
    $ortam = ['MM_AYAR_DIZIN' => "$gecici/ayar", 'MM_POSTA_DIZINI' => "$gecici/posta", 'TEST_ADRES' => "http://127.0.0.1:$kapi", 'PHP_CLI_SERVER_WORKERS' => '6'] + getenv();
    if (!$sihirbaz) {
        $ortam += ['MM_ADRES' => "http://127.0.0.1:$kapi", 'MM_GIZLI' => base64_encode(random_bytes(32)), 'MM_SINIR_CARPANI' => str_contains($dosya, 'guvenlik') ? '1' : '1000'];
        file_put_contents("$gecici/ayar/kurulum-kilidi.php", "<?php return [];\n");
        file_put_contents("$gecici/ayar/ayar.php", "<?php return ['yasal' => ['ad' => 'Deneme Sahibi', 'adres' => 'Deneme Mah. 1, Ankara', 'eposta' => 'destek@ornek.test']];\n");
        $p = proc_open([PHP_BINARY, "$kok/database/goc.php"], [1 => ['file', '/dev/null', 'w'], 2 => STDERR], $b, null, $ortam);
        if (proc_close($p) !== 0) {
            exit(1);
        }
    }
    // Sihirbaz veritabanını formdan öğrenmeli: sunucusuna bağlantı bilgisi verilmez
    $sunucuOrtami = $sihirbaz ? array_filter($ortam, static fn (string $a): bool => !str_starts_with($a, 'MM_VT_'), ARRAY_FILTER_USE_KEY) : $ortam;
    $sunucu = proc_open([PHP_BINARY, '-d', 'display_errors=0', '-d', 'error_log=' . "$gecici/hata.log", '-S', "127.0.0.1:$kapi", '-t', "$kok/public", __DIR__ . '/gelistirme.php'], [1 => ['file', '/dev/null', 'w'], 2 => ['file', '/dev/null', 'w']], $b2, null, $sunucuOrtami);
    for ($i = 0; $i < 50 && !@fsockopen('127.0.0.1', $kapi); $i++) {
        usleep(100000);
    }
    $p = proc_open([PHP_BINARY, $dosya], [1 => STDOUT, 2 => STDERR], $b3, null, $ortam);
    $kaldi += proc_close($p) !== 0 ? 1 : 0;
    proc_terminate($sunucu);
    $log = preg_grep('/\[matematik\]|PHP (Fatal|Warning|Notice|Deprecated)/', @file("$gecici/hata.log") ?: []);
    if ($log !== []) {
        echo "  Hata günlüğünde beklenmeyen satırlar:\n    " . implode('    ', array_map(static fn (string $x): string => mb_substr($x, 0, 400), array_slice($log, 0, 8)));
        $kaldi++;
    }
    foreach (array_merge(glob("$gecici/*/*") ?: [], glob("$gecici/*") ?: []) as $y) {
        is_dir($y) ? @rmdir($y) : @unlink($y);
    }
    @rmdir($gecici);
}
echo $kaldi === 0 ? "Bütün testler geçti.\n" : "$kaldi test dosyasında sorun var.\n";
exit($kaldi === 0 ? 0 : 1);
