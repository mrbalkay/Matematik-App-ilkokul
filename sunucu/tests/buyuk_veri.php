<?php
declare(strict_types=1);

// Panelin hızını ölçmek için rastgele büyük veri:  MM_VT_AD=mm_buyuk … php tests/buyuk_veri.php 1000000
// DİKKAT: olay, kurulum, üye ve ziyaret tablolarını boşaltıp yeniden doldurur. Canlı veritabanında çalıştırmayın.
require __DIR__ . '/../src/baslat.php';

use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;
use Matematik\Hizmet\Mufredat;

if (preg_match('/test|buyuk|deneme/', (string) getenv('MM_VT_AD')) !== 1) {
    fwrite(STDERR, "Veritabanının adı test, buyuk ya da deneme içermeli.\n");
    exit(2);
}
$hedef = (int) ($argv[1] ?? 1000000);
mt_srand(7);
$gunSayisi = 120;
$kurulumSayisi = max(40, intdiv($hedef, 70));
$uyeSayisi = intdiv($kurulumSayisi, 7);
Vt::calistir('SET FOREIGN_KEY_CHECKS = 0');
foreach (['olaylar', 'gunluk', 'gunluk_oyun', 'gunluk_birakma', 'gunluk_sayac', 'gunluk_kurulum', 'kurulum_uye', 'kurulumlar', 'uyeler', 'yedekler', 'uyelik_kodlari', 'kod_kullanimlari', 'ziyaretler'] as $t) {
    Vt::calistir("TRUNCATE $t");
}
Vt::calistir('SET FOREIGN_KEY_CHECKS = 1');

/** Çok satırlı INSERT */
final class Yigin
{
    /** @var list<list<mixed>> */
    private array $s = [];

    /** @param list<string> $sutun */
    public function __construct(private readonly string $tablo, private readonly array $sutun)
    {
    }

    public function ekle(mixed ...$d): void
    {
        $this->s[] = $d;
        if (count($this->s) >= 1000) {
            $this->yaz();
        }
    }

    public function yaz(): void
    {
        if ($this->s === []) {
            return;
        }
        $q = Vt::pdo();
        $v = array_map(static fn (array $r): string => '(' . implode(',', array_map(static fn ($x): string => $x === null ? 'NULL' : (is_int($x) ? (string) $x : (strlen($x) === 16 || strlen($x) === 32 ? '0x' . bin2hex($x) : $q->quote($x))), $r)) . ')', $this->s);
        $q->exec("INSERT INTO $this->tablo (" . implode(',', $this->sutun) . ') VALUES ' . implode(',', $v));
        $this->s = [];
    }
}

$sec = static fn (array $a): mixed => $a[mt_rand(0, count($a) - 1)];
$simdi = time();
$kaynak = ['ada' => ['1-sayma', '1-toplama', '1-cikarma', '1-oruntu', '1-kesir', '1-para', '2-oruntu', '2-toplama', '2-cikarma', '2-carpma', '2-bolme', '2-kesir', '2-para', '3-carpma', '3-bolme', '3-kesir', '3-toplama', '4-carpma', '4-bolme', '4-kesir', '4-oruntu']];
$oyunlar = ['sayma' => ['meyve', 'balon'], 'toplama' => ['balon', 'meyve'], 'cikarma' => ['balon'], 'oruntu' => ['tren'], 'carpma' => ['roket', 'balon'], 'bolme' => ['pizza', 'roket'], 'kesir' => ['pizza'], 'para' => ['dukkan']];
$zorluk = ['sayma' => 94, 'toplama' => 88, 'cikarma' => 79, 'oruntu' => 82, 'carpma' => 68, 'bolme' => 59, 'kesir' => 64, 'para' => 76];

