<?php
declare(strict_types=1);

// Beş dakikada bir çalışır:  */5 * * * * php …/cron/gorev.php
// Her seferinde bekleyen e-postaları yeniden dener; günde bir kez saklama süresi dolan kayıtları siler.
//   php cron/gorev.php --gunluk   günlük işi beklemeden çalıştırır
if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}
require dirname(__DIR__) . '/src/baslat.php';

use Matematik\Cekirdek\Ayar;
use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;
use Matematik\Hizmet\Ayarlar;
use Matematik\Hizmet\Kurulum;
use Matematik\Hizmet\Posta;
use Matematik\Hizmet\Silme;

if (Ayar::metin('vt.ad') === '') {
    exit(0); // kurulum henüz yapılmamış
}
if ((int) Vt::deger("SELECT GET_LOCK('matematik-gorev', 0)") !== 1) {
    exit(0); // önceki çalıştırma sürüyor
}
Posta::isle();

// Günlük iş Türkiye saatiyle 03.00'ten sonraki ilk çalıştırmada yapılır
$bugun = Zaman::gun();
$zorla = in_array('--gunluk', $argv, true);
if ($zorla || (Ayarlar::al('son_gunluk_gorev') !== $bugun && Zaman::goster(Zaman::utc(), 'H') >= '03')) {
    $silinen = Silme::suresiDolanlar();
    Kurulum::kopukBaglariBitir();
    Ayarlar::koy('son_gunluk_gorev', $bugun);
    if (!$zorla) {
        exit(0); // cron çıktısı e-posta olarak gider; olağan işte sessiz kal
    }
    echo 'Temizlik: ' . ($silinen === [] ? 'silinecek kayıt yok' : implode(', ', array_map(static fn ($t, $n) => "$t $n", array_keys($silinen), $silinen))) . ".\n";
}
