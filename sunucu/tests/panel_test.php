<?php
declare(strict_types=1);

require __DIR__ . '/ortak.php';

use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;
use Matematik\Hizmet\Uyelik;
use Matematik\Panel\Totp;

$t = Tarayici::yonetici();
$sayfalar = ['', '/acilislar', '/oyunlar', '/kurulumlar', '/uyeler', '/kodlar', '/ziyaretler', '/bildirimler', '/ayarlar', '/yoneticiler', '/gunluk'];
foreach ($sayfalar as $s) {
    $y = $t->git("/mathx$s");
    esit(200, $y['durum'], "boş veritabanında /mathx$s");
    dogru(preg_match('/ (style|onclick|onchange)="/', $y['govde']) === 0, "/mathx$s satır içi stil ya da betik yok");
}
icerir('Henüz üye yok', $t->git('/mathx/uyeler')['govde'], 'boş durum metni');
icerir('Zamanlanmış görev', $t->git('/mathx/ayarlar')['govde'], 'cron uyarısı');
esit(404, $t->git('/mathx/yok')['durum'], 'bilinmeyen panel sayfası');
esit(404, $t->git('/mathx/uyeler/999')['durum'], 'olmayan üye');

// Gerçek akıştan veri
$k = kurulumAc('ios', '1.2.3');
$oyun = static fn (array $e = []): array => $e + ['ada' => '2-carpma', 'sinif' => 2, 'tur' => 'roket', 'yildiz' => 2, 'dogru' => 7, 'yanlis' => 3, 'saniye' => 130];
api('POST', '/olay', ['olaylar' => [olay('acilis', ['kaynak' => 'bildirim'], 300), olay('oyun_basladi', ['ada' => '2-carpma', 'sinif' => 2, 'tur' => 'roket'], 290), olay('oyun_bitti', $oyun(), 150),
    olay('oyun_birakildi', ['ada' => '2-carpma', 'sinif' => 2, 'tur' => 'roket', 'soru' => 6, 'saniye' => 20], 100), olay('bildirim_acildi', ['kalip' => 'sabah_deneme'], 301), olay('bildirim_acildi', ['kalip' => 'bulmaca_balik'], 302)]], $k['jeton']);
$e = 'anne+test@ornek.test';
$uye = api('POST', '/uye/kayit', ['eposta' => $e, 'sifre' => 'sifre-12345', 'onay' => true, 'metin_surumu' => '2027-01-01'], $k['jeton'])['json']['jeton'];
api('POST', '/olay', ['olaylar' => [olay('oyun_bitti', $oyun(['yildiz' => 3]), -5)]], $k['jeton'], $uye);
api('PUT', '/yedek', ['surum' => 0, 'veri' => ['ad' => 'GizliTakmaAd']], $uye);
$id = (int) Vt::deger('SELECT id FROM uyeler');
$kid = (int) Vt::deger('SELECT id FROM kurulumlar');
$kod = strtoupper(substr($k['uuid'], 0, 6));

