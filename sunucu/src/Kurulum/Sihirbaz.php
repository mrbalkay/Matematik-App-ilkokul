<?php
declare(strict_types=1);

namespace Matematik\Kurulum;

use Matematik\Cekirdek\Ayar;
use Matematik\Cekirdek\Kasa;
use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;
use Matematik\Hizmet\Ayarlar;
use Matematik\Hizmet\Gocmen;
use Matematik\Hizmet\Posta;
use Matematik\Panel\Form;
use Matematik\Panel\Gorunum;
use Matematik\Panel\IpListesi;
use Matematik\Panel\Totp;
use Matematik\Site\Yonlendirici;

/**
 * Web kurulum sihirbazı. SSH'ta üretilen, 2 saat geçerli anahtarla açılır. Tamamlanan adımlar diskten ve
 * veritabanından anlaşıldığı için yarıda kalan kurulum kaldığı yerden sürer. Bitince kilitlenir ve 404 olur.
 */
final class Sihirbaz
{
    private const ADIMLAR = [
        'anahtar' => 'Anahtar', 'sunucu' => 'Sunucu', 'vt' => 'Veritabanı', 'tablolar' => 'Tablolar',
        'site' => 'Site', 'yonetici' => 'Yönetici', 'guvenlik' => 'Güvenlik',
    ];
    /** Web'den içeriği görünmemesi gereken dosyalar. Sonuncusu PHP değil: nginx ek dosyası yoksa düz metin açılır. */
    private const DENEMELER = ['/src/baslat.php', '/config/ayar.ornek.php', '/database/goc.php', '/deploy/hestia-nginx.conf'];

    public static function web(): void
    {
        // Kilitliyse sayfa yok gibi davranır: panelin adresi burada da görünmez
        if (Ayar::kurulu()) {
            Yonlendirici::yok();
            return;
        }
        Gorunum::basliklar(200);
        try {
            self::isle();
        } catch (\Throwable $e) {
            error_log('[matematik] sihirbaz: ' . $e->getMessage() . ' @ ' . $e->getFile() . ':' . $e->getLine());
            http_response_code(500);
            self::yaz('Sihirbaz durdu', null, '<h1>Sihirbaz durdu</h1><p>Sunucunun verdiği hata:</p><pre>' . Gorunum::e($e->getMessage()) . '</pre>'
                . '<p>Sık görülen neden, dosyaların root kullanıcısına ait olmasıdır. SSH ile root olarak düzeltin:</p><pre>' . Gorunum::e(self::sahipKomutu()) . '</pre>'
                . '<p><a class="dugme" href="/setup.php">Yeniden dene</a></p>');
        }
    }

