<?php
declare(strict_types=1);

require __DIR__ . '/ortak.php';

use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;

// Sağlık ve bilinmeyen adres
$y = api('GET', '/saglik');
esit(true, $y['json']['ok'], 'sağlık');
dogru(is_string($y['json']['surum']), 'sağlık sürüm verir');
esit([404, 'bulunamadi'], [($y = api('GET', '/yok'))['durum'], $y['json']['hata']['kod'] ?? null], 'bilinmeyen uç');
esit(405, api('GET', '/olay')['durum'], 'yanlış yöntem');

// Kurulum
$k = kurulumAc();
esit(43, strlen($k['jeton']), 'kurulum jetonu');
$g = ['kurulum' => $k['uuid'], 'platform' => 'ios', 'surum' => '1.1.0', 'dil' => 'tr', 'isletim' => 'iOS 18', 'model_turu' => 'tablet'];
esit([409, 'kurulum_var'], [($y = api('POST', '/kurulum', $g))['durum'], $y['json']['hata']['kod']], 'jetonsuz tekrar 409');
esit(409, api('POST', '/kurulum', $g, kurulumAc()['jeton'])['durum'], 'başkasının jetonuyla 409');
esit($k['jeton'], api('POST', '/kurulum', $g, $k['jeton'])['json']['jeton'], 'kendi jetonuyla tazeleme');
esit('1.1.0', Vt::deger('SELECT surum FROM kurulumlar WHERE uuid = ?', [hex2bin(str_replace('-', '', $k['uuid']))]), 'sürüm tazelendi');
esit(400, api('POST', '/kurulum', ['isletim' => 'Samsung SM-G991B / 14.2.1'] + ['kurulum' => uuid()] + $g)['durum'], 'ayrıntılı cihaz bilgisi reddedilir');
esit(null, Vt::deger('SELECT 1 FROM kurulumlar WHERE jeton_ozet = ?', [$k['jeton']]), 'jeton açık saklanmaz');

// Olaylar
esit(401, api('POST', '/olay', ['olaylar' => [olay('acilis', ['kaynak' => 'simge'])]])['durum'], 'jetonsuz olay');
$o = [
    olay('acilis', ['kaynak' => 'simge'], 600), olay('oyun_basladi', ['ada' => '1-toplama', 'sinif' => 1, 'tur' => 'balon'], 590),
    olay('oyun_bitti', ['ada' => '1-toplama', 'sinif' => 1, 'tur' => 'balon', 'yildiz' => 3, 'dogru' => 9, 'yanlis' => 1, 'saniye' => 95], 480),
    olay('oyun_basladi', ['ada' => '1-sayma', 'sinif' => 1, 'tur' => 'meyve'], 470), olay('oyun_birakildi', ['ada' => '1-sayma', 'sinif' => 1, 'tur' => 'meyve', 'soru' => 4, 'saniye' => 30], 430),
    olay('profil_eklendi', ['sinif' => 1, 'karakter' => 'kedi'], 420), olay('bildirim_izni', ['durum' => 'verildi'], 410), olay('bildirim_acildi', ['kalip' => 'sabah_1'], 400),
    olay('sayfa', ['ad' => 'harita'], 390), olay('oturum', ['saniye' => 240], 380),
];
esit(['ok' => true, 'kabul' => 10], api('POST', '/olay', ['olaylar' => $o], $k['jeton'])['json'], 'bütün türler kabul');
esit(10, api('POST', '/olay', ['olaylar' => $o], $k['jeton'])['json']['kabul'], 'tekrar gönderim kabul edilir');
esit(10, (int) Vt::deger('SELECT COUNT(*) FROM olaylar'), 'tekrar iki kez yazılmaz');
$s = Vt::satir('SELECT SUM(acilis) a, SUM(oyun) o, SUM(oyun_uyesiz) u, SUM(oyun_saniye) s, SUM(yeni_kurulum) y FROM gunluk');
esit(['1', '2', '2', '125', '2'], array_map('strval', array_values($s)), 'günlük toplam tekrar saymaz');
foreach (['Ayse' => 400, 'Ayse 7' => 400, '' => 400, '14' => 200, '0' => 200, 'iOS 18' => 200, 'Android 14' => 200, 'web' => 200] as $isletim => $durum) {
    esit($durum, api('POST', '/kurulum', ['kurulum' => uuid(), 'isletim' => (string) $isletim] + $g)['durum'], "isletim '$isletim'");
}
// Kötü öğe yalnızca kendisi düşer
$y = api('POST', '/olay', ['olaylar' => [
    olay('acilis', ['kaynak' => 'simge']), olay('acilis', ['kaynak' => 'simge'], 31 * 86400), olay('uydurma'), olay('oyun_basladi', ['ada' => '2-toplama', 'sinif' => 1, 'tur' => 'balon']), ['no' => 'x'],
]], $k['jeton'])['json'];
esit([1, [1, 2, 3, 4]], [$y['kabul'], array_column($y['reddedilen'], 'sira')], 'geçersiz öğeler tek tek reddedilir');
$ileri = olay('acilis', ['kaynak' => 'bildirim'], -86400);
api('POST', '/olay', ['olaylar' => [$ileri]], $k['jeton']);
dogru(Vt::deger("SELECT MAX(zaman) FROM olaylar") <= Zaman::utc(2), 'ilerideki saat şimdiye çekilir');
esit(400, api('POST', '/olay', ['olaylar' => array_fill(0, 101, $ileri)], $k['jeton'])['durum'], '100 öğe sınırı');
// Takma ad gönderilse de saklanmaz
$gizli = olay('profil_eklendi', ['sinif' => 2, 'karakter' => 'kopek', 'takma_ad' => 'GizliAdXYZ', 'ad' => 'GizliAdXYZ']);
api('POST', '/olay', ['olaylar' => [$gizli]], $k['jeton']);
esit(0, (int) Vt::deger("SELECT COUNT(*) FROM olaylar WHERE CONCAT_WS('|', deger, ada) LIKE '%Gizli%'"), 'fazla alanlar yazılmaz');
esit([], Vt::hepsi("SELECT table_name FROM information_schema.columns WHERE table_schema = DATABASE() AND column_name = 'ip' AND table_name <> 'islem_gunlugu'"), 'yönetici günlüğü dışında IP sütunu yok');

