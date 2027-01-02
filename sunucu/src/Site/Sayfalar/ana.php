<?php
declare(strict_types=1);

use Matematik\Cekirdek\Ayar;
use Matematik\Hizmet\Ayarlar;
use Matematik\Site\Duzen;

$magazalar = '';
foreach (['magaza_ios' => 'App Store', 'magaza_android' => 'Google Play'] as $ad => $etiket) {
    $adres = (string) Ayarlar::al($ad);
    if ($adres !== '') {
        $magazalar .= '<a class="dugme" href="' . Duzen::e($adres) . '" rel="noopener">' . $etiket . '’den indir</a>';
    }
}
$magazalar = $magazalar !== '' ? '<p class="magazalar">' . $magazalar . '</p>' : '<p class="yakinda">App Store ve Google Play için son hazırlıklar yapılıyor.</p>';

$oyunlar = [
    ['meyve', 'Meyve sayma', 'Ağaçtaki elmalara dokunarak sayar. Her dokunuşta sayı sesli okunur; doğru sayıyı bulunca elmalar sepete düşer.', 'Sayma'],
    ['balon', 'Balon patlatma', 'İşlemin cevabını taşıyan balonu bulup patlatır. Yanlış balon tur atıp söner, yerine bir ipucu kalır.', 'Toplama, çıkarma'],
    ['tren', 'Sayı treni', 'Boş vagona gelecek sayıyı bulur. İkişer, beşer, onar giden örüntüleri görerek öğrenir.', 'Örüntüler, ritmik sayma'],
    ['roket', 'Çarpım roketi', 'Yıldız sıralarını çarpıp depoyu doldurur. Çarpma ezberden önce sıra ve grup olarak görünür.', 'Çarpma, bölme'],
    ['pizza', 'Pizza kesirleri', 'Dilimleri sayar, tabaklara paylaştırır. Yarım ve çeyrek elle tutulur hâle gelir.', 'Kesirler'],
    ['dukkan', 'Simit dükkânı', 'Madeni ve kâğıt paralarla ödeme yapar. Alışverişin hesabını gerçek lira değerleriyle tutar.', 'Paralarımız'],
    ['tahterevalli', 'Tahterevalli', 'İki sayıdan büyüğünü seçince o taraf ağır basar. Sayıları merdivene küçükten büyüğe dizer.', 'Karşılaştırma, sıralama'],
    ['sekil', 'Şekil bahçesi', 'Yüzü gözü olan üçgenleri, kareleri, küpleri bulur. Kenarlarına dokunarak sayar.', 'Şekiller, cisimler, açılar'],
    ['saat', 'Saat kulesi', 'Kolları çevirip saati kurar, buçuğu ve çeyreği okur. Doğru kurunca guguk kuşu çıkar.', 'Saatler'],
];
$duraklar = '';
foreach ($oyunlar as $i => [$dosya, $ad, $metin, $konu]) {
    $duraklar .= '<li class="durak"><img src="/assets/ekran/' . $dosya . '.webp" width="480" height="1039" alt="' . Duzen::e($ad) . ' oyunundan bir ekran" loading="' . ($i === 0 ? 'eager' : 'lazy') . '">'
        . '<div><h3>' . $ad . '</h3><p>' . $metin . '</p><p class="konu">' . $konu . '</p></div></li>';
}

$govde = '<section class="giris"><div class="gokyuzu" aria-hidden="true">' . Duzen::cizim('bulut', 'bulut b1') . Duzen::cizim('bulut', 'bulut b2') . Duzen::cizim('bulut', 'bulut b3') . '</div>'
    . '<div class="giris-yazi"><h1>Matematik, bir harita dolusu oyun</h1><p>İlkokul 1-4. sınıf çocukları ada ada gezer, sayar, toplar, böler. Yanlış yapınca ceza yoktur, Mırnav bir ipucu fısıldar.</p>' . $magazalar . '</div>'
    . '<div class="sahne" data-sahne><p class="soru" id="soru">5 + 3</p><div class="balonlar" role="group" aria-labelledby="soru">'
    . implode('', array_map(static fn (int $n, int $i): string => '<button type="button" class="balon r' . $i . '" data-sayi="' . $n . '"><svg viewBox="0 0 124 190" aria-hidden="true"><path class="ip" d="M62 142q-12 22 2 46"/><path class="govde" d="M52 146l10-14 10 14zM62 4c34 0 54 26 54 58 0 38-30 76-54 76S8 100 8 62C8 30 28 4 62 4z"/><path class="golge" d="M92 13c16 11 24 29 24 49 0 38-30 76-54 76-7 0-14-3-21-8 46-10 68-66 51-117z"/><path class="isik" d="M26 52q4-22 22-30"/></svg><span>' . $n . '</span></button>', [7, 8, 6, 9], [1, 2, 3, 4]))
    . '</div><div class="ada-mirnav">' . Duzen::cizim('ada', 'ada') . Duzen::cizim('mirnav', 'mirnav sakin') . Duzen::cizim('mirnav-mutlu', 'mirnav mutlu') . '</div>'
    . '<p class="balon-soz" role="status" data-soz>Doğru balona dokun!</p></div></section>'
    . '<section class="yol"><h2>Dokuz oyun, on bir konu</h2><p class="yol-ozet">Her sınıf ayrı bir dünya, her konu ayrı bir ada. Sorular çocuğun başarısına göre kolaylaşır ya da zorlaşır.</p><ol class="duraklar">' . $duraklar . '</ol></section>'
    . '<section class="ebeveyn"><div class="ebeveyn-ic"><div><h2>Anne babalar için</h2>'
    . '<dl><div><dt>Nerede zorlandığını görün</dt><dd>Ebeveyn bölümü konu konu başarıyı gösterir, evde yapılacak küçük öneriler verir.</dd></div>'
    . '<div><dt>Süreyi siz belirleyin</dt><dd>Günlük sınır dolunca Mırnav uykuya dalar. İsterseniz ek süre verirsiniz.</dd></div>'
    . '<div><dt>Reklam yok, sohbet yok</dt><dd>Üçüncü taraf izleme aracı da yok. Çocuğunuzun takma adı kullanım kayıtlarına yazılmaz. <a href="/gizlilik">Ayrıntılar</a></dd></div>'
    . '<div><dt>Hesap açmadan başlayın</dt><dd>Her sınıfın ilk iki adası ücretsizdir, internetsiz de oynanır. Öteki adalar üyelikle açılır; düzenli olarak yeni adalar eklenir. Hesabı isterseniz siz açarsınız; ilerlemeyi yedeklemek içindir.</dd></div></dl></div>'
    . '<img src="/assets/ekran/ebeveyn.webp" width="480" height="1039" alt="Ebeveyn bölümü: günlük dakika grafiği ve konulara göre başarı" loading="lazy"></div></section>';

return ['baslik' => 'Matematik Maceram', 'tanim' => 'İlkokul 1-4. sınıf çocukları için Türkçe, reklamsız matematik oyunları: sayma, toplama, çıkarma, çarpma, bölme, kesirler, örüntüler, paralarımız, şekiller ve saatler.', 'govde' => $govde, 'genis' => true];
