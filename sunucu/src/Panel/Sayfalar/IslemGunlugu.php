<?php
declare(strict_types=1);

namespace Matematik\Panel\Sayfalar;

use Matematik\Cekirdek\Zaman;
use Matematik\Hizmet\Silme;
use Matematik\Panel\Donem;
use Matematik\Panel\Form;
use Matematik\Panel\Gorunum;
use Matematik\Panel\Liste;
use Matematik\Panel\Panel;

final class IslemGunlugu
{
    private const ADLAR = [
        'giris' => 'Giriş yaptı', 'giris.basarisiz' => 'Başarısız giriş', 'cikis' => 'Çıkış yaptı', 'kurulum' => 'Sunucuyu kurdu', 'csv' => 'CSV indirdi',
        'kurulum.sil' => 'Kurulum sildi', 'uye.pro' => 'Pro verdi', 'uye.pro-bitir' => 'Pro üyeliği bitirdi', 'uye.oturumlar' => 'Üye oturumlarını kapattı', 'uye.askiya-al' => 'Üyeyi askıya aldı',
        'uye.askidan-al' => 'Üyeyi askıdan aldı', 'uye.sil' => 'Üye sildi', 'kod.ekle' => 'Kod oluşturdu', 'kod.kapat' => 'Kodu kapattı', 'kod.ac' => 'Kodu açtı',
        'bildirim.kaydet' => 'Bildirim düzenledi', 'bildirim.ekle' => 'Bildirim ekledi', 'bildirim.sil' => 'Bildirim sildi', 'bildirim.durdur' => 'Bildirimleri durdurdu', 'bildirim.baslat' => 'Bildirimleri açtı',
        'ayar.duyuru' => 'Duyuruyu değiştirdi', 'ayar.uygulama' => 'Uygulama ayarını değiştirdi', 'ayar.saklama' => 'Saklama süresini değiştirdi', 'ayar.ip' => 'İzinli IP listesini değiştirdi',
        'yonetici.ekle' => 'Yönetici ekledi', 'yonetici.sil' => 'Yönetici sildi', 'yonetici.kapat' => 'Yöneticiyi kapattı', 'yonetici.ac' => 'Yöneticiyi açtı', 'yonetici.sifre' => 'Şifresini değiştirdi',
        'yonetici.totp-ac' => 'İki aşamalı doğrulamayı açtı', 'yonetici.totp-kapat' => 'İki aşamalı doğrulamayı kapattı', 'yonetici.kurtarma' => 'SSH ile hesap kurtarıldı',
    ];

    public static function goster(): void
    {
        $d = new Donem(30);
        $tur = Panel::suz('tur', ['giris.basarisiz', 'uye', 'yonetici', 'ayar', 'bildirim', 'kod', 'csv']);
        $l = new Liste('/gunluk', $d->parametre() + ['tur' => $tur]);
        $l->kosul('g.zaman >= ? AND g.zaman < ?', $d->anlar());
        if ($tur !== '') {
            $l->kosul('g.islem LIKE ?', [$tur . '%']);
        }
        $sec = 'g.*, y.kullanici';
        $bag = 'LEFT JOIN yoneticiler y ON y.id = g.yonetici_id';
        $ad = static fn (array $r): string => self::ADLAR[$r['islem']] ?? (string) $r['islem'];
        if (Liste::csvMi()) {
            $l->csv('islem-gunlugu', $sec, 'islem_gunlugu g', $bag, 'g.zaman DESC', ['Zaman', 'Yönetici', 'İşlem', 'Hedef', 'Ayrıntı', 'IP'], static fn (array $r): array => [Zaman::goster($r['zaman'], 'd.m.Y H:i:s'), $r['kullanici'] ?? '', $ad($r), $r['hedef'] ?? '', $r['ayrinti'] ?? '', $r['ip']]);
        }
        $h = Liste::suzgec('/gunluk', $d, [Form::secim('İşlem', 'tur', ['' => 'Hepsi', 'giris.basarisiz' => 'Başarısız girişler', 'uye' => 'Üyeler', 'kod' => 'Kodlar', 'bildirim' => 'Bildirimler', 'ayar' => 'Ayarlar', 'yonetici' => 'Yöneticiler', 'csv' => 'CSV indirmeleri'], $tur)])
            . $l->html($sec, 'islem_gunlugu g', $bag, 'g.zaman DESC, g.id DESC', ['Zaman', 'Yönetici', 'İşlem', 'Hedef', 'Ayrıntı', 'IP'], static fn (array $r): array => [
                Zaman::goster($r['zaman']), $r['kullanici'] === null ? '<span class="soluk">—</span>' : Gorunum::e($r['kullanici']), $r['islem'] === 'giris.basarisiz' ? Gorunum::rozet('Başarısız giriş', 'kotu') : Gorunum::e($ad($r)),
                Gorunum::e($r['hedef']), '<span class="ayrinti">' . Gorunum::e($r['ayrinti']) . '</span>', '<code>' . Gorunum::e($r['ip']) . '</code>',
            ], 'Bu süzgeçle işlem yok.') . '<p class="soluk">Yöneticilerin bu paneldeki işlemleri IP adresiyle tutulur. Başarısız giriş denemeleri kim yaparsa yapsın IP adresiyle yazılır, ' . Silme::DENEME_GUN . ' gün sonra silinir.</p>';
        Gorunum::sayfa('gunluk', 'İşlem günlüğü', $h, $d->sekmeler('/gunluk', array_filter(['tur' => $tur], 'strlen')));
    }
}
