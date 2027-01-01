<?php
declare(strict_types=1);

namespace Matematik\Panel\Sayfalar;

use Matematik\Cekirdek\Ayar;
use Matematik\Cekirdek\Surum;
use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;
use Matematik\Hizmet\Ayarlar;
use Matematik\Panel\Form;
use Matematik\Panel\Gorunum;
use Matematik\Panel\IpListesi;
use Matematik\Panel\Oturum;
use Matematik\Panel\Panel;

final class AyarSayfasi
{
    public static function goster(string $hata = ''): void
    {
        $d = Ayarlar::al('duyuru');
        $gorev = (string) Ayarlar::al('son_gunluk_gorev');
        $posta = Vt::satir('SELECT COUNT(*) n, MIN(olusturma) ilk FROM posta_kuyrugu');
        $boyut = Vt::deger('SELECT SUM(data_length + index_length) FROM information_schema.tables WHERE table_schema = DATABASE()');
        $h = ($hata !== '' ? '<p class="bildiri kotu" role="alert">' . Gorunum::e($hata) . '</p>' : '')
            . ($gorev === '' || $gorev < Zaman::gunEkle(Zaman::gun(), -2) ? '<p class="bildiri kotu">Zamanlanmış görev ' . ($gorev === '' ? 'hiç çalışmadı' : 'en son ' . Zaman::kisaGun($gorev) . ' günü çalıştı') . '. Eski kayıtlar silinmiyor. Hestia > Cron bölümünde şu görev olmalı: <code>*/5 * * * * php ' . Gorunum::e(MM_KOK) . '/cron/gorev.php</code></p>' : '')
            . '<div class="iki">' . Gorunum::bolum('Duyuru', '<p class="soluk">Uygulama açıldığında ebeveyne gösterilecek kısa not.</p>' . Form::post('/ayarlar/duyuru', Form::metin('Başlık', 'baslik', (string) ($d['baslik'] ?? ''), 'maxlength="60"')
                . Form::uzun('Metin', 'metin', (string) ($d['metin'] ?? ''), 3, 'maxlength="400"') . Form::kutu('Yayında', 'etkin', !empty($d['etkin'])), 'Duyuruyu kaydet'))
            . Gorunum::bolum('Uygulama', Form::post('/ayarlar/uygulama', Form::metin('En düşük sürüm', 'en_dusuk_surum', (string) Ayarlar::al('en_dusuk_surum'), 'placeholder="Ör. 1.2.0"', 'Daha eski sürümler güncellemeye yönlendirilir. Boşsa kısıt yok.')
                . Form::metin('App Store adresi', 'magaza_ios', (string) Ayarlar::al('magaza_ios'), 'placeholder="https://apps.apple.com/…"', 'Doluysa ana sayfada indirme düğmesi görünür.', 'url')
                . Form::metin('Google Play adresi', 'magaza_android', (string) Ayarlar::al('magaza_android'), 'placeholder="https://play.google.com/…"', '', 'url'), 'Uygulama ayarlarını kaydet'))
            . Gorunum::bolum('Saklama süresi', Form::post('/ayarlar/saklama', Form::metin('Ayrıntılı kayıtlar kaç ay dursun', 'ay', (string) Ayarlar::saklamaAy(), 'required min="1" max="13"', 'En çok 13. Gizlilik sayfası bu sayıyı kendiliğinden yazar. Kısaltırsanız fazlası ilk gece silinir; günlük toplamlar kalır.', 'number'), 'Süreyi kaydet'))
            . Gorunum::bolum('Panele izinli IP adresleri', Form::post('/ayarlar/ip', Form::uzun('Adresler', 'ipler', implode("\n", (array) Ayarlar::al('izinli_ip')), 3, 'spellcheck="false"', 'Boşsa her yerden girilir. Şu anki adresiniz: ' . Oturum::ip() . '. Ev interneti adresi değişebilir; dışarıda kalırsanız SSH ile: php setup.php yonetici KULLANICI'), 'Listeyi kaydet')) . '</div>'
            . Gorunum::bolum('Sunucu durumu', Gorunum::bilgi([
                'Sunucu sürümü' => Gorunum::e(Surum::metin()), 'PHP' => PHP_VERSION, 'Veritabanı' => Gorunum::e(Vt::deger('SELECT VERSION()')) . ' <small>' . Gorunum::n($boyut / 1048576) . ' MB</small>',
                'Günlük temizlik' => $gorev === '' ? 'Hiç çalışmadı' : Zaman::kisaGun($gorev), 'Bekleyen e-posta' => $posta['n'] > 0 ? Gorunum::n($posta['n']) . ' <small>en eskisi ' . Zaman::goster($posta['ilk']) . '; SMTP ayarını denetleyin</small>' : 'Yok',
                'Ayar dosyası' => '<code>' . Gorunum::e(Ayar::dosya()) . '</code> <small>Yedekleyin: içindeki anahtar olmadan ilerleme yedekleri açılamaz.</small>',
            ]));
        Gorunum::sayfa('ayarlar', 'Ayarlar', $h, '', $hata === '' ? 200 : 400);
    }

