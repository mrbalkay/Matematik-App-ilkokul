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
        $h = Gorunum::bolum('Yeni kod', Form::post('/kodlar/ekle', '<div class="suzgec">' . Form::metin('Pro süresi (gün)', 'gun', '365', 'required min="1" max="3650"', '', 'number')
            . Form::metin('Her kodu kaç kişi kullanabilir', 'hak', '1', 'required min="1" max="100000"', '', 'number') . Form::metin('Kaç kod', 'adet', '1', 'required min="1" max="200"', '', 'number')
            . Form::metin('Son kullanma', 'son_tarih', '', 'min="' . Zaman::gun() . '"', '', 'date') . Form::metin('Not', 'aciklama', '', 'maxlength="120" placeholder="Ör. okul tanıtımı"') . '</div>', 'Kod oluştur'));
        $r = Vt::hepsi('SELECT * FROM uyelik_kodlari ORDER BY id DESC LIMIT 1000');
        $simdi = Zaman::utc();
        $h .= Gorunum::bolum('Kodlar', $r === [] ? Gorunum::bos('Henüz kod yok. Oluşturduğunuz kodu ebeveyn uygulamada ebeveyn bölümüne yazar.') : Gorunum::tablo(['Kod', '#Gün', '#Kullanım', 'Son kullanma', 'Not', 'Durum', ''], array_map(static function (array $k) use ($simdi): array {
            $durum = match (true) {
                (bool) $k['devre_disi'] => Gorunum::rozet('Kapalı', 'kotu'),
                $k['son_tarih'] !== null && $k['son_tarih'] < $simdi => Gorunum::rozet('Süresi doldu'),
                $k['kullanilan'] >= $k['hak'] => Gorunum::rozet('Tükendi'),
                default => Gorunum::rozet('Geçerli', 'iyi'),
            };
            return ['<code class="secilir">' . Uyelik::kodGoster($k['kod']) . '</code>', (string) $k['gun'], $k['kullanilan'] . ' / ' . $k['hak'], $k['son_tarih'] === null ? 'Yok' : Zaman::goster($k['son_tarih'], 'd.m.Y'), Gorunum::e($k['aciklama']), $durum,
                Form::post('/kodlar/' . $k['id'] . ($k['devre_disi'] ? '/ac' : '/kapat'), '', $k['devre_disi'] ? 'Aç' : 'Kapat', 'sade kucuk')];
        }, $r)));
        Gorunum::sayfa('kodlar', 'Üyelik kodları', $h);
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
            for ($i = 0; $i < $adet; $i++) {
                // Seçilen günün sonuna kadar geçerli
                Vt::ekle('uyelik_kodlari', ['kod' => Uyelik::kodUret(), 'gun' => $gun, 'hak' => $hak, 'son_tarih' => $son === '' ? null : Zaman::gunBasi(Zaman::gunEkle($son, 1)), 'aciklama' => mb_substr(Panel::alan('aciklama'), 0, 120)]);
            }
            Oturum::gunluge('kod.ekle', "$adet kod", "$gun gün, $hak kullanım");
            Panel::git('/kodlar?m=eklendi');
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