$u = new Yigin('uyeler', ['eposta', 'sifre', 'dogrulandi', 'metin_surumu', 'onay', 'pro_bitis', 'pro_kaynak', 'olusturma', 'son_giris']);
$uyeZaman = [];
for ($i = 1; $i <= $uyeSayisi; $i++) {
    $uyeZaman[$i] = $simdi - mt_rand(3600, $gunSayisi * 86400);
}
sort($uyeZaman);
$uyeZaman = array_combine(range(1, $uyeSayisi), $uyeZaman);
foreach ($uyeZaman as $i => $z) {
    $an = gmdate('Y-m-d H:i:s', $z);
    $pro = mt_rand(1, 9) === 1;
    $u->ekle("ebeveyn$i@ornek.test", 'x', mt_rand(1, 5) > 1 ? $an : null, '2027-01-01', $an, $pro ? gmdate('Y-m-d H:i:s', $z + 365 * 86400) : null, $pro ? $sec(['kod', 'yonetici']) : null, $an, $an);
}
$u->yaz();

$k = new Yigin('kurulumlar', ['uuid', 'jeton_ozet', 'platform', 'surum', 'dil', 'isletim', 'model_turu', 'uye_id', 'ilk', 'son']);
$b = new Yigin('kurulum_uye', ['kurulum_id', 'uye_id', 'oturum_id', 'baslangic']);
$kurulum = [];
for ($i = 1; $i <= $kurulumSayisi; $i++) {
    $p = mt_rand(1, 10) <= 6 ? 'android' : (mt_rand(1, 12) === 1 ? 'web' : 'ios');
    $ilk = $simdi - (int) (($gunSayisi * 86400) * (mt_rand(1, 1000) / 1000) ** 1.5);
    $uye = $i <= $uyeSayisi ? $i : null;
    if ($uye !== null) {
        $ilk = min($ilk, $uyeZaman[$uye]);
    }
    $son = mt_rand($ilk, $simdi);
    $s = $sec(['1.0.0', '1.0.1', '1.1.0', '1.1.0']);
    $kurulum[$i] = [$p, $s, $ilk, $uye];
    $k->ekle(random_bytes(16), random_bytes(32), $p, $s, 'tr', ['android' => 'Android ' . mt_rand(10, 15), 'ios' => 'iOS ' . mt_rand(16, 18), 'web' => 'web'][$p], $p === 'web' ? 'web' : $sec(['telefon', 'telefon', 'tablet']), $uye, gmdate('Y-m-d H:i:s', $ilk), gmdate('Y-m-d H:i:s', $son));
    if ($uye !== null) {
        $b->ekle($i, $uye, $i, gmdate('Y-m-d H:i:s', $uyeZaman[$uye]));
    }
}
$k->yaz();
$b->yaz();