foreach ([1, 7, 30, 90] as $g) {
    $y = $t->git("/mathx?g=$g")['govde'];
    foreach (['acilis' => '1', 'oyun' => '3', 'oyun_uyesiz' => '2', 'yeni_uye' => '1', 'yeni_kurulum' => '1', 'aktif' => '1', 'oyun_saniye' => '4 dk 40 sn'] as $a => $b) {
        icerir("data-k=\"$a\">$b<", $y, "özet $g gün: $a");
    }
}
// Kutuya tıklayınca açılan listede kutudaki sayı kadar kayıt var
foreach ([7, 30] as $g) {
    $y = $t->git("/mathx?g=$g")['govde'];
    foreach (['acilis', 'oyun', 'oyun_uyesiz', 'yeni_kurulum', 'yeni_uye'] as $a) {
        dogru(preg_match('/<a href="([^"]+)"><span class="ad">[^<]+<\/span><strong data-k="' . $a . '">(\d+)</', $y, $m) === 1, "$a kutusu bağlantılı");
        icerir($m[2] . ' kayıt', $t->git(html_entity_decode($m[1]))['govde'], "$g gün: $a kutusu ile listesi aynı");
    }
}
// Eski kurulum ve üye, yeni sayılan listelerde görünmez
Vt::calistir('UPDATE kurulumlar SET ilk = ?', [Zaman::utc(-20 * 86400)]);
Vt::calistir('UPDATE uyeler SET olusturma = ?', [Zaman::utc(-20 * 86400)]);
foreach (['yeni_kurulum', 'yeni_uye'] as $a) {
    preg_match('/<a href="([^"]+)"><span class="ad">[^<]+<\/span><strong data-k="' . $a . '">/', $t->git('/mathx?g=7')['govde'], $m);
    dogru(!str_contains($t->git(html_entity_decode($m[1]))['govde'], 'kayıt</p>'), "$a listesi ilk tarihe göre süzülür");
}
icerir('1 kayıt', $t->git('/mathx/uyeler')['govde'], 'dönem seçilmeyince bütün üyeler');
icerir('1 kayıt', $t->git('/mathx/uyeler?q=&durum=&bas=&son=')['govde'], 'boş tarihler süzmez');
Vt::calistir('UPDATE kurulumlar SET ilk = UTC_TIMESTAMP()');
Vt::calistir('UPDATE uyeler SET olusturma = UTC_TIMESTAMP()');
$y = $t->git('/mathx/acilislar')['govde'];
foreach ([$kod, '1.2.3', 'Bildirim', 'Üyesiz', 'iOS'] as $m) {
    icerir($m, $y, "açılışlar: $m");
}
icerir('açılış kaydı yok', $t->git('/mathx/acilislar?platform=android')['govde'], 'açılış süzgeci');
$y = $t->git('/mathx/oyunlar')['govde'];
foreach (['Çarpım roketi', '2. sınıf', '6. soruda bırakıldı', 'aria-label="3 yıldız"', '%70', 'En zorlanılan konular'] as $m) {
    icerir($m, $y, "oyunlar: $m");
}
icerir('1 kayıt', $t->git('/mathx/oyunlar?uye=1')['govde'], 'üye süzgeci');
icerir('2 kayıt', $t->git('/mathx/oyunlar?uye=0')['govde'], 'üyesiz süzgeci');
icerir('kaydı yok', $t->git('/mathx/oyunlar?bas=2020-01-01&son=2020-01-31')['govde'], 'tarih süzgeci');
esit(200, $t->git("/mathx/oyunlar?oyun=%27%20OR%201=1&sinif[]=1&bas=abc&s=-5&g=x")['durum'], 'bozuk süzgeçler yok sayılır');
icerir($kod, $t->git("/mathx/kurulumlar?kod=$kod")['govde'], 'kısa kodla arama');
$y = $t->git("/mathx/kurulumlar/$kid")['govde'];
foreach (['Uygulama açıldı', 'Oyun bitti', 'Üye girişleri', $k['uuid'], 'anne+test@ornek.test'] as $m) {
    icerir($m, $y, "kurulum ayrıntısı: $m");
}
icerir('anne+test@ornek.test', $t->git('/mathx/uyeler?q=NNE%2Bt')['govde'], 'üye arama');
icerir('uyan üye yok', $t->git('/mathx/uyeler?q=%25')['govde'], 'LIKE joker karakteri kaçırılır');
$y = $t->git("/mathx/uyeler/$id")['govde'];
icerir('içeriği şifreli', $y, 'yedek bilgisi');
dogru(!str_contains($y, 'GizliTakmaAd'), 'takma ad panelde görünmez');
dogru(Vt::deger('SELECT COUNT(*) FROM yedekler WHERE kutu LIKE ?', ['%GizliTakmaAd%']) == 0, 'takma ad veritabanında açık durmaz');

