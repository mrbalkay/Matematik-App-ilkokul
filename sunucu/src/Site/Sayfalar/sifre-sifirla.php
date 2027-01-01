<?php
declare(strict_types=1);

use Matematik\Cekirdek\Dogrula;
use Matematik\Cekirdek\Hata;
use Matematik\Hizmet\Uyelik;
use Matematik\Site\Duzen;

$post = ($_SERVER['REQUEST_METHOD'] ?? '') === 'POST';
$j = $post ? ($_POST['j'] ?? '') : ($_GET['j'] ?? '');
$j = is_string($j) ? $j : '';
$hata = '';

if (Uyelik::baglantiUyesi($j, 'sifre') !== null && $post) {
    try {
        $yeni = Dogrula::yeniSifre($_POST['sifre'] ?? null);
        if ($yeni !== ($_POST['sifre2'] ?? null)) {
            throw Hata::gecersiz('Şifreler aynı değil.');
        }
        $id = Uyelik::baglantiUyesi($j, 'sifre', true);
        if ($id !== null) {
            Uyelik::sifreDegistir($id, $yeni);
            return ['baslik' => 'Şifre değişti', 'gizli' => true, 'govde' => '<h1>Şifreniz değişti</h1><p>Uygulamaya dönüp yeni şifrenizle giriş yapın. Diğer cihazlardaki oturumlar kapatıldı.</p>'];
        }
    } catch (Hata $h) {
        $hata = $h->getMessage();
    }
}
if (Uyelik::baglantiUyesi($j, 'sifre') === null) {
    return ['baslik' => 'Bağlantı geçersiz', 'durum' => 410, 'gizli' => true, 'govde' => '<h1>Bağlantı geçersiz</h1><p>Bu bağlantı kullanılmış ya da süresi dolmuş. Uygulamada “Şifremi unuttum”a dokunup yeni bir bağlantı isteyin.</p>'];
}

return [
    'baslik' => 'Yeni şifre', 'gizli' => true, 'durum' => $hata === '' ? 200 : 400,
    'govde' => '<h1>Yeni şifre belirleyin</h1>' . ($hata !== '' ? '<div class="bildiri kotu" role="alert"><p>' . Duzen::e($hata) . '</p></div>' : '')
        . '<form method="post" action="/sifre-sifirla"><input type="hidden" name="j" value="' . Duzen::e($j) . '">'
        . '<label for="sifre">Yeni şifre</label><input id="sifre" name="sifre" type="password" minlength="8" maxlength="72" autocomplete="new-password" required aria-describedby="ipucu"><p class="ipucu" id="ipucu">En az 8 karakter.</p>'
        . '<label for="sifre2">Yeni şifre, tekrar</label><input id="sifre2" name="sifre2" type="password" minlength="8" maxlength="72" autocomplete="new-password" required>'
        . '<button class="dugme" type="submit">Şifreyi değiştir</button></form>',
];
