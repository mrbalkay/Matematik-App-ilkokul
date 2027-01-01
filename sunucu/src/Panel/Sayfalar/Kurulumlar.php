<?php
declare(strict_types=1);

namespace Matematik\Panel\Sayfalar;

use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;
use Matematik\Hizmet\Mufredat;
use Matematik\Hizmet\Silme;
use Matematik\Panel\Donem;
use Matematik\Panel\Form;
use Matematik\Panel\Gorunum;
use Matematik\Panel\Liste;
use Matematik\Panel\Oturum;
use Matematik\Panel\Panel;

final class Kurulumlar
{
    public static function goster(): void
    {
        $d = new Donem(30);
        $platform = Panel::suz('platform', ['android', 'ios', 'web']);
        $uye = Panel::suz('uye', ['0', '1']);
        $olcut = Panel::suz('olcut', ['ilk', 'son']) ?: 'son';
        $kod = strtoupper(preg_replace('/[^A-Fa-f0-9]/', '', is_string($_GET['kod'] ?? null) ? $_GET['kod'] : '') ?? '');
        $l = new Liste('/kurulumlar', $d->parametre() + ['platform' => $platform, 'uye' => $uye, 'olcut' => $olcut, 'kod' => $kod]);
        if ($kod !== '') {
            // Kısa kod numaranın başıdır: aralık araması dizini kullanır
            $l->kosul('k.uuid BETWEEN ? AND ?', [hex2bin(str_pad(substr($kod, 0, 32), 32, '0')), hex2bin(str_pad(substr($kod, 0, 32), 32, 'F'))]);
        } else {
            $l->kosul("k.$olcut >= ? AND k.$olcut < ?", $d->anlar());
        }
        if ($platform !== '') {
            $l->kosul('k.platform = ?', [$platform]);
        }
        if ($uye !== '') {
            $l->kosul('k.uye_id IS ' . ($uye === '1' ? 'NOT NULL' : 'NULL'));
        }
        $sec = 'k.*';
        if (Liste::csvMi()) {
            $l->csv('kurulumlar', $sec, 'kurulumlar k', '', "k.$olcut DESC", ['Kurulum', 'Platform', 'İşletim sistemi', 'Cihaz türü', 'Sürüm', 'İlk açılış', 'Son görülme', 'Açılış', 'Oyun', 'Oyun saniyesi', 'Üyelik'], static fn (array $r): array => [
                strtoupper(bin2hex(substr($r['uuid'], 0, 3))), Gorunum::platform($r['platform']), $r['isletim'], $r['model_turu'], $r['surum'], Zaman::goster($r['ilk']), Zaman::goster($r['son']), $r['acilis'], $r['oyun'], $r['saniye'], $r['uye_id'] !== null ? 'Üye' : 'Üyesiz',
            ]);
        }
        $n = [Gorunum::class, 'n'];
        $h = Liste::suzgec('/kurulumlar', $d, [
            Form::metin('Kısa kod', 'kod', $kod, 'maxlength="36" autocapitalize="characters" spellcheck="false"'),
            Form::secim('Tarih', 'olcut', ['son' => 'Son görülme', 'ilk' => 'İlk açılış'], $olcut),
            Form::secim('Platform', 'platform', ['' => 'Hepsi', 'android' => 'Android', 'ios' => 'iOS', 'web' => 'Web'], $platform),
            Form::secim('Üyelik', 'uye', ['' => 'Hepsi', '1' => 'Üye', '0' => 'Üyesiz'], $uye),
        ]) . '<p class="soluk">Kurulum, uygulamanın kendi ürettiği rastgele numaradır. Uygulama silinip yeniden yüklenince yeni kurulum sayılır.</p>'
            . $l->html($sec, 'kurulumlar k', '', "k.$olcut DESC", ['Kurulum', 'Cihaz', 'Sürüm', 'İlk açılış', 'Son görülme', '#Açılış', '#Oyun', '#Oyun süresi', 'Üyelik'], static fn (array $r): array => [
                Gorunum::kurulum($r['id'], $r['uuid']), Gorunum::cihaz($r), Gorunum::e($r['surum']), Zaman::goster($r['ilk']), Zaman::goster($r['son']),
                $n($r['acilis']), $n($r['oyun']), Gorunum::sure($r['saniye']), Gorunum::uyelik($r['uye_id'] !== null, $r['uye_id']),
            ], 'Bu süzgeçle kurulum yok.');
        Gorunum::sayfa('kurulumlar', 'Kurulumlar', $h, $d->sekmeler('/kurulumlar', array_filter(['platform' => $platform, 'uye' => $uye, 'olcut' => $olcut], 'strlen')));
    }

