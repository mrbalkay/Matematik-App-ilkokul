<?php
declare(strict_types=1);

namespace Matematik\Panel\Sayfalar;

use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;
use Matematik\Hizmet\Uyelik;
use Matematik\Panel\Form;
use Matematik\Panel\Gorunum;
use Matematik\Panel\Oturum;
use Matematik\Panel\Panel;

final class Kodlar
{
    public static function goster(): void
    {
        $h = self::yeniler() . Gorunum::bolum('Yeni hediye kodu', Form::post('/kodlar/ekle', '<div class="suzgec">' . Form::metin('Pro süresi (gün)', 'gun', '365', 'required min="1" max="3650"', '', 'number')
            . Form::metin('Her kodu kaç kişi kullanabilir', 'hak', '1', 'required min="1" max="100000"', '', 'number') . Form::metin('Kaç kod', 'adet', '1', 'required min="1" max="200"', '', 'number')
            . Form::metin('Son kullanma', 'son_tarih', '', 'min="' . Zaman::gun() . '"', '', 'date') . Form::metin('Not', 'aciklama', '', 'maxlength="120" placeholder="Ör. okul tanıtımı"') . '</div>', 'Kod oluştur'));
        $r = Vt::hepsi('SELECT * FROM uyelik_kodlari ORDER BY id DESC LIMIT 1000');
        $h .= Gorunum::bolum('Kodlar', $r === [] ? Gorunum::bos('Henüz kod yok. Oluşturduğunuz kodu ebeveyn, uygulamanın ebeveyn bölümüne yazar.') : Gorunum::tablo(['Kod', '#Gün', '#Kullanım', 'Son kullanma', 'Not', 'Durum', ''], array_map(static fn (array $k): array => [
            '<a class="kod" href="' . Panel::KOK . '/kodlar/' . $k['id'] . '">' . Uyelik::kodGoster($k['kod']) . '</a>', (string) $k['gun'], $k['kullanilan'] . ' / ' . $k['hak'], self::sonTarih($k), Gorunum::e($k['aciklama']), self::durum($k), self::dugme($k),
        ], $r)));
        Gorunum::sayfa('kodlar', 'Hediye Pro kodları', $h);
    }

    /** Kodun ayrıntısı: gönderilecek mesaj ve kimlerin kullandığı */
    public static function ayrinti(int $id): bool
    {
        $k = Vt::satir('SELECT * FROM uyelik_kodlari WHERE id = ?', [$id]);
        if ($k === null) {
            return false;
        }
        $h = Gorunum::bilgi(['Durum' => self::durum($k), 'Pro süresi' => $k['gun'] . ' gün', 'Kullanım' => $k['kullanilan'] . ' / ' . $k['hak'], 'Son kullanma' => self::sonTarih($k),
            'Oluşturma' => Zaman::goster($k['olusturma']), 'Not' => $k['aciklama'] === '' ? 'Yok' : Gorunum::e($k['aciklama'])])
            . Gorunum::bolum('Gönderilecek mesaj', Form::uzun('Kopyalayıp ebeveyne gönderin', 'mesaj', self::mesaj($k), 6, 'readonly') . '<div class="islemler">' . self::dugme($k) . '</div>');
        $r = Vt::hepsi('SELECT u.id, u.eposta, u.pro_bitis, x.zaman FROM kod_kullanimlari x JOIN uyeler u ON u.id = x.uye_id WHERE x.kod_id = ? ORDER BY x.zaman DESC LIMIT 1000', [$id]);
        $h .= Gorunum::bolum('Kullananlar', $r === [] ? Gorunum::bos('Bu kodu henüz kimse kullanmadı ya da kullanan hesabını sildi.') : Gorunum::tablo(['Üye', 'Kullandığı zaman', 'Pro bitişi'], array_map(static fn (array $u): array => [
            '<a href="' . Panel::KOK . '/uyeler/' . $u['id'] . '">' . Gorunum::e($u['eposta']) . '</a>', Zaman::goster($u['zaman']), $u['pro_bitis'] === null ? 'Sonlandırıldı' : Zaman::goster($u['pro_bitis'], 'd.m.Y'),
        ], $r)));
        Gorunum::sayfa('kodlar', Uyelik::kodGoster($k['kod']), $h, '<a class="dugme sade" href="' . Panel::KOK . '/kodlar">Bütün kodlar</a>');
        return true;
    }

