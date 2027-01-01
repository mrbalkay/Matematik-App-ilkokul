<?php
declare(strict_types=1);

// Hız sınırları bu testte gerçek değerleriyle çalışır (MM_SINIR_CARPANI=1)
require __DIR__ . '/ortak.php';

use Matematik\Cekirdek\Vt;
use Matematik\Panel\IpListesi;
use Matematik\Panel\Totp;

// Panel adresi yalnızca /mathx
$yok = istek('GET', '/boyle-bir-sayfa-yok');
esit(404, $yok['durum'], 'olmayan sayfa 404');
foreach (['/admin', '/admin/', '/yonetim', '/panel', '/mathx2', '/wp-admin', '/setup.php', '/src/baslat.php', '/config/ayar.php', '/database/goc.php', '/deploy/paketle.sh', '/.git/config'] as $yol) {
    $y = istek('GET', $yol);
    esit([404, $yok['govde']], [$y['durum'], $y['govde']], "$yol olağan 404 verir");
}
$y = istek('GET', '/robots.txt');
esit([200, false], [$y['durum'], str_contains($y['govde'], 'mathx')], 'robots.txt paneli anmaz');
foreach (['site.css', 'site.js', 'panel.css', 'panel.js'] as $d) {
    dogru(!str_contains((string) file_get_contents(MM_KOK_TEST . "/public/assets/$d"), 'mathx'), "$d panelin adresini içermez");
}
$y = istek('GET', '/mathx');
esit([303, '/mathx/giris'], [$y['durum'], $y['baslik']['location']], 'girişe yönlendirir');
$y = istek('GET', '/mathx/giris');
icerir('noindex', $y['baslik']['x-robots-tag'], 'noindex başlığı');
dogru(preg_match("/script-src 'nonce-[A-Za-z0-9_-]{43}'/", $y['baslik']['content-security-policy']) === 1, 'CSP nonce');
dogru(istek('GET', '/mathx/giris')['baslik']['content-security-policy'] !== $y['baslik']['content-security-policy'], 'nonce her istekte değişir');
foreach (['__Host-', 'secure', 'HttpOnly', 'SameSite=Strict'] as $o) {
    icerir($o, $y['baslik']['set-cookie'], "giriş çerezi: $o");
}

// Giriş ve CSRF
$t = Tarayici::yonetici();
esit(400, $t->yolla('/mathx/bildirimler/durdur', [], 'yanlis')['durum'], 'CSRF jetonsuz POST');
esit(400, istek('POST', '/mathx/giris', ['kullanici' => 'deneme', 'sifre' => 'cok-gizli-sifre'], ['Form' => 1])['durum'], 'giriş formu da CSRF ister');
$jeton = $t->cerez['__Host-mm_oturum'];
esit(null, Vt::deger('SELECT 1 FROM yonetici_oturumlari WHERE jeton_ozet = ?', [$jeton]), 'oturum jetonu açık saklanmaz');
$t->git('/mathx');
esit(303, $t->yolla('/mathx/cikis', [])['durum'], 'çıkış');
esit(303, istek('GET', '/mathx', null, ['Cookie' => "__Host-mm_oturum=$jeton"])['durum'], 'çıkıştan sonra eski çerez geçmez');

// İki aşamalı doğrulama: RFC 6238 örneği ve kodun tek kullanımı
esit('287082', Totp::kod('GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ', 59), 'RFC 6238 test değeri');
$gizli = Totp::gizliUret();
Vt::calistir('UPDATE yoneticiler SET totp_gizli = ?', [$gizli]);
$gir = static function (string $kod, string $sifre = 'cok-gizli-sifre', ?string $ip = null, string $ad = 'deneme'): array {
    $t = new Tarayici($ip);
    $t->git('/mathx/giris');
    return $t->yolla('/mathx/giris', ['kullanici' => $ad, 'sifre' => $sifre, 'kod' => $kod]);
};
esit(403, $gir('')['durum'], 'kod olmadan girilmez');
$kod = Totp::kod($gizli);
esit(303, $gir($kod)['durum'], 'doğru kodla girilir');
esit(403, $gir($kod)['durum'], 'aynı kod ikinci kez geçmez');
Vt::calistir('UPDATE yoneticiler SET totp_gizli = NULL');