// Listede olmayan kalıp kodu saklanmaz, kalıcı sayaç şişmez
api('POST', '/olay', ['olaylar' => [olay('bildirim_acildi', ['kalip' => 'elif_naz']), olay('bildirim_acildi', ['kalip' => 'a1b2c3']), olay('bildirim_acildi', ['kalip' => 'bulmaca_balik'])]], $k['jeton']);
esit([['bulmaca_balik', 1], ['diger', 3]], array_map(static fn (array $r): array => [$r['deger'], (int) $r['sayi']], Vt::hepsi("SELECT deger, sayi FROM gunluk_sayac WHERE tur = 'bildirim' ORDER BY deger")), 'bilinmeyen kalıp "diger" sayılır');

// Ayar ve ETag
$y = api('GET', '/ayar');
esit(200, $y['durum'], 'ayar');
dogru(count($y['json']['bildirimler']['kaliplar']) >= 20, 'en az 20 kalıp');
dogru(!str_contains($y['govde'], '{ad}'), 'kalıpta çocuk adı yok');
esit(['kod', 'baslik', 'metin', 'dilim'], array_keys($y['json']['bildirimler']['kaliplar'][0]), 'kalıp alanları');
esit(304, istek('GET', '/api/v1/ayar', null, ['If-None-Match' => $y['baslik']['etag']])['durum'], 'ETag 304');

// Üyelik
$e = 'ebeveyn@ornek.test';
$kayit = ['eposta' => $e, 'sifre' => 'sifre-12345', 'onay' => true, 'metin_surumu' => '2027-01-01'];
esit(400, api('POST', '/uye/kayit', ['onay' => false] + $kayit)['durum'], 'onaysız kayıt olmaz');
esit(400, api('POST', '/uye/kayit', ['sifre' => 'kisa'] + $kayit)['durum'], 'kısa şifre olmaz');
$y = api('POST', '/uye/kayit', $kayit, $k['jeton']);
esit(['eposta' => $e, 'dogrulandi' => false, 'plan' => 'ucretsiz', 'pro_bitis' => null], $y['json']['uye'], 'kayıt üye nesnesi');
$uye = $y['json']['jeton'];
esit(409, api('POST', '/uye/kayit', $kayit)['durum'], 'aynı e-posta');
$dogrula = baglanti(sonPosta($e));
icerir('/dogrula?j=', $dogrula, 'doğrulama postası');
esit([401, 401], [api('GET', '/uye')['durum'], api('GET', '/uye', null, $k['jeton'])['durum']], 'kurulum jetonu üye jetonu değildir');
icerir('sizin mi', istek('GET', $dogrula)['govde'], 'doğrulama sayfası');
esit(false, api('GET', '/uye', null, $uye)['json']['uye']['dogrulandi'], 'bağlantıyı açmak doğrulamaz');
parse_str((string) parse_url($dogrula, PHP_URL_QUERY), $q);
icerir('doğrulandı', istek('POST', '/dogrula', ['j' => $q['j']], ['Form' => 1])['govde'], 'düğme doğrular');
esit(true, api('GET', '/uye', null, $uye)['json']['uye']['dogrulandi'], 'doğrulandı');
esit(410, istek('GET', $dogrula)['durum'], 'bağlantı tek kullanımlık');

