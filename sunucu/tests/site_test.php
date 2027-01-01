<?php
declare(strict_types=1);

require __DIR__ . '/ortak.php';

use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;

const TARAYICI = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 Version/18.0 Mobile/15E148 Safari/604.1';

foreach (['/' => 'bir harita dolusu oyun', '/gizlilik' => 'KVKK', '/destek' => 'Destek', '/hesap-silme' => 'Hesabınızı silin'] as $yol => $metin) {
    $y = istek('GET', $yol, null, ['User-Agent' => TARAYICI, 'Referer' => 'https://arama.ornek.test/ara?q=gizli']);
    esit(200, $y['durum'], "$yol açılır");
    icerir($metin, $y['govde'], "$yol içeriği");
    dogru(!str_contains($y['govde'], 'mathx'), "$yol paneli ele vermez");
    dogru(!isset($y['baslik']['set-cookie']), "$yol çerez koymaz");
    dogru(preg_match('#(src|href)="(https?:)?//#', $y['govde']) === 0, "$yol dış kaynak yüklemez");
    dogru(!str_contains($y['baslik']['content-security-policy'] ?? '', 'unsafe'), "$yol CSP");
}
$g = istek('GET', '/gizlilik')['govde'];
foreach (['Deneme Sahibi', 'Deneme Mah. 1, Ankara', 'destek@ornek.test', '13 ay saklanır'] as $m) {
    icerir($m, $g, 'gizlilik sayfası ayarlardan gelir');
}

// Ziyaret: betik onaylayınca insan sayılır
esit(0, (int) Vt::deger('SELECT COALESCE(SUM(ziyaret), 0) FROM gunluk'), 'onaysız görüntüleme ziyaret değildir');
for ($i = 0; $i < 2; $i++) {
    preg_match('/data-n="([a-f0-9]{32})"/', istek('GET', '/', null, ['User-Agent' => TARAYICI])['govde'], $m);
    esit(204, istek('POST', '/z', ['n' => $m[1]], ['Form' => 1])['durum'], 'ziyaret onayı');
    istek('POST', '/z', ['n' => $m[1]], ['Form' => 1]);
}
esit(['ziyaret' => 2, 'ziyaret_tekil' => 1], array_map('intval', Vt::satir('SELECT ziyaret, ziyaret_tekil FROM gunluk')), 'iki görüntüleme, bir tekil');
esit('arama.ornek.test', Vt::deger('SELECT kaynak FROM ziyaretler WHERE kaynak IS NOT NULL LIMIT 1'), 'gelinen siteden yalnızca alan adı');
istek('GET', '/', null, ['User-Agent' => 'Mozilla/5.0 (compatible; Googlebot/2.1)']);
// Tarayıcı kimliği göndermeyen de bottur (yukarıdaki gizlilik isteği)
esit([2, 'Googlebot'], [(int) Vt::deger('SELECT ziyaret_bot FROM gunluk'), Vt::deger('SELECT bot FROM ziyaretler WHERE bot IS NOT NULL ORDER BY id DESC LIMIT 1')], 'bot ayrılır');
$n = (int) Vt::deger('SELECT COUNT(*) FROM ziyaretler');
istek('GET', '/', null, ['User-Agent' => TARAYICI, 'Sec-GPC' => '1']);
istek('GET', '/', null, ['User-Agent' => TARAYICI, 'DNT' => '1']);
istek('GET', '/yok-boyle', null, ['User-Agent' => TARAYICI]);
esit($n, (int) Vt::deger('SELECT COUNT(*) FROM ziyaretler'), 'izlenmek istemeyen ve 404 kaydedilmez');
Vt::ekle('ziyaret_tuzlari', ['gun' => Zaman::gunEkle(Zaman::gun(), -1), 'tuz' => random_bytes(32)]);
Vt::calistir('DELETE FROM ziyaret_tuzlari WHERE gun = ?', [Zaman::gun()]);
istek('GET', '/', null, ['User-Agent' => TARAYICI]);
esit(1, (int) Vt::deger('SELECT COUNT(*) FROM ziyaret_tuzlari'), 'yeni günde eski tuz silinir');

// Mağaza bağlantıları
icerir('son hazırlıklar', istek('GET', '/')['govde'], 'mağaza adresi yokken');
Vt::ekle('ayarlar', ['ad' => 'magaza_ios', 'deger' => '"https://apps.apple.com/tr/app/id1"']);
icerir('href="https://apps.apple.com/tr/app/id1"', istek('GET', '/')['govde'], 'mağaza düğmesi');

// Hesap silme: web formu
$k = kurulumAc();
$uye = api('POST', '/uye/kayit', ['eposta' => 'sil@ornek.test', 'sifre' => 'sifre-12345', 'onay' => true, 'metin_surumu' => '1'], $k['jeton'])['json']['jeton'];
api('POST', '/olay', ['olaylar' => [olay('acilis', ['kaynak' => 'simge'])]], $k['jeton'], $uye);
esit(400, istek('POST', '/hesap-silme', ['eposta' => 'sil@ornek.test'], ['Form' => 1, 'Origin' => 'https://kotu.ornek.test'])['durum'], 'başka siteden form reddedilir');
$a = istek('POST', '/hesap-silme', ['eposta' => 'sil@ornek.test'], ['Form' => 1])['govde'];
$b = istek('POST', '/hesap-silme', ['eposta' => 'yok@ornek.test'], ['Form' => 1])['govde'];
esit($a, $b, 'silme formu hesabın varlığını göstermez');
$bag = baglanti(sonPosta('sil@ornek.test', 'Hesap silme'));
icerir('sil@ornek.test', ($y = istek('GET', $bag))['govde'], 'silme onay sayfası');
esit('no-referrer', $y['baslik']['referrer-policy'] ?? '', 'jeton yönlendirenle sızmaz');
esit(1, (int) Vt::deger('SELECT COUNT(*) FROM uyeler'), 'bağlantıyı açmak silmez');
parse_str((string) parse_url($bag, PHP_URL_QUERY), $q);
icerir('silindi', istek('POST', '/hesap-silme/onay', ['j' => $q['j']], ['Form' => 1])['govde'], 'silme onaylandı');
esit([0, 0], [(int) Vt::deger('SELECT COUNT(*) FROM uyeler'), (int) Vt::deger('SELECT COUNT(*) FROM olaylar')], 'hesap ve olaylar gitti');
bitir();
