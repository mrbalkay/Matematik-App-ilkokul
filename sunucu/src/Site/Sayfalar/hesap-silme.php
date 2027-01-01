<?php
declare(strict_types=1);

use Matematik\Cekirdek\Dogrula;
use Matematik\Cekirdek\Hata;
use Matematik\Cekirdek\Sinir;
use Matematik\Hizmet\Uyelik;
use Matematik\Site\Duzen;

$hata = '';
$durum = 200;
$gonderildi = false;
$eposta = is_string($_POST['eposta'] ?? null) ? $_POST['eposta'] : '';
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    try {
        $adres = Dogrula::eposta($eposta);
        Sinir::ip('silme-iste', 10, 3600);
        Sinir::say('silme-iste:' . $adres, 3, 3600);
        Uyelik::silmeIste($adres);
        $gonderildi = true;
    } catch (Hata $h) {
        $hata = $h->getMessage();
        $durum = $h->durum;
    }
}
$form = $gonderildi
    ? '<div class="bildiri iyi" role="status"><p>Bu adresle bir hesap varsa onay bağlantısı gönderildi. Bağlantı bir saat geçerlidir; gelmezse istenmeyen klasörüne bakın.</p></div>'
    : ($hata !== '' ? '<div class="bildiri kotu" role="alert"><p>' . Duzen::e($hata) . '</p></div>' : '')
        . '<form method="post" action="/hesap-silme"><label for="eposta">Hesabın e-posta adresi</label><input id="eposta" name="eposta" type="email" autocomplete="email" required value="' . Duzen::e($eposta) . '">'
        . '<button class="dugme" type="submit">Silme bağlantısı gönder</button></form>';

return [
    'baslik' => 'Hesap silme',
    'tanim' => 'Matematik Macerası ebeveyn hesabınızı ve verilerinizi nasıl silersiniz.',
    'durum' => $durum,
    'govde' => '<h1>Hesabınızı silin</h1><p class="ozet">Hesabı uygulamadan hemen, buradan e-posta onayıyla silebilirsiniz.</p>'
        . '<h2>Uygulamadan</h2><ol><li>Haritada kilit simgesine dokunup ebeveyn bölümünü açın.</li><li>Hesap kartında “Hesabı sil”i seçin.</li><li>Şifrenizi girip onaylayın.</li></ol>'
        . '<h2>Buradan</h2>' . $form
        . '<h2>Neler silinir?</h2><ul><li>E-posta adresiniz, şifreniz, oturumlarınız ve Pro üyelik süreniz</li><li>Çocukların takma adlarını içeren ilerleme yedeği</li><li>Hesaba bağlı cihazların ayrıntılı kullanım kayıtları</li></ul>'
        . '<p>Silme hemen yapılır ve geri alınamaz. Kimseye bağlanamayan günlük toplamlar (ör. “o gün 120 oyun oynandı”) kalır. Cihazdaki ilerleme silinmez; onu silmek için profili ya da uygulamayı kaldırın.</p>'
        . '<p>Hesabınız yoksa silinecek bir üyelik de yoktur. Kullanım kayıtlarını ebeveyn bölümünden kapatabilirsiniz.</p>',
];