    public static function yap(?int $id, string $islem): ?bool
    {
        $kaydet = [];
        $hata = '';
        switch ($islem) {
            case 'duyuru':
                $kaydet['duyuru'] = ['etkin' => Panel::alan('etkin') !== '', 'baslik' => mb_substr(Panel::alan('baslik'), 0, 60), 'metin' => mb_substr(Panel::alan('metin'), 0, 400)];
                if ($kaydet['duyuru']['etkin'] && ($kaydet['duyuru']['baslik'] === '' || $kaydet['duyuru']['metin'] === '')) {
                    $hata = 'Yayındaki duyurunun başlığı ve metni olmalı.';
                }
                break;
            case 'uygulama':
                $kaydet['en_dusuk_surum'] = Panel::alan('en_dusuk_surum');
                if (preg_match('/^(\d{1,3}\.\d{1,3}\.\d{1,3})?$/D', $kaydet['en_dusuk_surum']) !== 1) {
                    $hata = 'En düşük sürüm 1.2.0 biçiminde olmalı.';
                }
                foreach (['magaza_ios' => 'apps.apple.com', 'magaza_android' => 'play.google.com'] as $ad => $alan) {
                    $kaydet[$ad] = Panel::alan($ad);
                    if ($kaydet[$ad] !== '' && !str_starts_with($kaydet[$ad], "https://$alan/")) {
                        $hata = "Mağaza adresi https://$alan/ ile başlamalı.";
                    }
                }
                break;
            case 'saklama':
                $kaydet['saklama_ay'] = (int) Panel::alan('ay');
                if ($kaydet['saklama_ay'] < 1 || $kaydet['saklama_ay'] > 13) {
                    $hata = 'Saklama süresi 1-13 ay olmalı.';
                }
                break;
            case 'ip':
                [$kaydet['izinli_ip'], $bozuk] = IpListesi::coz(Panel::alan('ipler'));
                if ($bozuk !== []) {
                    $hata = 'Geçersiz adres: ' . implode(', ', $bozuk);
                } elseif ($kaydet['izinli_ip'] !== [] && !IpListesi::iceriyor($kaydet['izinli_ip'], Oturum::ip())) {
                    $hata = 'Şu anki adresiniz (' . Oturum::ip() . ') listede yok; kaydedilseydi panele giremezdiniz.';
                }
                break;
            default:
                return false;
        }
        if ($hata !== '') {
            self::goster($hata);
            return null;
        }
        foreach ($kaydet as $ad => $deger) {
            Ayarlar::koy($ad, $deger);
        }
        Oturum::gunluge("ayar.$islem", null, json_encode($kaydet, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES) ?: '');
        Panel::git('/ayarlar?m=kaydedildi');
        return null;
    }
}