// Üye/üyesiz ayrımı olay anına göre
Vt::calistir("UPDATE kurulum_uye SET baslangic = ?", [Zaman::utc(-300)]);
$oyun = ['ada' => '1-toplama', 'sinif' => 1, 'tur' => 'balon', 'yildiz' => 2, 'dogru' => 8, 'yanlis' => 2, 'saniye' => 60];
$once = olay('oyun_bitti', $oyun, 350);
$sonra = olay('oyun_bitti', $oyun, 100);
api('POST', '/olay', ['olaylar' => [$once, $sonra]], $k['jeton'], $uye);
$d = static fn (array $o): array => Vt::satir('SELECT uye, uye_id IS NOT NULL bagli FROM olaylar WHERE no = ?', [hex2bin(str_replace('-', '', $o['no']))]);
esit(['uye' => 0, 'bagli' => 0], array_map('intval', $d($once)), 'üyelikten önceki oyun üyesiz');
esit(['uye' => 1, 'bagli' => 1], array_map('intval', $d($sonra)), 'üyelikten sonraki oyun üyeli');
// İnternetsiz çıkış: sunucudaki bağ açık, uygulama X-Uye göndermiyor
$cikti = olay('oyun_bitti', $oyun, 50);
api('POST', '/olay', ['olaylar' => [$cikti]], $k['jeton']);
esit(['uye' => 0, 'bagli' => 0], array_map('intval', $d($cikti)), 'X-Uye olmadan gelen oyun açık bağa rağmen üyesiz');
esit(200, api('POST', '/uye/cikis', ['gecen' => 60], $uye)['durum'], 'bir dakika önce yapılmış çıkış');
esit([null, 60], [Vt::deger('SELECT uye_id FROM kurulumlar WHERE id = (SELECT MAX(kurulum_id) FROM kurulum_uye)'), (int) round((int) Vt::deger('SELECT TIMESTAMPDIFF(SECOND, MAX(bitis), UTC_TIMESTAMP()) FROM kurulum_uye') / 10) * 10], 'üyelik çıkış anında biter');
$gec = [olay('oyun_bitti', $oyun, 100), olay('oyun_bitti', $oyun, 30)];
api('POST', '/olay', ['olaylar' => $gec], $k['jeton']);
esit([1, 0], array_map(static fn (array $o): int => (int) $d($o)['uye'], $gec), 'sonradan gönderilen: çıkıştan önceki üyeli, sonraki üyesiz');
esit(200, api('POST', '/uye/cikis', new stdClass(), $uye)['durum'], 'çıkış');
esit(401, api('GET', '/uye', null, $uye)['durum'], 'çıkıştan sonra jeton geçmez');
$cikinca = olay('oyun_bitti', $oyun, -1);
Vt::calistir('UPDATE kurulum_uye SET bitis = ?', [Zaman::utc(-5)]);
api('POST', '/olay', ['olaylar' => [$cikinca]], $k['jeton'], $uye);
esit(0, (int) $d($cikinca)['uye'], 'çıkıştan sonraki oyun üyesiz');
esit((int) Vt::deger('SELECT SUM(oyun_uyesiz) FROM gunluk'), (int) Vt::deger('SELECT COUNT(*) FROM olaylar WHERE liste = 2 AND uye = 0'), 'toplam ile kayıtlar tutarlı');
esit((int) Vt::deger('SELECT SUM(bitti + birakildi) FROM gunluk_oyun'), (int) Vt::deger('SELECT COUNT(*) FROM olaylar WHERE liste = 2'), 'ada toplamı ile kayıtlar tutarlı');