$o = new Yigin('olaylar', ['kurulum_id', 'no', 'liste', 'tur', 'zaman', 'gun', 'uye', 'uye_id', 'platform', 'surum', 'ada', 'oyun', 'sinif', 'yildiz', 'dogru', 'yanlis', 'soru', 'saniye', 'deger']);
$n = 0;
Vt::pdo()->beginTransaction();
while ($n < $hedef) {
    $i = mt_rand(1, $kurulumSayisi);
    [$p, $s, $ilk, $uye] = $kurulum[$i];
    $an = $ilk + (int) (($simdi - 1800 - $ilk) * (mt_rand(0, 1000) / 1000));
    // Gece oynanmaz
    $saat = (int) gmdate('G', $an + 10800);
    if ($saat < 8) {
        $an += (8 - $saat) * 3600 + mt_rand(0, 36000);
    }
    $an = min($an, $simdi - 1500);
    $yaz = static function (int $liste, string $tur, int $an, array $v = []) use ($o, $i, $p, $s, $uye, $uyeZaman, &$n): void {
        $uyeli = $uye !== null && $an >= $uyeZaman[$uye];
        $o->ekle($i, random_bytes(16), $liste, $tur, gmdate('Y-m-d H:i:s', $an), Zaman::gun($an), $uyeli ? 1 : 0, $uyeli ? $uye : null, $p, $s, $v['ada'] ?? null, $v['oyun'] ?? null, $v['sinif'] ?? null, $v['yildiz'] ?? null, $v['dogru'] ?? null, $v['yanlis'] ?? null, $v['soru'] ?? null, $v['saniye'] ?? null, $v['deger'] ?? null);
        $n++;
    };
    $yaz(1, 'acilis', $an, ['deger' => mt_rand(1, 5) === 1 ? 'bildirim' : 'simge']);
    if (mt_rand(1, 5) === 1) {
        $yaz(0, 'bildirim_acildi', $an, ['deger' => $sec($GLOBALS['kaliplar'] ??= array_column(Vt::hepsi('SELECT kod FROM bildirim_kaliplari'), 'kod'))]);
    }
    $yaz(0, 'sayfa', $an + 4, ['deger' => $sec(['harita', 'harita', 'harita', 'cikartmalar', 'dolap', 'ebeveyn'])]);
    $bas = $an;
    for ($j = mt_rand(0, 4); $j > 0; $j--) {
        $ada = $sec($kaynak['ada']);
        $konu = substr($ada, 2);
        $v = ['ada' => $ada, 'sinif' => (int) $ada[0], 'oyun' => $sec($oyunlar[$konu])];
        $yaz(0, 'oyun_basladi', $an += 12, $v);
        if (mt_rand(1, 100) <= (100 - $zorluk[$konu]) / 1.6) {
            $sn = mt_rand(8, 80);
            $yaz(2, 'oyun_birakildi', $an += $sn, $v + ['soru' => min(10, mt_rand(1, 5) + mt_rand(0, 4)), 'saniye' => $sn]);
            continue;
        }
        $yanlis = 0;
        for ($q = 0; $q < 10; $q++) {
            $yanlis += mt_rand(1, 100) > $zorluk[$konu] ? 1 : 0;
        }
        $sn = mt_rand(60, 220);
        $yaz(2, 'oyun_bitti', $an += $sn, $v + ['yildiz' => $yanlis <= 1 ? 3 : ($yanlis <= 3 ? 2 : 1), 'dogru' => 10 - $yanlis, 'yanlis' => $yanlis, 'saniye' => $sn]);
    }
    $yaz(0, 'oturum', $an + 5, ['saniye' => $an + 5 - $bas]);
}
$o->yaz();
$o = new Yigin('olaylar', ['kurulum_id', 'no', 'liste', 'tur', 'zaman', 'gun', 'uye', 'platform', 'surum', 'deger']);
for ($i = 1; $i <= $kurulumSayisi; $i++) {
    [$p, $s, $ilk] = $kurulum[$i];
    $o->ekle($i, random_bytes(16), 0, 'bildirim_izni', gmdate('Y-m-d H:i:s', $ilk + 60), Zaman::gun($ilk + 60), 0, $p, $s, mt_rand(1, 3) > 1 ? 'verildi' : 'reddedildi');
}
$o->yaz();
Vt::pdo()->commit();