// Pro, askı, oturum
$git = static fn (string $yol, array $a = []): array => [$t->git("/mathx/uyeler/$id"), $t->yolla("/mathx$yol", $a)][1];
esit(303, $git("/uyeler/$id/pro", ['gun' => '30'])['durum'], 'Pro ver');
esit('pro', api('GET', '/uye', null, $uye)['json']['uye']['plan'], 'uygulama Pro görür');
$git("/uyeler/$id/pro", ['gun' => '10']);
esit(40, (int) Vt::deger('SELECT ROUND(TIMESTAMPDIFF(MINUTE, UTC_TIMESTAMP(), pro_bitis) / 1440) FROM uyeler'), 'uzatma bitişe eklenir');
esit(400, $git("/uyeler/$id/pro", ['gun' => '0'])['durum'], 'geçersiz gün');
$git("/uyeler/$id/pro-bitir");
esit('ucretsiz', api('GET', '/uye', null, $uye)['json']['uye']['plan'], 'Pro sonlandı');
$git("/uyeler/$id/askiya-al");
esit([401, 403], [api('GET', '/uye', null, $uye)['durum'], api('POST', '/uye/giris', ['eposta' => $e, 'sifre' => 'sifre-12345'])['durum']], 'askı oturumu kapatır, girişi engeller');
$git("/uyeler/$id/askidan-al");
$y = api('POST', '/uye/giris', ['eposta' => $e, 'sifre' => 'sifre-12345'], $k['jeton']);
esit(200, $y['durum'], 'askıdan alınan üye girer');
$uye = $y['json']['jeton'] ?? '';

// Kodlar
$t->git('/mathx/kodlar');
$t->yolla('/mathx/kodlar/ekle', ['gun' => '90', 'hak' => '2', 'adet' => '3', 'son_tarih' => Zaman::gun(), 'aciklama' => '<b>okul</b>']);
esit(3, (int) Vt::deger('SELECT COUNT(DISTINCT kod) FROM uyelik_kodlari'), 'üç kod');
icerir('&lt;b&gt;okul', $t->git('/mathx/kodlar')['govde'], 'HTML kaçırılır');
$c = Vt::satir('SELECT id, kod FROM uyelik_kodlari ORDER BY id LIMIT 1');
icerir(Uyelik::kodGoster($c['kod']) . "\n", $t->git("/mathx/kodlar?m=eklendi&ilk={$c['id']}")['govde'], 'yeni kodlar toplu kopyalanır');
icerir('Bu kodu henüz kimse kullanmadı', $t->git("/mathx/kodlar/{$c['id']}")['govde'], 'kullanılmamış kodun ayrıntısı');
esit(90, api('POST', '/uye/kod', ['kod' => $c['kod']], $uye)['json']['gun'], 'bugün sona eren kod gün boyu geçerli');
$g = $t->git("/mathx/kodlar/{$c['id']}")['govde'];
icerir($e, $g, 'kodu kullanan üye görünür');
icerir('90 günlük Pro hediyeniz var', $g, 'gönderilecek mesaj hazır');
icerir('en geç ' . date('d.m.Y', strtotime(Zaman::gun())) . ' günü', $g, 'mesajda son geçerli gün yazar');
esit(404, $t->git('/mathx/kodlar/99999')['durum'], 'olmayan kod');
$t->yolla("/mathx/kodlar/{$c['id']}/kapat", []);
esit(1, (int) Vt::deger('SELECT devre_disi FROM uyelik_kodlari WHERE id = ?', [$c['id']]), 'kod kapandı');

