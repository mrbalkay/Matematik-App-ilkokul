<?php
declare(strict_types=1);

use Matematik\Cekirdek\Ayar;
use Matematik\Site\Duzen;

$eposta = Duzen::e(Ayar::metin('yasal.eposta'));
$sorular = [
    'Oyun konuşmuyor, soruları okumuyor' => 'Uygulama yalnızca cihaza indirilmiş Türkçe sesi kullanır. Cihaz ayarlarında metin okuma bölümünden Türkçe ses paketini indirip uygulamayı yeniden açın. Sessiz mod ve ses düzeyini de denetleyin.',
    'Ebeveyn bölümüne nasıl girilir?' => 'Haritanın altındaki kilit simgesine dokunun, kilidi basılı tutun ve sorulan işlemi cevaplayın.',
    'Şifremi unuttum' => 'Giriş ekranında “Şifremi unuttum”a dokunun. Bir saat geçerli bir bağlantı e-postanıza gelir; gelmezse istenmeyen klasörüne bakın.',
    'Telefon değiştirdim, ilerleme nerede?' => 'Eski cihazda ebeveyn hesabıyla yedekleme açıksa yeni cihazda aynı hesapla giriş yapın. Yedek alınmadıysa ilerleme eski cihazda kalır.',
    'Bildirimleri azaltmak ya da kapatmak istiyorum' => 'Ebeveyn bölümünden ya da cihazın bildirim ayarlarından kapatabilirsiniz.',
    'Hesabımı silmek istiyorum' => '<a href="/hesap-silme">Hesap silme sayfasındaki</a> adımları izleyin.',
];
$liste = '';
foreach ($sorular as $s => $c) {
    $liste .= '<details><summary>' . $s . '</summary><p>' . $c . '</p></details>';
}

return [
    'baslik' => 'Destek',
    'tanim' => 'Matematik Macerası için sık sorulan sorular ve iletişim.',
    'govde' => '<h1>Destek</h1><p class="ozet">Yanıtı burada bulamazsanız yazın: <a href="mailto:' . $eposta . '">' . $eposta . '</a></p>' . $liste
        . '<h2>Yazarken</h2><p>Cihazın modelini, uygulama sürümünü ve ne yaparken sorun çıktığını ekleyin. Çocuğunuzun adını ya da fotoğrafını göndermeyin.</p>',
];