// Toplamlar: canlıda olay gelirken yazılır, burada bir kez hesaplanır
Vt::calistir("INSERT INTO gunluk (gun, acilis, acilis_uye, oyun, oyun_uyesiz, oyun_saniye, oturum_saniye, aktif)
    SELECT gun, SUM(liste = 1), SUM(liste = 1 AND uye = 1), SUM(liste = 2), SUM(liste = 2 AND uye = 0), SUM(IF(liste = 2, saniye, 0)), SUM(IF(tur = 'oturum', saniye, 0)), COUNT(DISTINCT kurulum_id) FROM olaylar GROUP BY gun");
Vt::calistir("INSERT INTO gunluk (gun, yeni_kurulum) SELECT * FROM (SELECT DATE(ilk + INTERVAL 3 HOUR) g, COUNT(*) n FROM kurulumlar GROUP BY g) x ON DUPLICATE KEY UPDATE yeni_kurulum = n");
Vt::calistir("INSERT INTO gunluk (gun, yeni_uye) SELECT * FROM (SELECT DATE(olusturma + INTERVAL 3 HOUR) g, COUNT(*) n FROM uyeler GROUP BY g) x ON DUPLICATE KEY UPDATE yeni_uye = n");
Vt::calistir("INSERT INTO gunluk_oyun (gun, ada, oyun, uye, sinif, basladi, bitti, birakildi, yildiz, dogru, yanlis, saniye)
    SELECT gun, ada, oyun, uye, MAX(sinif), SUM(tur = 'oyun_basladi'), SUM(tur = 'oyun_bitti'), SUM(tur = 'oyun_birakildi'), SUM(COALESCE(yildiz, 0)), SUM(COALESCE(dogru, 0)), SUM(COALESCE(yanlis, 0)), SUM(COALESCE(saniye, 0)) FROM olaylar WHERE ada IS NOT NULL GROUP BY gun, ada, oyun, uye");
Vt::calistir("INSERT INTO gunluk_birakma SELECT gun, ada, soru, COUNT(*) FROM olaylar WHERE tur = 'oyun_birakildi' GROUP BY gun, ada, soru");
foreach (['acilis' => 'kaynak', 'sayfa' => 'sayfa', 'bildirim_acildi' => 'bildirim', 'bildirim_izni' => 'izin'] as $tur => $ad) {
    Vt::calistir("INSERT INTO gunluk_sayac SELECT gun, '$ad', deger, COUNT(*) FROM olaylar WHERE tur = '$tur' GROUP BY gun, deger");
}
Vt::calistir("INSERT INTO gunluk_sayac SELECT gun, 'platform', platform, COUNT(*) FROM olaylar WHERE liste = 1 GROUP BY gun, platform");
Vt::calistir('INSERT INTO gunluk_kurulum SELECT DISTINCT gun, kurulum_id FROM olaylar');
Vt::calistir('UPDATE kurulumlar k JOIN (SELECT kurulum_id, SUM(liste = 1) a, SUM(liste = 2) o, SUM(IF(liste = 2, saniye, 0)) s, MAX(zaman) z FROM olaylar GROUP BY kurulum_id) x ON x.kurulum_id = k.id SET k.acilis = x.a, k.oyun = x.o, k.saniye = x.s, k.son = GREATEST(k.ilk, x.z)');

$z = new Yigin('ziyaretler', ['no', 'gun', 'zaman', 'ziyaretci', 'yol', 'kaynak', 'cihaz', 'tarayici', 'isletim', 'bot', 'insan']);
for ($i = intdiv($hedef, 20); $i > 0; $i--) {
    $an = $simdi - mt_rand(60, $gunSayisi * 86400);
    $bot = mt_rand(1, 4) === 1 ? $sec(['Googlebot', 'bingbot', 'AhrefsBot']) : null;
    [$c, $t, $s] = $sec([['telefon', 'Chrome', 'Android'], ['telefon', 'Safari', 'iOS'], ['telefon', 'Chrome', 'Android'], ['bilgisayar', 'Chrome', 'Windows'], ['tablet', 'Safari', 'iOS']]);
    $z->ekle(random_bytes(16), Zaman::gun($an), gmdate('Y-m-d H:i:s', $an), substr(hash('sha256', (string) mt_rand(1, intdiv($hedef, 40)), true), 0, 16), $sec(['/', '/', '/', '/', '/gizlilik', '/destek', '/hesap-silme']), $sec([null, null, 'www.google.com', 'www.google.com', 'www.instagram.com', 'apps.apple.com']), $c, $t, $s, $bot, $bot === null && mt_rand(1, 10) > 1 ? 1 : 0);
}
$z->yaz();
Vt::calistir('INSERT INTO gunluk (gun, ziyaret, ziyaret_tekil, ziyaret_bot) SELECT * FROM (SELECT gun, SUM(insan) a, COUNT(DISTINCT IF(insan = 1, ziyaretci, NULL)) b, SUM(bot IS NOT NULL) c FROM ziyaretler GROUP BY gun) x ON DUPLICATE KEY UPDATE ziyaret = a, ziyaret_tekil = b, ziyaret_bot = c');
Vt::pdo()->exec('ANALYZE TABLE olaylar, kurulumlar, uyeler, ziyaretler, gunluk_kurulum');
echo number_format($n, 0, ',', '.') . ' olay, ' . $kurulumSayisi . ' kurulum, ' . $uyeSayisi . " üye hazır.\n";