// Bildirimler
icerir('<b>1</b> dokunma', $t->git('/mathx/bildirimler')['govde'], 'uygulamanın hazır metnine dokunma da görünür');
$n = count(api('GET', '/ayar')['json']['bildirimler']['kaliplar']);
$t->yolla('/mathx/bildirimler/yeni/ekle', ['kod' => 'deneme_1', 'baslik' => 'Deneme', 'metin' => 'Bir deneme metni', 'dilim' => 'aksam', 'sira' => '5', 'etkin' => '1']);
esit($n + 1, count(api('GET', '/ayar')['json']['bildirimler']['kaliplar']), 'yeni metin uygulamaya gider');
esit(400, $t->yolla('/mathx/bildirimler/deneme_1/kaydet', ['baslik' => 'X', 'metin' => 'Merhaba {ad}', 'dilim' => 'aksam', 'sira' => '5'])['durum'], 'çocuk adı yer tutucusu reddedilir');
foreach (['{a} ile {b} kaç eder?' => 'yeni kodla bulmaca', 'Bak: https://ornek.test' => 'bağlantı', 'Yarım {ada' => 'kapanmamış parantez'] as $metin => $ad) {
    $t->git('/mathx/bildirimler');
    esit(400, $t->yolla('/mathx/bildirimler/deneme_1/kaydet', ['baslik' => 'X', 'metin' => $metin, 'dilim' => 'aksam', 'sira' => '5'])['durum'], "$ad reddedilir");
}
$t->git('/mathx/bildirimler');
esit(303, $t->yolla('/mathx/bildirimler/bulmaca_balik/kaydet', ['baslik' => 'Balık', 'metin' => '{a} balık, {b} balık daha?', 'dilim' => 'aksam', 'sira' => '1', 'etkin' => '1'])['durum'], 'hazır bulmaca düzenlenir');
dogru(!str_contains($t->git('/mathx/bildirimler')['govde'], 'En az 30 metin'), 'yeterli metin varken uyarı yok');
Vt::calistir("UPDATE bildirim_kaliplari SET etkin = 0 WHERE kod LIKE 'bulmaca%'");
icerir('En az 30 metin', $t->git('/mathx/bildirimler')['govde'], 'bulmacalar kapanınca uyarır');
$t->git('/mathx/bildirimler');
$t->yolla('/mathx/bildirimler/deneme_1/kaydet', ['baslik' => 'X', 'metin' => 'Yeni', 'dilim' => 'sabah', 'sira' => '5']);
esit(['X', 0], array_values(Vt::satir("SELECT baslik, CAST(etkin AS SIGNED) FROM bildirim_kaliplari WHERE kod = 'deneme_1'")), 'düzenlendi ve kapatıldı');
$t->yolla('/mathx/bildirimler/deneme_1/sil', []);
$t->yolla('/mathx/bildirimler/durdur', []);
esit(['etkin' => false, 'kaliplar' => []], api('GET', '/ayar')['json']['bildirimler'], 'hepsi durdu');

// Ayarlar
$t->git('/mathx/ayarlar');
$t->yolla('/mathx/ayarlar/duyuru', ['baslik' => 'Yeni ada', 'metin' => 'Güncelleyin', 'etkin' => '1']);
$t->yolla('/mathx/ayarlar/uygulama', ['en_dusuk_surum' => '1.1.0', 'magaza_ios' => '', 'magaza_android' => '']);
$y = api('GET', '/ayar')['json'];
esit([['baslik' => 'Yeni ada', 'metin' => 'Güncelleyin'], '1.1.0'], [$y['duyuru'], $y['en_dusuk_surum']], 'duyuru ve en düşük sürüm');
esit(400, $t->yolla('/mathx/ayarlar/uygulama', ['en_dusuk_surum' => '1.1', 'magaza_ios' => 'javascript:alert(1)'])['durum'], 'geçersiz uygulama ayarı');
$t->git('/mathx/ayarlar');
esit(400, $t->yolla('/mathx/ayarlar/ip', ['ipler' => '203.0.113.7'])['durum'], 'kendini dışarıda bırakamaz');
$t->git('/mathx/ayarlar');
esit(303, $t->yolla('/mathx/ayarlar/ip', ['ipler' => '127.0.0.1'])['durum'], 'kendi IP adresiyle kaydedilir');
esit(400, $t->git('/mathx/ayarlar')['durum'] === 200 ? $t->yolla('/mathx/ayarlar/saklama', ['ay' => '24'])['durum'] : 0, '13 aydan uzun saklanamaz');