// Giriş
$a = api('POST', '/uye/giris', ['eposta' => $e, 'sifre' => 'yanlis-sifre']);
$b = api('POST', '/uye/giris', ['eposta' => 'yok@ornek.test', 'sifre' => 'yanlis-sifre']);
esit([401, $a['govde']], [$b['durum'], $b['govde']], 'hesabın varlığı hatadan anlaşılmaz');
$uye = api('POST', '/uye/giris', ['eposta' => ' Ebeveyn@Ornek.test ', 'sifre' => 'sifre-12345'])['json']['jeton'];
esit(43, strlen($uye), 'giriş');

// Yedek
esit(['surum' => 0, 'veri' => null], array_intersect_key(api('GET', '/yedek', null, $uye)['json'], ['surum' => 1, 'veri' => 1]), 'boş yedek');
$veri = ['profiller' => [['ad' => 'Çiçek', 'oran' => 1.0, 'bos' => new stdClass(), 'dizi' => []]]];
esit(1, api('PUT', '/yedek', ['surum' => 0, 'veri' => $veri], $uye)['json']['surum'], 'ilk yedek');
icerir('"veri":{"profiller":[{"ad":"Çiçek","oran":1.0,"bos":{},"dizi":[]}]}', api('GET', '/yedek', null, $uye)['govde'], 'yedek aynen geri gelir');
esit(2, api('PUT', '/yedek', ['surum' => 1, 'veri' => ['b' => 2]], $uye)['json']['surum'], 'ikinci yedek');
$y = api('PUT', '/yedek', ['surum' => 1, 'veri' => ['c' => 3]], $uye);
esit([409, 2, ['b' => 2]], [$y['durum'], $y['json']['surum'], $y['json']['veri']], 'çakışmada sunucudaki kopya döner');
esit(409, api('PUT', '/yedek', ['surum' => 0, 'veri' => ['c' => 3]], $uye)['durum'], 'sıfırdan üstüne yazılmaz');
esit(413, api('PUT', '/yedek', ['surum' => 2, 'veri' => ['x' => str_repeat('a', 270000)]], $uye)['durum'], '256 KB sınırı');
dogru(!str_contains((string) Vt::deger('SELECT kutu FROM yedekler'), '"b"'), 'yedek şifreli durur');

// Üyelik kodu
Vt::ekle('uyelik_kodlari', ['kod' => 'MMABCDEFGHJK', 'gun' => 30, 'hak' => 1]);
Vt::ekle('uyelik_kodlari', ['kod' => 'MMKAPALIKOD2', 'gun' => 30, 'hak' => 1, 'devre_disi' => 1]);
esit(404, api('POST', '/uye/kod', ['kod' => 'MMKA-PALI-KOD2'], $uye)['durum'], 'kapalı kod');
$y = api('POST', '/uye/kod', ['kod' => 'mmab-cdef-ghjk'], $uye)['json'];
esit([30, 'pro'], [$y['gun'], $y['uye']['plan']], 'kod Pro verir');
dogru(abs(strtotime($y['uye']['pro_bitis']) - time() - 30 * 86400) < 60, 'bitiş 30 gün sonra');
esit(409, api('POST', '/uye/kod', ['kod' => 'MMABCDEFGHJK'], $uye)['durum'], 'aynı kod ikinci kez');

// Şifre değiştirme ve sıfırlama
$ikinci = api('POST', '/uye/giris', ['eposta' => $e, 'sifre' => 'sifre-12345'])['json']['jeton'];
esit(403, api('POST', '/uye/sifre', ['eski' => 'yanlis', 'yeni' => 'yeni-sifre-1'], $uye)['durum'], 'eski şifre yanlış');
esit(200, api('POST', '/uye/sifre', ['eski' => 'sifre-12345', 'yeni' => 'yeni-sifre-1'], $uye)['durum'], 'şifre değişti');
esit([200, 401], [api('GET', '/uye', null, $uye)['durum'], api('GET', '/uye', null, $ikinci)['durum']], 'diğer oturumlar kapanır');
$a = api('POST', '/uye/sifre-unuttum', ['eposta' => $e]);
$b = api('POST', '/uye/sifre-unuttum', ['eposta' => 'hic-yok@ornek.test']);
esit([$a['durum'], $a['govde']], [$b['durum'], $b['govde']], 'şifremi unuttum hep aynı yanıt');
$bag = baglanti(sonPosta($e, 'Şifre sıfırlama'));
icerir('/sifre-sifirla?j=', $bag, 'sıfırlama postası');
icerir('Yeni şifre belirleyin', istek('GET', $bag)['govde'], 'sıfırlama sayfası');
parse_str((string) parse_url($bag, PHP_URL_QUERY), $q);
esit(400, istek('POST', '/sifre-sifirla', ['j' => $q['j'], 'sifre' => 'bir-sifre-1', 'sifre2' => 'baska-sifre'], ['Form' => 1])['durum'], 'farklı şifreler');
icerir('Şifreniz değişti', istek('POST', '/sifre-sifirla', ['j' => $q['j'], 'sifre' => 'bir-sifre-1', 'sifre2' => 'bir-sifre-1'], ['Form' => 1])['govde'], 'sıfırlandı');
esit(410, istek('POST', '/sifre-sifirla', ['j' => $q['j'], 'sifre' => 'bir-sifre-2', 'sifre2' => 'bir-sifre-2'], ['Form' => 1])['durum'], 'sıfırlama tek kullanımlık');
esit(401, api('GET', '/uye', null, $uye)['durum'], 'sıfırlama oturumları kapatır');
$uye = api('POST', '/uye/giris', ['eposta' => $e, 'sifre' => 'bir-sifre-1'], $k['jeton'])['json']['jeton'];

