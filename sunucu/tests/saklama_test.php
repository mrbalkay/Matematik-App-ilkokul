<?php
declare(strict_types=1);

require __DIR__ . '/ortak.php';

use Matematik\Cekirdek\Kasa;
use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;

$cron = static function (string ...$a): string {
    $p = proc_open([PHP_BINARY, MM_KOK_TEST . '/cron/gorev.php', ...$a], [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $b);
    $c = stream_get_contents($b[1]) . stream_get_contents($b[2]);
    dogru(proc_close($p) === 0, 'cron çıkış kodu', $c);
    return $c;
};
$eskiGun = Zaman::gunEkle(Zaman::gun(), -430);
$yeniGun = Zaman::gunEkle(Zaman::gun(), -380);
foreach (['eski' => $eskiGun, 'yeni' => $yeniGun] as $ad => $g) {
    $an = Zaman::gunBasi($g);
    $id = Vt::ekle('kurulumlar', ['uuid' => random_bytes(16), 'jeton_ozet' => random_bytes(32), 'platform' => 'ios', 'surum' => '1.0.0', 'dil' => 'tr', 'isletim' => 'iOS 18', 'model_turu' => 'telefon', 'ilk' => $an, 'son' => $an]);
    for ($i = 0; $i < ($ad === 'eski' ? 7 : 3); $i++) {
        Vt::ekle('olaylar', ['kurulum_id' => $id, 'no' => random_bytes(16), 'liste' => 1, 'tur' => 'acilis', 'zaman' => $an, 'gun' => $g, 'uye' => 0, 'platform' => 'ios', 'surum' => '1.0.0', 'deger' => 'simge']);
    }
    Vt::ekle('gunluk_kurulum', ['gun' => $g, 'kurulum_id' => $id]);
    Vt::ekle('gunluk', ['gun' => $g, 'acilis' => 7, 'aktif' => 1]);
    Vt::ekle('ziyaretler', ['no' => random_bytes(16), 'gun' => $g, 'zaman' => $an, 'ziyaretci' => random_bytes(16), 'yol' => '/', 'cihaz' => 'telefon', 'tarayici' => 'Safari', 'isletim' => 'iOS']);
}
foreach (['giris.basarisiz' => [-31, -29], 'giris' => [-31]] as $islem => $gunler) {
    foreach ($gunler as $g) {
        Vt::ekle('islem_gunlugu', ['islem' => $islem, 'ip' => '192.0.2.1', 'zaman' => Zaman::utc($g * 86400)]);
    }
}
Vt::ekle('ziyaret_tuzlari', ['gun' => $yeniGun, 'tuz' => random_bytes(32)]);
$uye = Vt::ekle('uyeler', ['eposta' => 'eski@ornek.test', 'sifre' => 'x', 'metin_surumu' => '1', 'onay' => Zaman::utc()]);
Vt::ekle('uye_oturumlari', ['uye_id' => $uye, 'jeton_ozet' => random_bytes(32), 'olusturma' => Zaman::utc(-900), 'son_kullanim' => Zaman::utc(-900), 'bitis' => Zaman::utc(-10)]);
Vt::ekle('eposta_jetonlari', ['uye_id' => $uye, 'tur' => 'sifre', 'jeton_ozet' => Kasa::ozet('a'), 'bitis' => Zaman::utc(-10)]);

$say = static fn (string $t): int => (int) Vt::deger("SELECT COUNT(*) FROM $t");
icerir('olaylar 7', $cron('--gunluk'), 'elle çalıştırınca özet yazar');
esit([3, 1, 1, 1], [$say('olaylar'), $say('kurulumlar'), $say('gunluk_kurulum'), $say('ziyaretler')], '13 aydan eski ayrıntılar silindi, yenisi durdu');
esit(2, $say('gunluk'), 'günlük toplamlar durur');
esit([0, 0, 0], [$say('ziyaret_tuzlari'), $say('uye_oturumlari'), $say('eposta_jetonlari')], 'süresi dolan anahtar ve jetonlar silindi');
esit(1, $say('uyeler'), 'üye silinmez');
esit([1, 1], [$say("islem_gunlugu WHERE islem = 'giris.basarisiz'"), $say("islem_gunlugu WHERE islem = 'giris'")], 'başarısız giriş denemeleri 30 günde silinir, yönetici işlemleri durur');

// Eski sürümün günlüğe yazdığı adresler göç adımıyla temizlenir
Vt::ekle('yoneticiler', ['kullanici' => 'deneme', 'sifre' => 'x']);
Vt::calistir('DELETE FROM islem_gunlugu');
foreach ([['csv', 'uyeler', 'q=anne%40ornek.test&durum=pro'], ['csv', 'uyeler', 'q=&durum=pro'], ['csv', 'oyunlar', 'g=7&oyun='], ['giris.basarisiz', 'anne@ornek.test', null], ['giris.basarisiz', 'deneme', null], ['giris', 'deneme', null]] as [$islem, $hedef, $ayrinti]) {
    Vt::ekle('islem_gunlugu', ['islem' => $islem, 'hedef' => $hedef, 'ayrinti' => $ayrinti]);
}
Vt::calistir("DELETE FROM gocler WHERE ad = '003_gunluk_adresleri'");
esit(['003_gunluk_adresleri'], \Matematik\Hizmet\Gocmen::uygula(), 'göç adımı');
esit(
    [['uyeler', 'arama=var&durum=pro'], ['uyeler', 'q=&durum=pro'], ['oyunlar', 'g=7&oyun='], [null, null], ['deneme', null], ['deneme', null]],
    array_map('array_values', Vt::hepsi('SELECT hedef, ayrinti FROM islem_gunlugu ORDER BY id')),
    'günlükteki adresler temizlendi'
);
esit(Zaman::gun(), json_decode((string) Vt::deger("SELECT deger FROM ayarlar WHERE ad = 'son_gunluk_gorev'")), 'çalıştığı gün kaydedildi');

// Süre kısaltılınca
Vt::ekle('ayarlar', ['ad' => 'saklama_ay', 'deger' => '6']);
$cron('--gunluk');
esit(0, $say('olaylar'), 'kısaltılan süre uygulanır');
icerir('6 ay saklanır', istek('GET', '/gizlilik')['govde'], 'gizlilik metni süreyle aynı');

// Gönderilemeyen e-posta cron ile yeniden denenir; olağan çalışma sessizdir
Vt::ekle('posta_kuyrugu', ['kutu' => Kasa::kilitle((string) json_encode(['x@ornek.test', 'Konu', 'Metin']), 'posta'), 'sonraki' => Zaman::utc(-5)]);
esit('', $cron(), 'olağan cron çıktısı boş');
esit('Konu', sonPosta('x@ornek.test')['konu'] ?? null, 'kuyruktaki posta gitti');
esit(0, $say('posta_kuyrugu'), 'kuyruk boşaldı');
bitir();