// Panel giriş sınırı
Vt::calistir('DELETE FROM hiz_siniri');
$kodlar = [];
for ($i = 0; $i < 12; $i++) {
    $kodlar[] = $gir('', 'yanlis-sifre-' . $i)['durum'];
}
esit([403, 429], [$kodlar[0], end($kodlar)], 'panel girişinde deneme sınırı');
esit(429, $gir('')['durum'], 'sınır dolunca doğru şifre de beklemeli');
dogru((int) Vt::deger("SELECT COUNT(*) FROM islem_gunlugu WHERE islem = 'giris.basarisiz'") >= 10, 'başarısız girişler günlükte');
esit(303, $gir('', 'cok-gizli-sifre', '127.0.0.9')['durum'], 'başka adresteki yönetici dışarıda kalmaz');
// Dağıtık saldırı: bütün adreslerin ortak sınırı
Vt::calistir('DELETE FROM hiz_siniri');
\Matematik\Cekirdek\Ayar::koy('sinir.carpan', 1);
for ($i = 0; $i < 100; $i++) {
    \Matematik\Cekirdek\Sinir::say('panel-giris:deneme', 100, 3600);
}
esit(429, $gir('', 'cok-gizli-sifre', '127.0.0.10')['durum'], 'ada yönelik dağıtık denemeler yavaşlatılır');
$kurtar = proc_open([PHP_BINARY, MM_KOK_TEST . '/public/setup.php', 'yonetici', 'deneme'], [1 => ['pipe', 'w']], $b);
$c = (string) stream_get_contents($b[1]);
esit(0, proc_close($kurtar), 'SSH ile kurtarma');
preg_match('/Yeni şifre: (\S+)/', $c, $m);
esit(303, $gir('', $m[1] ?? '', '127.0.0.10')['durum'], 'kurtarılan yönetici beklemeden girer');
// Yazılan ad kayıtlı değilse saklanmaz
$gir('', 'yanlis-sifre', '127.0.0.11', 'anne@ornek.test');
esit([null, '127.0.0.11'], array_values(Vt::satir("SELECT hedef, ip FROM islem_gunlugu WHERE islem = 'giris.basarisiz' ORDER BY id DESC LIMIT 1")), 'kayıtlı olmayan ad günlüğe yazılmaz');
esit('deneme', Vt::deger("SELECT hedef FROM islem_gunlugu WHERE islem = 'giris.basarisiz' AND hedef IS NOT NULL LIMIT 1"), 'yöneticinin adı yazılır');
icerir('30 gün sonra silinir', istek('GET', '/gizlilik')['govde'], 'gizlilik metni deneme kayıtlarını anlatır');
Vt::calistir('DELETE FROM hiz_siniri');

// IP listesi: dışarıdakine olağan 404
\Matematik\Hizmet\Ayarlar::koy('izinli_ip', ['203.0.113.0/24']);
$y = istek('GET', '/mathx/giris');
esit([404, $yok['govde']], [$y['durum'], $y['govde']], 'izinli olmayan IP sitenin 404 sayfasını görür');
esit(404, istek('GET', '/mathx/giris', null, ['X-Forwarded-For' => '203.0.113.5'])['durum'], 'X-Forwarded-For ile aşılamaz');
Vt::calistir("DELETE FROM ayarlar WHERE ad = 'izinli_ip'");
esit([[['10.0.0.0/8', '2001:db8::1'], ['abc']], true, false], [IpListesi::coz("10.0.0.0/8, 2001:db8::1\nabc"), IpListesi::iceriyor(['10.0.0.0/8'], '10.9.9.9'), IpListesi::iceriyor(['10.0.0.0/8'], '11.0.0.1')], 'IP listesi');