// Askı
Vt::calistir('UPDATE uyeler SET askida = 1');
esit([403, 'hesap_askida'], [($y = api('POST', '/uye/giris', ['eposta' => $e, 'sifre' => 'bir-sifre-1']))['durum'], $y['json']['hata']['kod']], 'askıdaki üye giremez');
Vt::calistir('UPDATE uyeler SET askida = 0');

// Hesap silme: başka üyenin kayıtları korunur
$diger = kurulumAc('android');
$digerUye = api('POST', '/uye/kayit', ['eposta' => 'diger@ornek.test'] + $kayit, $diger['jeton'])['json']['jeton'];
api('POST', '/olay', ['olaylar' => [olay('oyun_bitti', $oyun)]], $diger['jeton'], $digerUye);
$toplam = (int) Vt::deger('SELECT SUM(oyun) FROM gunluk');
esit(403, api('DELETE', '/uye', ['sifre' => 'yanlis'], $uye)['durum'], 'silmek için şifre gerekir');
esit(200, api('DELETE', '/uye', ['sifre' => 'bir-sifre-1'], $uye)['durum'], 'hesap silindi');
esit([0, 0, 1], [(int) Vt::deger('SELECT COUNT(*) FROM uyeler WHERE eposta = ?', [$e]), (int) Vt::deger('SELECT COUNT(*) FROM yedekler'), (int) Vt::deger('SELECT COUNT(*) FROM olaylar')], 'üye, yedek ve bağlı olaylar silindi, diğerininki durdu');
esit($toplam, (int) Vt::deger('SELECT SUM(oyun) FROM gunluk'), 'günlük toplamlar durur');
esit(401, api('GET', '/uye', null, $uye)['durum'], 'silinen hesabın jetonu geçmez');
esit(1, api('POST', '/olay', ['olaylar' => [olay('acilis', ['kaynak' => 'simge'])]], $k['jeton'])['json']['kabul'], 'silmeden sonra uygulama çalışmayı sürdürür');

// Kurulum silme
esit(200, api('DELETE', '/kurulum', null, $diger['jeton'])['durum'], 'kurulum silindi');
$y = api('POST', '/olay', ['olaylar' => [olay('acilis', ['kaynak' => 'simge'])]], $diger['jeton']);
esit([401, 'kurulum_gecersiz'], [$y['durum'], $y['json']['hata']['kod']], 'silinen kurulum yeniden kaydolmalı');

// Aynı olayın eşzamanlı gönderimi
$k = kurulumAc();
$o = [olay('acilis', ['kaynak' => 'simge']), olay('oyun_bitti', $oyun)];
$once = (int) Vt::deger('SELECT SUM(acilis) FROM gunluk');
$m = curl_multi_init();
for ($i = 0; $i < 6; $i++) {
    $ch = curl_init(getenv('TEST_ADRES') . '/api/v1/olay');
    curl_setopt_array($ch, [CURLOPT_POSTFIELDS => json_encode(['olaylar' => $o]), CURLOPT_RETURNTRANSFER => true, CURLOPT_PROXY => '', CURLOPT_HTTPHEADER => ['Content-Type: application/json', 'Authorization: Bearer ' . $k['jeton']]]);
    curl_multi_add_handle($m, $ch);
}
do {
    curl_multi_exec($m, $calisan);
    curl_multi_select($m);
} while ($calisan > 0);
esit($once + 1, (int) Vt::deger('SELECT SUM(acilis) FROM gunluk'), 'eşzamanlı tekrar bir kez sayılır');
bitir();
