<?php
declare(strict_types=1);

use Matematik\Cekirdek\Vt;
use Matematik\Hizmet\Silme;
use Matematik\Hizmet\Uyelik;
use Matematik\Site\Duzen;

$post = ($_SERVER['REQUEST_METHOD'] ?? '') === 'POST';
$j = $post ? ($_POST['j'] ?? '') : ($_GET['j'] ?? '');
$j = is_string($j) ? $j : '';
$id = Uyelik::baglantiUyesi($j, 'sil', $post);

if ($id === null) {
    return ['baslik' => 'Bağlantı geçersiz', 'durum' => 410, 'gizli' => true, 'govde' => '<h1>Bağlantı geçersiz</h1><p>Bu bağlantı kullanılmış ya da süresi dolmuş.</p><p><a class="dugme" href="/hesap-silme">Yeni bağlantı iste</a></p>'];
}
if ($post) {
    Silme::uye($id);
    return ['baslik' => 'Hesap silindi', 'gizli' => true, 'govde' => '<h1>Hesabınız silindi</h1><p>Hesap, ilerleme yedeği ve bağlı cihazların kullanım kayıtları silindi.</p><p><a class="dugme" href="/">Ana sayfaya dön</a></p>'];
}
$eposta = (string) Vt::deger('SELECT eposta FROM uyeler WHERE id = ?', [$id]);

return [
    'baslik' => 'Hesabı sil', 'gizli' => true,
    'govde' => '<h1>Hesabı kalıcı olarak silin</h1><p><strong>' . Duzen::e($eposta) . '</strong> hesabı, ilerleme yedeği ve bağlı cihazların kullanım kayıtları silinecek. Bu işlem geri alınamaz.</p>'
        . '<form method="post" action="/hesap-silme/onay"><input type="hidden" name="j" value="' . Duzen::e($j) . '"><button class="dugme tehlike" type="submit">Hesabı sil</button></form>',
];