// API sınırları
api('POST', '/uye/kayit', ['eposta' => 'hedef@ornek.test', 'sifre' => 'sifre-12345', 'onay' => true, 'metin_surumu' => '1']);
$kodlar = [];
for ($i = 0; $i < 10; $i++) {
    $y = api('POST', '/uye/giris', ['eposta' => 'hedef@ornek.test', 'sifre' => "deneme-$i-xx"]);
    $kodlar[] = $y['durum'];
}
esit([401, 429], [$kodlar[0], end($kodlar)], 'üye girişinde deneme sınırı');
dogru((int) ($y['baslik']['retry-after'] ?? 0) > 0, 'Retry-After');
for ($i = 0; $i < 5; $i++) {
    $y = api('POST', '/uye/sifre-unuttum', ['eposta' => 'hedef@ornek.test']);
}
esit(429, $y['durum'], 'sıfırlama postası sınırı');

// Bozuk gövdeler 500 üretmez
$k = kurulumAc();
foreach (['', '[]', '{', 'null', '{"olaylar":{"a":1}}', '{"olaylar":[null,1,"a",[]]}', "{\"olaylar\":[{\"no\":\"\xff\"}]}", str_repeat('[', 5000)] as $g) {
    $y = istek('POST', '/api/v1/olay', $g, ['Authorization' => 'Bearer ' . $k['jeton'], 'Content-Type' => 'application/json']);
    dogru(in_array($y['durum'], [200, 400], true), 'bozuk gövde: ' . substr($g, 0, 24), (string) $y['durum']);
}
esit(413, istek('POST', '/api/v1/olay', str_repeat('a', 200000), ['Authorization' => 'Bearer ' . $k['jeton'], 'Content-Type' => 'application/json'])['durum'], 'büyük gövde');

// HTTPS zorunluluğu ve kurulmamış site: sunucu değişkenleri elle verilir
$calistir = static function (array $sunucu, string $yol, string $ayar): array {
    $kod = '$_SERVER = ' . var_export($sunucu + ['REQUEST_METHOD' => 'GET', 'REQUEST_URI' => $yol, 'HTTP_HOST' => 'ornek.test', 'REMOTE_ADDR' => '192.0.2.1'], true) . ' + $_SERVER;'
        . 'require ' . var_export(realpath(MM_KOK_TEST) . '/src/baslat.php', true) . ';\Matematik\Site\Yonlendirici::calistir("GET", ' . var_export($yol, true) . ');fwrite(STDERR, (string) http_response_code());';
    $p = proc_open([PHP_BINARY, '-r', $kod], [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $b, null, ['MM_AYAR_DIZIN' => $ayar] + getenv());
    $c = stream_get_contents($b[1]);
    $d = stream_get_contents($b[2]);
    proc_close($p);
    return [(int) $d, (string) $c];
};
$ayar = (string) getenv('MM_AYAR_DIZIN');
esit(301, $calistir(['SERVER_PORT' => '80'], '/', $ayar)[0], 'http site 301');
[$d, $g] = $calistir(['SERVER_PORT' => '80'], '/api/v1/saglik', $ayar);
esit([403, 'https_gerekli'], [$d, json_decode($g, true)['hata']['kod'] ?? null], 'http API reddi');
esit(200, $calistir(['SERVER_PORT' => '80', 'HTTPS' => 'on'], '/api/v1/saglik', $ayar)[0], 'https çalışır');
mkdir("$ayar/bos");
[$d, $g] = $calistir(['SERVER_PORT' => '443'], '/mathx', "$ayar/bos");
rmdir("$ayar/bos");
esit([503, true], [$d, str_contains($g, 'Çok yakında')], 'kurulmamış sitede bekleme sayfası');
bitir();