// Yöneticiler
$t->git('/mathx/yoneticiler');
esit(400, $t->yolla('/mathx/yoneticiler/ekle', ['kullanici' => 'ikinci', 'sifre' => 'baska-gizli-sifre', 'onay' => 'yanlis'])['durum'], 'yönetici eklemek şifre ister');
$t->yolla('/mathx/yoneticiler/ekle', ['kullanici' => 'ikinci', 'sifre' => 'baska-gizli-sifre', 'onay' => 'cok-gizli-sifre']);
$iki = Tarayici::yonetici('ikinci', 'baska-gizli-sifre');
preg_match('/name="gizli" value="([A-Z2-7]{32})"/', $iki->git('/mathx/yoneticiler')['govde'], $m);
$iki->yolla('/mathx/yoneticiler/totp-ac', ['gizli' => $m[1], 'kod' => Totp::kod($m[1])]);
esit($m[1], Vt::deger("SELECT totp_gizli FROM yoneticiler WHERE kullanici = 'ikinci'"), 'iki aşamalı doğrulama açıldı');
$benId = (int) Vt::deger("SELECT id FROM yoneticiler WHERE kullanici = 'deneme'");
$iki->git('/mathx/yoneticiler');
$ikiId = (int) Vt::deger("SELECT id FROM yoneticiler WHERE kullanici = 'ikinci'");
esit(404, $iki->yolla("/mathx/yoneticiler/$ikiId/sil", [])['durum'], 'kendini silemez');
$t->git('/mathx/yoneticiler');
$t->yolla("/mathx/yoneticiler/$ikiId/kapat", []);
esit(303, $iki->git('/mathx')['durum'], 'kapatılan yöneticinin oturumu düşer');

// CSV
$y = $t->git('/mathx/oyunlar?bicim=csv');
dogru(str_starts_with($y['govde'], "\xEF\xBB\xBFZaman;Kurulum;"), 'CSV başlığı');
esit(4, substr_count($y['govde'], "\n"), 'CSV satırları');
foreach (['acilislar', 'kurulumlar', 'uyeler', 'ziyaretler', 'gunluk'] as $s) {
    icerir('text/csv', $t->git("/mathx/$s?bicim=csv")['baslik']['content-type'], "$s CSV");
}

icerir('text/csv', $t->git('/mathx/uyeler?q=' . urlencode($e) . '&durum=pro&bicim=csv')['baslik']['content-type'], 'aranan üyelerin CSV dosyası');
esit('durum=pro&arama=var', Vt::deger("SELECT ayrinti FROM islem_gunlugu WHERE islem = 'csv' ORDER BY id DESC LIMIT 1"), 'aranan adres günlüğe yazılmaz');

// Silme
Vt::calistir("UPDATE uyeler SET eposta = '=1+1@ornek.test'");
icerir("'=1+1@ornek.test", $t->git('/mathx/uyeler?bicim=csv')['govde'], 'CSV formülü etkisiz');
Vt::calistir('UPDATE uyeler SET eposta = ?', [$e]);
esit(400, $git("/uyeler/$id/sil", ['eposta' => 'baska@ornek.test'])['durum'], 'silme onayı e-posta ister');
esit(303, $git("/uyeler/$id/sil", ['eposta' => $e])['durum'], 'üye silindi');
esit([0, 0, 0], [(int) Vt::deger('SELECT COUNT(*) FROM uyeler'), (int) Vt::deger('SELECT COUNT(*) FROM olaylar'), (int) Vt::deger("SELECT COUNT(*) FROM islem_gunlugu WHERE CONCAT_WS(' ', hedef, ayrinti) LIKE ?", ['%anne%'])], 'üye, olayları ve günlükteki adresi gitti');
$t->git("/mathx/kurulumlar/$kid");
$t->yolla("/mathx/kurulumlar/$kid/sil", []);
esit(0, (int) Vt::deger('SELECT COUNT(*) FROM kurulumlar'), 'kurulum silindi');
icerir('data-k="oyun">3<', $t->git('/mathx?g=7')['govde'], 'silmeden sonra toplamlar durur');
foreach (['Üye sildi', 'Pro verdi', 'CSV indirdi', 'Yönetici ekledi'] as $m) {
    icerir($m, $t->git('/mathx/gunluk')['govde'], "işlem günlüğü: $m");
}
bitir();