    /** Az önce oluşturulanlar: toplu kopyalamak için alt alta */
    private static function yeniler(): string
    {
        $ilk = Panel::suz('m', ['eklendi']) === '' || !is_string($_GET['ilk'] ?? null) || !ctype_digit($_GET['ilk']) ? 0 : (int) $_GET['ilk'];
        $r = $ilk === 0 ? [] : Vt::hepsi('SELECT * FROM uyelik_kodlari WHERE id >= ? ORDER BY id LIMIT 200', [$ilk]);
        if ($r === []) {
            return '';
        }
        return Gorunum::bolum('Yeni kodlarınız hazır', count($r) === 1
            ? Form::uzun('Kopyalayıp ebeveyne gönderin', 'yeni', self::mesaj($r[0]), 6, 'readonly')
            : Form::uzun('Kodlar', 'yeni', implode("\n", array_map(static fn (array $k): string => Uyelik::kodGoster($k['kod']), $r)), min(12, count($r)), 'readonly', 'Gönderilecek hazır mesaj için aşağıdaki listeden koda dokunun.'));
    }

    /** @param array<string,mixed> $k */
    private static function mesaj(array $k): string
    {
        return "Matematik Maceram’da {$k['gun']} günlük Pro hediyeniz var!\n\nKodunuz: " . Uyelik::kodGoster($k['kod']) . "\n\nUygulamada Ebeveyn bölümünü açın, “Hediye kodu gir”e dokunup kodu yazın."
            . ($k['son_tarih'] === null ? '' : ' Kodu en geç ' . self::sonTarih($k) . ' günü kullanın.');
    }

    /** Veritabanında ertesi günün başı durur; son geçerli gün gösterilir @param array<string,mixed> $k */
    private static function sonTarih(array $k): string
    {
        return $k['son_tarih'] === null ? 'Yok' : Zaman::goster(date('Y-m-d H:i:s', strtotime($k['son_tarih']) - 1), 'd.m.Y');
    }

    /** @param array<string,mixed> $k */
    private static function durum(array $k): string
    {
        return match (true) {
            (bool) $k['devre_disi'] => Gorunum::rozet('Kapalı', 'kotu'),
            $k['son_tarih'] !== null && $k['son_tarih'] < Zaman::utc() => Gorunum::rozet('Süresi doldu'),
            $k['kullanilan'] >= $k['hak'] => Gorunum::rozet('Tükendi'),
            default => Gorunum::rozet('Geçerli', 'iyi'),
        };
    }

    /** @param array<string,mixed> $k */
    private static function dugme(array $k): string
    {
        return Form::post('/kodlar/' . $k['id'] . ($k['devre_disi'] ? '/ac' : '/kapat'), '', $k['devre_disi'] ? 'Aç' : 'Kapat', 'sade kucuk');
    }

    public static function yap(?int $id, string $islem): ?bool
    {
        if ($id === null && $islem === 'ekle') {
            $gun = (int) Panel::alan('gun');
            $hak = (int) Panel::alan('hak');
            $adet = (int) Panel::alan('adet');
            $son = Panel::alan('son_tarih');
            if ($gun < 1 || $gun > 3650 || $hak < 1 || $hak > 100000 || $adet < 1 || $adet > 200 || ($son !== '' && (preg_match('/^\d{4}-\d\d-\d\d$/D', $son) !== 1 || $son < Zaman::gun()))) {
                Gorunum::mesaj('Kod oluşturulamadı', 'Gün 1-3650, kullanım 1-100.000, adet 1-200 arasında olmalı; son kullanma bugünden önce olamaz.', 400);
                return null;
            }
            $ilk = 0;
            for ($i = 0; $i < $adet; $i++) {
                // Seçilen günün sonuna kadar geçerli
                $id = Vt::ekle('uyelik_kodlari', ['kod' => Uyelik::kodUret(), 'gun' => $gun, 'hak' => $hak, 'son_tarih' => $son === '' ? null : Zaman::gunBasi(Zaman::gunEkle($son, 1)), 'aciklama' => mb_substr(Panel::alan('aciklama'), 0, 120)]);
                $ilk = $ilk ?: $id;
            }
            Oturum::gunluge('kod.ekle', "$adet kod", "$gun gün, $hak kullanım");
            Panel::git("/kodlar?m=eklendi&ilk=$ilk");
            return null;
        }
        $kod = $id === null || !in_array($islem, ['ac', 'kapat'], true) ? null : Vt::deger('SELECT kod FROM uyelik_kodlari WHERE id = ?', [$id]);
        if ($kod === null) {
            return false;
        }
        Vt::calistir('UPDATE uyelik_kodlari SET devre_disi = ? WHERE id = ?', [$islem === 'kapat' ? 1 : 0, $id]);
        Oturum::gunluge("kod.$islem", Uyelik::kodGoster((string) $kod));
        Panel::git('/kodlar?m=' . ($islem === 'kapat' ? 'kod-kapandi' : 'kod-acildi'));
        return null;
    }
}
