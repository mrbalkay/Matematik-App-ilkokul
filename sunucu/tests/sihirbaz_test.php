<?php
declare(strict_types=1);

require __DIR__ . '/ortak.php';

use Matematik\Cekirdek\Ayar;
use Matematik\Cekirdek\Vt;
use Matematik\Panel\Totp;

$komut = static function (string ...$a): array {
    $p = proc_open([PHP_BINARY, MM_KOK_TEST . '/public/setup.php', ...$a], [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $b);
    $c = stream_get_contents($b[1]) . stream_get_contents($b[2]);
    return [proc_close($p), $c];
};
esit(503, istek('GET', '/')['durum'], 'kurulmadan site beklemede');
icerir('Kurulum anahtarı gerekli', istek('GET', '/setup.php')['govde'], 'anahtarsız sihirbaz başlamaz');
[$k, $c] = $komut('anahtar');
esit(0, $k, 'anahtar komutu');
preg_match('/([A-Z0-9]{6}(?:-[A-Z0-9]{6}){3})/', $c, $m);
dogru(!str_contains((string) file_get_contents(getenv('MM_AYAR_DIZIN') . '/kurulum-anahtari.php'), str_replace('-', '', $m[1])), 'anahtar açık saklanmaz');

$t = new Tarayici();
$t->git('/setup.php');
$adim = '';
$ilerle = static function (string $adim, array $alan) use ($t): string {
    $y = $t->yolla("/setup.php?adim=$adim", $alan);
    if ($y['durum'] === 303) {
        $t->git($y['baslik']['location']);
        return substr((string) strrchr($y['baslik']['location'], '='), 1);
    }
    return $y['durum'] . ' ' . mb_substr(trim(strip_tags($t->son)), 0, 300);
};
$y = $t->git('/setup.php?adim=anahtar');
if ($y['durum'] === 303) {
    $t->git($y['baslik']['location']);
}
icerir('403', $ilerle('anahtar', ['anahtar' => 'YANLIS-YANLIS-YANLIS-YANLIS']), 'yanlış anahtar');
esit('sunucu', $ilerle('anahtar', ['anahtar' => strtolower($m[1])]), 'doğru anahtar');
esit(303, $t->git('/setup.php?adim=guvenlik')['durum'], 'adım atlanamaz');
$t->git('/setup.php?adim=sunucu');
esit('vt', $ilerle('sunucu', []), 'sunucu denetimi');
$vt = ['sunucu' => getenv('MM_VT_SUNUCU') ?: '127.0.0.1', 'port' => getenv('MM_VT_PORT') ?: '3306', 'ad' => getenv('MM_VT_AD'), 'kullanici' => getenv('MM_VT_KULLANICI'), 'sifre' => 'yanlis'];
icerir('Bağlanılamadı', $ilerle('vt', $vt), 'yanlış veritabanı şifresi');
esit('tablolar', $ilerle('vt', ['sifre' => getenv('MM_VT_SIFRE')] + $vt), 'veritabanı');
esit('site', $ilerle('tablolar', []), 'tablolar');
$site = ['adres' => getenv('TEST_ADRES'), 'yasal_ad' => 'Deneme Sahibi', 'yasal_adres' => "Kızılay, Ankara'da", 'yasal_eposta' => 'iletisim@ornek.test', 'gonderen' => 'bilgi@ornek.test', 'smtp_port' => '587', 'smtp_guvenlik' => 'tls'];
icerir('https:// ile başlamalı', $ilerle('site', ['adres' => 'http://ornek.test'] + $site), 'https zorunlu');
esit('yonetici', $ilerle('site', $site + ['dene' => '1']), 'site bilgileri');
esit('Deneme e-postası', sonPosta('iletisim@ornek.test')['konu'] ?? null, 'deneme e-postası');
icerir('12-72', $ilerle('yonetici', ['kullanici' => 'sahip', 'sifre' => 'kisa', 'sifre2' => 'kisa']), 'zayıf yönetici şifresi');
icerir('listede yok', $ilerle('yonetici', ['kullanici' => 'sahip', 'sifre' => 'uzun-gizli-sifre', 'sifre2' => 'uzun-gizli-sifre', 'ipler' => '203.0.113.9']), 'kendini kilitleyemez');
esit('yonetici', $ilerle('yonetici', ['kullanici' => 'Sahip', 'sifre' => 'uzun-gizli-sifre', 'sifre2' => 'uzun-gizli-sifre', 'totp' => '1']), 'iki aşamalı adım');
preg_match('/<pre>([A-Z2-7 ]+)<\/pre>/', $t->son, $m);
$gizli = str_replace(' ', '', $m[1]);
icerir('Kod tutmadı', $ilerle('yonetici', ['kod' => '000000']), 'yanlış kod');
esit('guvenlik', $ilerle('yonetici', ['kod' => Totp::kod($gizli)]), 'yönetici oluştu');
$son = $t->yolla('/setup.php?adim=guvenlik', []);
icerir('Kurulum tamamlandı', $son['govde'], 'güvenlik denetimi geçti');
icerir('/mathx', $son['govde'], 'panel adresi gösterildi');

Ayar::yukle();
$d = Ayar::dosya();
esit('640', decoct(fileperms($d) & 0777), 'ayar dosyası izni');
esit(32, strlen((string) base64_decode(Ayar::metin('gizli.anahtar'), true)), 'şifreleme anahtarı üretildi');
esit("Kızılay, Ankara'da", Ayar::metin('yasal.adres'), 'tırnaklı değer bozulmadı');
$y = istek('GET', '/setup.php');
esit([404, istek('GET', '/yok')['govde']], [$y['durum'], $y['govde']], 'sihirbaz kilitlendi');
esit(1, $komut('anahtar')[0], 'kurulu sitede yeni anahtar üretilmez');
icerir('Deneme Sahibi', istek('GET', '/gizlilik')['govde'], 'site açıldı');

// Panele girilemezse SSH ile kurtarma
Vt::calistir("INSERT INTO ayarlar (ad, deger) VALUES ('izinli_ip', '[\"203.0.113.9\"]') ON DUPLICATE KEY UPDATE deger = VALUES(deger)");
esit(404, istek('GET', '/mathx/giris')['durum'], 'IP kısıtı');
[$k, $c] = $komut('yonetici', 'sahip');
preg_match('/Yeni şifre: (\S+)/', $c, $m);
$p = new Tarayici();
$p->git('/mathx/giris');
esit(303, $p->yolla('/mathx/giris', ['kullanici' => 'sahip', 'sifre' => $m[1], 'kod' => ''])['durum'], 'kurtarılan şifreyle giriş');
esit(1, $komut('yonetici', 'yok')[0], 'olmayan yönetici');
bitir();
