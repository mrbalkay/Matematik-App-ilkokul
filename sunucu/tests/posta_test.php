<?php
declare(strict_types=1);

// SMTP: gönderim ve sertifika hatasının nedeni. Sahte SMTP sunucusu bu dosyanın kendisidir ("smtp" parametresiyle).
if (($argv[1] ?? '') === 'smtp') {
    $s = stream_socket_server('tcp://127.0.0.1:0', $no, $h, STREAM_SERVER_BIND | STREAM_SERVER_LISTEN, stream_context_create(['ssl' => ['local_cert' => $argv[2]]]));
    echo substr((string) strrchr((string) stream_socket_get_name($s, false), ':'), 1) . "\n";
    while ($c = @stream_socket_accept($s, 60)) {
        fwrite($c, "220 deneme\r\n");
        $veri = false;
        while (($l = fgets($c)) !== false) {
            if ($veri) {
                file_put_contents($argv[2] . '.giden', $l, FILE_APPEND);
                if ($l !== ".\r\n") {
                    continue;
                }
                $veri = false;
            }
            if (str_starts_with($l, 'STARTTLS')) {
                fwrite($c, "220 basla\r\n");
                if (@stream_socket_enable_crypto($c, true, STREAM_CRYPTO_METHOD_TLS_SERVER) !== true) {
                    break;
                }
                continue;
            }
            $veri = str_starts_with($l, 'DATA');
            fwrite($c, $veri ? "354 yaz\r\n" : "250 tamam\r\n");
        }
        fclose($c);
    }
    exit;
}
require __DIR__ . '/ortak.php';

use Matematik\Cekirdek\Ayar;
use Matematik\Hizmet\Posta;

$pem = tempnam(sys_get_temp_dir(), 'mm-smtp');
$a = openssl_pkey_new(['private_key_bits' => 2048]);
openssl_x509_export(openssl_csr_sign(openssl_csr_new(['commonName' => 'baska.ornek.test'], $a), null, $a, 2), $sertifika);
openssl_pkey_export($a, $ozel);
file_put_contents($pem, $sertifika . $ozel);
$p = proc_open([PHP_BINARY, __FILE__, 'smtp', $pem], [1 => ['pipe', 'w']], $b);
$kapi = (int) fgets($b[1]);

Ayar::koy('posta.dizin', '');
Ayar::koy('posta.gonderen', 'site@ornek.test');
Ayar::koy('posta.smtp_sunucu', '127.0.0.1');
Ayar::koy('posta.smtp_port', $kapi);
$hata = static function (string $guvenlik): string {
    Ayar::koy('posta.smtp_guvenlik', $guvenlik);
    try {
        Posta::yolla('alici@ornek.test', 'Konu', 'Metin');
        return '';
    } catch (RuntimeException $e) {
        return $e->getMessage();
    }
};
esit('', $hata(''), 'şifresiz yerel sunucuya gider');
icerir(base64_encode('Metin'), (string) file_get_contents("$pem.giden"), 'gövde ulaştı');
$m = $hata('tls');
icerir('STARTTLS başarısız', $m, 'güvenilmeyen sertifika reddedilir');
icerir('certificate', $m, 'ileti nedeni söyler');
Ayar::koy('posta.smtp_port', 1);
icerir('refused', $hata('tls'), 'bağlantı hatasının nedeni');
proc_terminate($p);
array_map('unlink', glob("$pem*") ?: []);
bitir();
