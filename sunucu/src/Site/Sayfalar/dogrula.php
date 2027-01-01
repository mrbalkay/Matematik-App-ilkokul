<?php
declare(strict_types=1);

use Matematik\Cekirdek\Vt;
use Matematik\Hizmet\Uyelik;
use Matematik\Site\Duzen;

// Onay düğmeyle verilir: bağlantıyı önceden açan e-posta tarayıcıları hesabı doğrulamış olmaz
$post = ($_SERVER['REQUEST_METHOD'] ?? '') === 'POST';
$j = $post ? ($_POST['j'] ?? '') : ($_GET['j'] ?? '');
$j = is_string($j) ? $j : '';
$id = Uyelik::baglantiUyesi($j, 'dogrula', $post);

if ($id === null) {
    return ['baslik' => 'Bağlantı geçersiz', 'durum' => 410, 'gizli' => true, 'govde' => '<h1>Bağlantı geçersiz</h1><p>Bu bağlantı kullanılmış ya da süresi dolmuş. Adresinizi zaten doğruladıysanız bir şey yapmanız gerekmez.</p>'];
}
if ($post) {
    Vt::calistir('UPDATE uyeler SET dogrulandi = UTC_TIMESTAMP() WHERE id = ?', [$id]);
    return ['baslik' => 'Adres doğrulandı', 'gizli' => true, 'govde' => '<h1>E-posta adresiniz doğrulandı</h1><p>Bu sayfayı kapatıp uygulamaya dönebilirsiniz.</p>'];
}

return [
    'baslik' => 'E-posta doğrulama', 'gizli' => true,
    'govde' => '<h1>E-posta adresinizi doğrulayın</h1><p><strong>' . Duzen::e((string) Vt::deger('SELECT eposta FROM uyeler WHERE id = ?', [$id])) . '</strong> adresi sizin mi?</p>'
        . '<form method="post" action="/dogrula"><input type="hidden" name="j" value="' . Duzen::e($j) . '"><button class="dugme" type="submit">Evet, doğrula</button></form>',
];