    private static function isle(): void
    {
        $post = ($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'POST';
        $anahtar = AyarYazici::oku('kurulum-anahtari.php');
        if ((int) ($anahtar['bitis'] ?? 0) < time()) {
            http_response_code($post ? 403 : 200);
            self::yaz('Kurulum anahtarı gerekli', null, '<h1>Kurulum anahtarı gerekli</h1>' . ($anahtar !== [] ? '<p class="bildiri kotu">Anahtarın süresi dolmuş. Yenisini üretin.</p>' : '')
                . '<p>Kurulumu yalnızca sunucuya SSH ile girebilen kişi başlatabilir. Sunucuda şu komutu çalıştırın, sonra bu sayfayı yenileyin:</p><pre>' . Gorunum::e(self::anahtarKomutu()) . '</pre>');
            return;
        }
        self::oturum();
        if ($post && !hash_equals((string) $_SESSION['csrf'], is_string($_POST['csrf'] ?? null) ? $_POST['csrf'] : '')) {
            http_response_code(400);
            self::yaz('Form yenilenmeli', null, '<h1>Form yenilenmeli</h1><p>Sayfanın süresi dolmuş olabilir.</p><p><a class="dugme" href="/setup.php">Sihirbaza dön</a></p>');
            return;
        }
        $adim = is_string($_GET['adim'] ?? null) ? $_GET['adim'] : '';
        if (($_SESSION['anahtar'] ?? '') !== $anahtar['ozet']) {
            $hata = [];
            if ($post && $adim === 'anahtar') {
                $verilen = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', self::alan('anahtar')) ?? '');
                if (hash_equals((string) $anahtar['ozet'], hash('sha256', $verilen))) {
                    session_regenerate_id(true);
                    $_SESSION['anahtar'] = $anahtar['ozet'];
                    self::git(self::siradaki());
                    return;
                }
                usleep(400000);
                http_response_code(403);
                $hata = ['Anahtar hatalı. SSH ekranındaki 24 karakteri girin.'];
            }
            self::goster('anahtar', $hata);
            return;
        }
        $siradaki = self::siradaki();
        $sira = array_keys(self::ADIMLAR);
        $no = array_search($adim, $sira, true);
        if ($no === false || $no === 0 || $no > array_search($siradaki, $sira, true)) {
            self::git($siradaki);
            return;
        }
        if (!$post) {
            self::goster($adim);
            return;
        }
        $hatalar = self::{'kaydet' . ucfirst($adim)}();
        if ($hatalar === null) {
            return;
        }
        if ($hatalar !== []) {
            http_response_code(400);
            self::goster($adim, $hatalar);
            return;
        }
        self::git(self::siradaki());
    }

    private static function siradaki(): string
    {
        if (empty($_SESSION['sunucu']) && AyarYazici::oku('ayar.php') === []) {
            return 'sunucu';
        }
        try {
            Ayar::metin('vt.ad') !== '' ? Vt::deger('SELECT 1') : throw new \RuntimeException();
        } catch (\Throwable) {
            return 'vt';
        }
        return match (true) {
            Gocmen::bekleyen() !== [] => 'tablolar',
            Ayar::metin('yasal.eposta') === '' || Ayar::metin('gizli.anahtar') === '' => 'site',
            (int) Vt::deger('SELECT COUNT(*) FROM yoneticiler') === 0 => 'yonetici',
            default => 'guvenlik',
        };
    }

    // --- Adımlar: kaydet… boş dizi başarı, dolu dizi hatalar, null yanıt verildi -------------------

    /** @return list<array{0:string,1:bool,2:string}> */
    private static function denetimler(): array
    {
        $o = [['PHP 8.1 veya üstü', PHP_VERSION_ID >= 80100, PHP_VERSION]];
        foreach (['pdo_mysql', 'mbstring', 'openssl', 'curl', 'json'] as $x) {
            $o[] = ["$x eklentisi", extension_loaded($x), extension_loaded($x) ? 'Yüklü' : 'PHP sürümünüz için kurun'];
        }
        $o[] = ['Ayar klasörü yazılabilir', is_writable(AyarYazici::klasor()), AyarYazici::klasor()];
        $o[] = ['HTTPS', Yonlendirici::https() || self::yerel(), Yonlendirici::https() ? 'Açık' : (self::yerel() ? 'Yerel deneme, atlandı' : "Hestia'da alan adı için SSL'i açın")];
        return $o;
    }

    private static function kaydetSunucu(): array
    {
        $eksik = array_filter(self::denetimler(), static fn (array $d): bool => !$d[1]);
        $_SESSION['sunucu'] = $eksik === [];
        return array_values(array_map(static fn (array $d): string => "$d[0]: $d[2]", $eksik));
    }

    private static function kaydetVt(): array
    {
        $vt = ['sunucu' => self::alan('sunucu'), 'port' => (int) self::alan('port'), 'ad' => self::alan('ad'), 'kullanici' => self::alan('kullanici'), 'sifre' => self::ham('sifre')];
        if ($vt['sifre'] === '') {
            $vt['sifre'] = Ayar::metin('vt.sifre');
        }
        if ($vt['sunucu'] === '' || $vt['ad'] === '' || $vt['kullanici'] === '' || $vt['port'] < 1 || $vt['port'] > 65535 || preg_match('/[;\s]/', $vt['sunucu'] . $vt['ad']) === 1) {
            return ['Sunucu, kapı, veritabanı adı ve kullanıcı zorunludur.'];
        }
        try {
            $surum = (string) Vt::baglan($vt)->query('SELECT VERSION()')->fetchColumn();
        } catch (\PDOException $e) {
            return ['Bağlanılamadı: ' . $e->getMessage()];
        }
        $no = preg_match('/^(\d+\.\d+\.\d+)/', $surum, $m) === 1 ? $m[1] : '0';
        $maria = stripos($surum, 'mariadb') !== false;
        if (version_compare($no, $maria ? '10.4.0' : '8.0.0', '<')) {
            return ["Veritabanı sürümü eski ($surum). MySQL 8.0 ya da MariaDB 10.4 ve üstü gerekir."];
        }
        AyarYazici::birlestir(['vt' => $vt]);
        Vt::kapat();
        $_SESSION['bildiri'] = "Bağlantı kuruldu ($surum).";
        return [];
    }

    private static function kaydetTablolar(): array
    {
        $_SESSION['bildiri'] = count(Gocmen::uygula()) . ' adım uygulandı, tablolar hazır.';
        return [];
    }

    private static function kaydetSite(): array
    {
        $adres = rtrim(self::alan('adres'), '/');
        $p = parse_url($adres);
        $yerel = in_array($p['host'] ?? '', ['127.0.0.1', 'localhost'], true);
        $hata = [];
        if (!filter_var($adres, FILTER_VALIDATE_URL) || isset($p['path']) || (($p['scheme'] ?? '') !== 'https' && !$yerel)) {
            $hata[] = 'Site adresi https:// ile başlamalı, sonunda yol olmamalı.';
        }
        foreach (['yasal_ad' => 'Ad ya da unvan', 'yasal_adres' => 'Açık adres'] as $a => $etiket) {
            if (mb_strlen(self::alan($a)) < 3 || mb_strlen(self::alan($a)) > 300) {
                $hata[] = "$etiket gerekli.";
            }
        }
        foreach (['yasal_eposta' => 'İletişim e-postası', 'gonderen' => 'Gönderen adresi'] as $a => $etiket) {
            if (!filter_var(self::alan($a), FILTER_VALIDATE_EMAIL)) {
                $hata[] = "$etiket geçerli değil.";
            }
        }
        $port = (int) (self::alan('smtp_port') ?: 587);
        if ($port < 1 || $port > 65535) {
            $hata[] = 'SMTP kapısı geçerli değil.';
        }
        if ($hata !== []) {
            return $hata;
        }
        $guvenlik = self::alan('smtp_guvenlik');
        AyarYazici::birlestir([
            'site' => ['adres' => $adres],
            'yasal' => ['ad' => self::alan('yasal_ad'), 'adres' => self::alan('yasal_adres'), 'eposta' => self::alan('yasal_eposta')],
            'posta' => [
                'gonderen' => self::alan('gonderen'), 'smtp_sunucu' => self::alan('smtp_sunucu'), 'smtp_port' => $port, 'smtp_kullanici' => self::alan('smtp_kullanici'),
                'smtp_sifre' => self::ham('smtp_sifre') !== '' ? self::ham('smtp_sifre') : Ayar::metin('posta.smtp_sifre'),
                'smtp_guvenlik' => in_array($guvenlik, ['tls', 'ssl', 'yok'], true) ? $guvenlik : 'tls',
            ],
        ]);
        // Var olan anahtar korunur: değişirse eski yedekler okunamaz
        if ((AyarYazici::oku('ayar.php')['gizli']['anahtar'] ?? '') === '') {
            AyarYazici::birlestir(['gizli' => ['anahtar' => base64_encode(random_bytes(32))]]);
        }
        $_SESSION['bildiri'] = 'Site bilgileri kaydedildi.';
        if (self::alan('dene') !== '') {
            try {
                Posta::yolla(self::alan('yasal_eposta'), 'Deneme e-postası', "Bu e-posta kurulum sihirbazından geldi. E-posta ayarlarınız çalışıyor.\n");
                $_SESSION['bildiri'] .= ' Deneme e-postası gönderildi; gelen kutusunu denetleyin.';
            } catch (\Throwable $e) {
                return ['Bilgiler kaydedildi ama deneme e-postası gönderilemedi: ' . $e->getMessage() . ' Ayarı düzeltin ya da denemeyi kapatıp devam edin.'];
            }
        }
        return [];
    }

    private static function kaydetYonetici(): array
    {
        $bekleyen = $_SESSION['bekleyen'] ?? null;
        if (is_array($bekleyen) && isset($_POST['vazgec'])) {
            unset($_SESSION['bekleyen']);
            return [];
        }
        if (is_array($bekleyen) && isset($_POST['kod'])) {
            $sayac = Totp::esles($bekleyen['gizli'], self::alan('kod'));
            if ($sayac === null) {
                return ['Kod tutmadı. Uygulamadaki güncel 6 haneyi girin; telefonun saati doğru olmalı.'];
            }
            self::yoneticiEkle($bekleyen['kullanici'], $bekleyen['sifre'], $bekleyen['ipler'], $bekleyen['gizli'], $sayac);
            unset($_SESSION['bekleyen']);
            return [];
        }
        $ad = strtolower(self::alan('kullanici'));
        $sifre = self::ham('sifre');
        $hata = [];
        if (preg_match('/^[a-z0-9_.-]{3,40}$/D', $ad) !== 1) {
            $hata[] = 'Kullanıcı adı 3-40 karakter olmalı: a-z, rakam, nokta, tire, alt çizgi.';
        }
        if (mb_strlen($sifre) < 12 || strlen($sifre) > 72) {
            $hata[] = 'Şifre 12-72 karakter olmalı.';
        } elseif ($sifre !== self::ham('sifre2')) {
            $hata[] = 'Şifreler aynı değil.';
        }
        [$ipler, $bozuk] = IpListesi::coz(self::alan('ipler'));
        if ($bozuk !== []) {
            $hata[] = 'Geçersiz IP: ' . implode(', ', $bozuk);
        } elseif ($ipler !== [] && !IpListesi::iceriyor($ipler, (string) $_SERVER['REMOTE_ADDR'])) {
            $hata[] = 'Şu anki adresiniz (' . $_SERVER['REMOTE_ADDR'] . ') listede yok; böyle kaydederseniz panele giremezsiniz.';
        }
        if ($hata !== []) {
            return $hata;
        }
        if (self::alan('totp') !== '') {
            $_SESSION['bekleyen'] = ['kullanici' => $ad, 'sifre' => Kasa::sifrele($sifre), 'ipler' => $ipler, 'gizli' => Totp::gizliUret()];
            return [];
        }
        self::yoneticiEkle($ad, Kasa::sifrele($sifre), $ipler, null, null);
        return [];
    }

    /** @param list<string> $ipler */
    private static function yoneticiEkle(string $ad, string $ozet, array $ipler, ?string $gizli, ?int $sayac): void
    {
        $id = Vt::ekle('yoneticiler', ['kullanici' => $ad, 'sifre' => $ozet, 'totp_gizli' => $gizli, 'totp_sayac' => $sayac]);
        Vt::ekle('islem_gunlugu', ['yonetici_id' => $id, 'islem' => 'kurulum', 'hedef' => $ad, 'ip' => (string) $_SERVER['REMOTE_ADDR'], 'zaman' => Zaman::utc()]);
        Ayarlar::koy('izinli_ip', $ipler);
        $_SESSION['bildiri'] = "\"$ad\" yöneticisi oluşturuldu.";
    }

    private static function kaydetGuvenlik(): ?array
    {
        $sonuc = [];
        foreach (self::DENEMELER as $yol) {
            $ch = curl_init(Ayar::metin('site.adres') . $yol);
            curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 6, CURLOPT_CONNECTTIMEOUT => 4]);
            $govde = curl_exec($ch);
            $kod = $govde === false ? 0 : (int) curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
            $sonuc[$yol] = match (true) {
                $kod === 0 => ['orta', 'Bağlanılamadı: ' . curl_error($ch)],
                $kod === 200 && trim((string) $govde) !== '' => ['kotu', 'Dosyanın içeriği görünüyor'],
                default => ['iyi', "Kapalı (HTTP $kod)"],
            };
        }
        $_SESSION['deneme'] = $sonuc;
        $turler = array_column($sonuc, 0);
        if (in_array('kotu', $turler, true)) {
            return ['Özel dosyaların bir kısmı web\'den okunuyor. Aşağıdaki komutları root olarak çalıştırıp yeniden denetleyin.'];
        }
        if (in_array('orta', $turler, true) && self::alan('elle') === '') {
            return ['Sunucu kendi adresine bağlanamadı. Adresleri tarayıcıda açıp içeriğin görünmediğini doğrulayın, sonra kutuyu işaretleyin.'];
        }
        AyarYazici::yaz('kurulum-kilidi.php', ['bitti' => gmdate('c')], 'Kurulum tamamlandı. Silinirse sihirbaz yeniden açılır.');
        @unlink(Ayar::dizin() . '/kurulum-anahtari.php');
        $_SESSION = [];
        session_destroy();
        self::yaz('Kurulum tamamlandı', null, '<h1>Kurulum tamamlandı</h1><p>Sihirbaz kilitlendi; bu adres artık 404 verir.</p>'
            . '<h2>1. Zamanlanmış görev</h2><p>Hestia > Cron > Görev ekle. Dakika <code>*/5</code>, diğerleri <code>*</code>, komut:</p><pre>' . Gorunum::e(PHP_BINDIR . '/php ' . MM_KOK . '/cron/gorev.php') . '</pre>'
            . '<h2>2. Ayar dosyasını yedekleyin</h2><p>Bu dosyadaki anahtar kaybolursa üyelerin ilerleme yedekleri açılamaz:</p><pre>' . Gorunum::e(Ayar::dosya()) . '</pre>'
            . '<h2>3. Panelin adresini not edin</h2><p>Bu adres sitenin hiçbir yerinde yazmaz:</p><pre>' . Gorunum::e(Ayar::metin('site.adres')) . '/mathx</pre><p><a class="dugme" href="/mathx">Panele gir</a></p>');
        return null;
    }

    // --- Görünüm ---------------------------------------------------------------------------------

    /** @param list<string> $hatalar */
    private static function goster(string $adim, array $hatalar = []): void
    {
        $h = '';
        if (!empty($_SESSION['bildiri'])) {
            $h .= '<p class="bildiri iyi" role="status">' . Gorunum::e($_SESSION['bildiri']) . '</p>';
            unset($_SESSION['bildiri']);
        }
        if ($hatalar !== []) {
            $h .= '<div class="bildiri kotu" role="alert">' . implode('', array_map(static fn (string $x): string => '<p>' . Gorunum::e($x) . '</p>', $hatalar)) . '</div>';
        }
        self::yaz(self::ADIMLAR[$adim], $adim, self::{'form' . ucfirst($adim)}($h));
    }

    private static function form(string $adim, string $ic, string $dugme, string $sinif = ''): string
    {
        return '<form method="post" action="/setup.php?adim=' . $adim . '" class="form"><input type="hidden" name="csrf" value="' . Gorunum::e($_SESSION['csrf']) . '">' . $ic
            . '<p><button class="dugme' . $sinif . '" type="submit">' . $dugme . '</button></p></form>';
    }

    private static function formAnahtar(string $h): string
    {
        return "<h1>Kurulum anahtarı</h1>$h<p>SSH ekranındaki 24 karakterlik anahtarı girin.</p>"
            . self::form('anahtar', Form::metin('Anahtar', 'anahtar', '', 'required autofocus autocomplete="off" spellcheck="false"'), 'Devam et');
    }

    private static function formSunucu(string $h): string
    {
        $s = '';
        foreach (self::denetimler() as [$ad, $iyi, $not]) {
            $s .= '<tr><td>' . Gorunum::rozet($iyi ? 'Uygun' : 'Eksik', $iyi ? 'iyi' : 'kotu') . '</td><td>' . Gorunum::e($ad) . '</td><td class="kir">' . Gorunum::e($not) . '</td></tr>';
        }
        return "<h1>Sunucu denetimi</h1>$h<div class=\"kaydir\"><table><thead><tr><th>Durum</th><th>Gereken</th><th>Bulunan</th></tr></thead><tbody>$s</tbody></table></div>" . self::form('sunucu', '', 'Devam et');
    }

    private static function formVt(string $h): string
    {
        $d = static fn (string $a, string $ayar): string => isset($_POST[$a]) ? self::alan($a) : Ayar::metin($ayar);
        return "<h1>Veritabanı</h1>$h<p>Hestia > Veritabanları bölümünde oluşturduğunuz veritabanının bilgileri. Bağlantı denenir, çalışırsa kaydedilir.</p>" . self::form('vt', '<div class="yanyana">'
            . Form::metin('Sunucu', 'sunucu', $d('sunucu', 'vt.sunucu'), 'required') . Form::metin('Kapı', 'port', $d('port', 'vt.port'), 'required inputmode="numeric"') . '</div>'
            . Form::metin('Veritabanı adı', 'ad', $d('ad', 'vt.ad'), 'required autocomplete="off"') . Form::metin('Kullanıcı', 'kullanici', $d('kullanici', 'vt.kullanici'), 'required autocomplete="off"')
            . Form::metin('Şifre', 'sifre', '', 'autocomplete="new-password"', Ayar::metin('vt.sifre') !== '' ? 'Boş bırakırsanız kayıtlı şifre kalır.' : '', 'password'), 'Bağlan ve kaydet');
    }

    private static function formTablolar(string $h): string
    {
        $b = Gocmen::bekleyen();
        return "<h1>Tablolar</h1>$h<p>" . ($b === [] ? 'Bütün tablolar hazır.' : 'Oluşturulacak adımlar: <code>' . implode('</code>, <code>', array_map([Gorunum::class, 'e'], $b)) . '</code>') . '</p>' . self::form('tablolar', '', 'Tabloları oluştur');
    }

    private static function formSite(string $h): string
    {
        $d = static fn (string $a, string $deger): string => isset($_POST[$a]) ? self::alan($a) : $deger;
        $alan = (string) parse_url(Ayar::metin('site.adres'), PHP_URL_HOST);
        $sunucu = self::yerel() ? 'http://' . $_SERVER['HTTP_HOST'] : 'https://' . preg_replace('/[^a-z0-9.-]/', '', strtolower((string) $_SERVER['HTTP_HOST']));
        return "<h1>Site bilgileri</h1>$h" . self::form('site', Form::metin('Site adresi', 'adres', $d('adres', $sunucu), 'required', '', 'url')
            . '<h2>Veri sorumlusu</h2><p class="soluk">Gizlilik ve destek sayfalarında herkese görünür.</p>'
            . Form::metin('Ad ya da unvan', 'yasal_ad', $d('yasal_ad', Ayar::metin('yasal.ad')), 'required') . Form::metin('Açık adres', 'yasal_adres', $d('yasal_adres', Ayar::metin('yasal.adres')), 'required')
            . Form::metin('İletişim e-postası', 'yasal_eposta', $d('yasal_eposta', Ayar::metin('yasal.eposta')), 'required', '', 'email')
            . '<h2>E-posta gönderimi</h2><p class="soluk">Doğrulama ve şifre sıfırlama için. Hestia > Posta bölümünde bir hesap açıp burada kullanın. SMTP sunucusu boşsa PHP mail() denenir.</p>'
            . Form::metin('Gönderen adresi', 'gonderen', $d('gonderen', Ayar::metin('posta.gonderen') ?: "bilgi@$alan"), 'required', '', 'email')
            . '<div class="yanyana">' . Form::metin('SMTP sunucusu', 'smtp_sunucu', $d('smtp_sunucu', Ayar::metin('posta.smtp_sunucu'))) . Form::metin('SMTP kapısı', 'smtp_port', $d('smtp_port', Ayar::metin('posta.smtp_port')), 'inputmode="numeric"') . '</div>'
            . '<div class="yanyana">' . Form::metin('SMTP kullanıcısı', 'smtp_kullanici', $d('smtp_kullanici', Ayar::metin('posta.smtp_kullanici')), 'autocomplete="off"')
            . Form::metin('SMTP şifresi', 'smtp_sifre', '', 'autocomplete="new-password"', Ayar::metin('posta.smtp_sifre') !== '' ? 'Boş bırakırsanız kayıtlı şifre kalır.' : '', 'password') . '</div>'
            . Form::secim('Şifreleme', 'smtp_guvenlik', ['tls' => 'STARTTLS (587)', 'ssl' => 'SSL (465)', 'yok' => 'Yok (yalnızca aynı sunucu)'], $d('smtp_guvenlik', Ayar::metin('posta.smtp_guvenlik')))
            . Form::kutu('İletişim adresine deneme e-postası gönder', 'dene', isset($_POST['dene'])), 'Kaydet');
    }

    private static function formYonetici(string $h): string
    {
        $b = $_SESSION['bekleyen'] ?? null;
        if (is_array($b)) {
            return "<h1>İki aşamalı doğrulama</h1>$h" . self::form('yonetici', Gorunum::totpKutusu($b['gizli'], $b['kullanici'])
                . Form::metin('Uygulamadaki 6 haneli kod', 'kod', '', 'required autofocus inputmode="numeric" autocomplete="one-time-code"'), 'Doğrula ve oluştur')
                . self::form('yonetici', '<input type="hidden" name="vazgec" value="1">', 'Vazgeç', ' ikincil');
        }
        return "<h1>İlk yönetici</h1>$h" . self::form('yonetici', Form::metin('Kullanıcı adı', 'kullanici', self::alan('kullanici'), 'required autocomplete="username"')
            . Form::metin('Şifre', 'sifre', '', 'required minlength="12" autocomplete="new-password"', 'En az 12 karakter.', 'password') . Form::metin('Şifre, tekrar', 'sifre2', '', 'required minlength="12" autocomplete="new-password"', '', 'password')
            . Form::kutu('İki aşamalı doğrulamayı aç (önerilir)', 'totp', isset($_POST['totp']), 'Google Authenticator gibi bir uygulama gerekir.')
            . Form::metin('İzinli IP adresleri (isteğe bağlı)', 'ipler', self::alan('ipler'), '', 'Doluysa panel yalnızca bu adreslerden açılır. Ev interneti adresi değişebilir; emin değilseniz boş bırakın. Şu anki adresiniz: ' . $_SERVER['REMOTE_ADDR']), 'Yöneticiyi oluştur');
    }

    private static function formGuvenlik(string $h): string
    {
        $d = $_SESSION['deneme'] ?? [];
        $s = '';
        foreach (self::DENEMELER as $yol) {
            [$tur, $not] = $d[$yol] ?? ['notr', 'Henüz denenmedi'];
            $s .= '<tr><td>' . Gorunum::rozet(['iyi' => 'Kapalı', 'kotu' => 'Açık', 'orta' => 'Bilinmiyor', 'notr' => 'Bekliyor'][$tur], $tur) . '</td><td><code>' . $yol . '</code></td><td>' . Gorunum::e($not) . '</td></tr>';
        }
        $turler = array_column($d, 0);
        return "<h1>Güvenlik denetimi</h1>$h<p>Site kendi adresine bağlanıp özel dosyaların web'den okunamadığını denetler.</p><div class=\"kaydir\"><table><thead><tr><th>Durum</th><th>Adres</th><th>Sonuç</th></tr></thead><tbody>$s</tbody></table></div>"
            . (array_intersect(['kotu', 'orta'], $turler) !== [] ? '<h2>nginx ayarı</h2><p>Root olarak çalıştırın:</p><pre>' . Gorunum::e(self::nginxKomutu()) . '</pre>' : '')
            . self::form('guvenlik', in_array('orta', $turler, true) ? Form::kutu('Adresleri tarayıcıda açtım, içerik görünmüyor', 'elle', false) : '', 'Denetle ve bitir');
    }

    private static function yaz(string $baslik, ?string $adim, string $govde): void
    {
        $cubuk = '';
        if ($adim !== null) {
            $gecti = true;
            foreach (self::ADIMLAR as $a => $ad) {
                $gecti = $gecti && $a !== $adim;
                $cubuk .= '<li' . ($a === $adim ? ' aria-current="step"' : ($gecti ? ' class="tamam"' : '')) . ">$ad</li>";
            }
            $cubuk = '<ol class="adimlar" aria-label="Kurulum adımları">' . $cubuk . '</ol>';
        }
        Gorunum::kart($baslik, $govde, null, $cubuk, 'genis');
    }

    // --- Yardımcılar -----------------------------------------------------------------------------

    private static function alan(string $ad): string
    {
        return trim(self::ham($ad));
    }

    private static function ham(string $ad): string
    {
        return is_string($_POST[$ad] ?? null) ? $_POST[$ad] : '';
    }

    private static function git(string $adim): void
    {
        header('Location: /setup.php?adim=' . $adim, true, 303);
    }

    private static function oturum(): void
    {
        session_name('mm_kurulum');
        session_start(['use_strict_mode' => true, 'use_only_cookies' => true, 'cookie_httponly' => true, 'cookie_samesite' => 'Strict', 'cookie_secure' => Yonlendirici::https()]);
        $_SESSION['csrf'] ??= Kasa::jeton();
    }

    private static function yerel(): bool
    {
        $h = preg_replace('/:\d+$/', '', (string) ($_SERVER['HTTP_HOST'] ?? ''));
        return in_array($_SERVER['REMOTE_ADDR'] ?? '', ['127.0.0.1', '::1'], true) && in_array($h, ['127.0.0.1', 'localhost'], true);
    }

    /** @return array{0:string,1:string} Hestia kullanıcısı ve alan adı */
    private static function hestia(): array
    {
        return preg_match('#^/home/([^/]+)/web/([^/]+)/public_html$#', MM_KOK, $m) === 1 ? [$m[1], $m[2]] : ['KULLANICI', 'ALANADI'];
    }

    private static function anahtarKomutu(): string
    {
        return 'cd ' . MM_KOK . "\nsudo -u " . self::hestia()[0] . ' php setup.php anahtar';
    }

    private static function sahipKomutu(): string
    {
        [$k, $a] = self::hestia();
        return "chown -R $k:$k /home/$k/web/$a/public_html /home/$k/web/$a/private";
    }

    private static function nginxKomutu(): string
    {
        [$k, $a] = self::hestia();
        $d = "/home/$k/conf/web/$a";
        // Ek dosya yalnızca nginx + PHP-FPM içindir; nginx'in arkasında Apache varsa bütün adresler ana sayfayı açar
        return "if grep -q '^[[:space:]]*fastcgi_pass' $d/nginx.ssl.conf; then\n  cp " . MM_KOK . "/deploy/hestia-nginx.conf $d/nginx.ssl.conf_matematik\n"
            . "else\n  echo 'Bu sitede Apache var: nginx ek dosyası gerekmez, kuralları .htaccess uygular'\n  rm -f $d/nginx.ssl.conf_matematik\nfi\nnginx -t && systemctl reload nginx";
    }
}