    public static function ayrinti(int $id): bool
    {
        $k = Vt::satir('SELECT k.*, u.eposta FROM kurulumlar k LEFT JOIN uyeler u ON u.id = k.uye_id WHERE k.id = ?', [$id]);
        if ($k === null) {
            return false;
        }
        $kod = strtoupper(bin2hex(substr($k['uuid'], 0, 3)));
        $h = Gorunum::bilgi([
            'Cihaz' => Gorunum::cihaz($k), 'Uygulama sürümü' => Gorunum::e($k['surum']),
            'İlk açılış' => Zaman::goster($k['ilk']), 'Son görülme' => Zaman::goster($k['son']), 'Açılış' => Gorunum::n($k['acilis']), 'Oynanan oyun' => Gorunum::n($k['oyun']), 'Oyun süresi' => Gorunum::sure($k['saniye']),
            'Üye' => $k['uye_id'] === null ? 'Bağlı üye yok' : '<a href="' . Panel::KOK . '/uyeler/' . (int) $k['uye_id'] . '">' . Gorunum::e($k['eposta']) . '</a>',
        ]);
        $baglar = Vt::hepsi('SELECT b.uye_id, b.baslangic, b.bitis, u.eposta FROM kurulum_uye b JOIN uyeler u ON u.id = b.uye_id WHERE b.kurulum_id = ? ORDER BY b.baslangic DESC LIMIT 20', [$id]);
        if ($baglar !== []) {
            $h .= Gorunum::bolum('Üye girişleri', Gorunum::tablo(['Üye', 'Başlangıç', 'Bitiş'], array_map(static fn (array $b): array => [
                '<a href="' . Panel::KOK . '/uyeler/' . (int) $b['uye_id'] . '">' . Gorunum::e($b['eposta']) . '</a>', Zaman::goster($b['baslangic']), $b['bitis'] === null ? 'Sürüyor' : Zaman::goster($b['bitis']),
            ], $baglar)));
        }
        $h .= Gorunum::bolum('Zaman çizelgesi', self::cizelge('kurulum_id', $id), '<span class="soluk">Son 200 olay</span>')
            . '<p class="soluk">Tam numara: <code>' . implode('-', [bin2hex(substr($k['uuid'], 0, 4)), bin2hex(substr($k['uuid'], 4, 2)), bin2hex(substr($k['uuid'], 6, 2)), bin2hex(substr($k['uuid'], 8, 2)), bin2hex(substr($k['uuid'], 10))]) . '</code></p>'
            . Form::onayli('Kurulumu sil', "/kurulumlar/$id/sil", '<p>Kurulum ve bütün kullanım kayıtları silinir. Günlük toplamlar değişmez. Uygulama yeniden açılırsa yeni numarayla kaydolur.</p>', 'Kalıcı olarak sil');
        Gorunum::sayfa('kurulumlar', "Kurulum $kod", $h, '<a class="dugme sade" href="' . Panel::KOK . '/kurulumlar">Bütün kurulumlar</a>');
        return true;
    }

    /** Gün gün olay listesi; $sutun: kurulum_id ya da uye_id */
    public static function cizelge(string $sutun, int $id): string
    {
        $r = Vt::hepsi("SELECT tur, zaman, gun, uye, ada, oyun, yildiz, dogru, yanlis, soru, saniye, sinif, deger FROM olaylar WHERE $sutun = ? ORDER BY zaman DESC, id DESC LIMIT 200", [$id]);
        if ($r === []) {
            return Gorunum::bos('Kullanım kaydı yok. Kayıtlar kapatılmış ya da saklama süresi dolmuş olabilir.');
        }
        $h = '';
        $gun = '';
        foreach ($r as $o) {
            if ($o['gun'] !== $gun) {
                $h .= ($gun !== '' ? '</ol>' : '') . '<h3>' . Zaman::kisaGun($gun = $o['gun']) . '</h3><ol class="cizelge">';
            }
            $h .= '<li class="' . $o['tur'] . '"><time>' . Zaman::goster($o['zaman'], 'H:i') . '</time><div>' . self::olay($o) . '</div>' . ($o['uye'] ? Gorunum::rozet('Üye', 'uye') : '') . '</li>';
        }
        return $h . '</ol>';
    }

    /** @param array<string,mixed> $o */
    private static function olay(array $o): string
    {
        $oyun = static fn (): string => Gorunum::e(Mufredat::oyun($o['oyun'])) . ', ' . Oyunlar::ada((string) $o['ada']);
        $d = (string) $o['deger'];
        return match ($o['tur']) {
            'acilis' => '<b>Uygulama açıldı</b> ' . ($d === 'bildirim' ? 'bildirimden' : 'simgeden'),
            'oturum' => 'Oturum kapandı, ' . Gorunum::sure($o['saniye']),
            'oyun_basladi' => 'Oyun başladı: ' . $oyun(),
            'oyun_bitti' => '<b>Oyun bitti:</b> ' . $oyun() . ' ' . Gorunum::yildiz($o['yildiz']) . ' ' . (int) $o['dogru'] . ' doğru, ' . (int) $o['yanlis'] . ' yanlış, ' . Gorunum::sure($o['saniye']),
            'oyun_birakildi' => '<b>Oyun bırakıldı:</b> ' . $oyun() . ', ' . (int) $o['soru'] . '. soruda, ' . Gorunum::sure($o['saniye']),
            'profil_eklendi' => 'Profil eklendi: ' . (int) $o['sinif'] . '. sınıf, ' . Gorunum::e(Mufredat::KARAKTERLER[$d] ?? $d),
            'bildirim_izni' => 'Bildirim izni: ' . Gorunum::e(Bildirimler::IZIN[$d] ?? $d),
            'bildirim_acildi' => 'Bildirime dokunuldu: <code>' . Gorunum::e($d) . '</code>',
            'sayfa' => 'Ekran açıldı: ' . Gorunum::e(['harita' => 'Harita', 'cikartmalar' => 'Çıkartmalar', 'dolap' => 'Dolap', 'ebeveyn' => 'Ebeveyn bölümü'][$d] ?? $d),
            default => Gorunum::e($o['tur']),
        };
    }

    public static function yap(?int $id, string $islem): ?bool
    {
        $uuid = $id === null || $islem !== 'sil' ? null : Vt::deger('SELECT uuid FROM kurulumlar WHERE id = ?', [$id]);
        if ($uuid === null) {
            return false;
        }
        Silme::kurulum($id);
        Oturum::gunluge('kurulum.sil', strtoupper(bin2hex(substr($uuid, 0, 3))));
        Panel::git('/kurulumlar?m=kurulum-silindi');
        return null;
    }
}
