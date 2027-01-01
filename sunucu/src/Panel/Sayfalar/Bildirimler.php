<?php
declare(strict_types=1);

namespace Matematik\Panel\Sayfalar;

use Matematik\Cekirdek\Vt;
use Matematik\Hizmet\Ayarlar;
use Matematik\Panel\Donem;
use Matematik\Panel\Form;
use Matematik\Panel\Gorunum;
use Matematik\Panel\Oturum;
use Matematik\Panel\Panel;

final class Bildirimler
{
    public const DILIM = ['sabah' => 'Sabah', 'ogleden_sonra' => 'Öğleden sonra', 'aksam' => 'Akşam', 'herhangi' => 'Herhangi bir saat'];
    public const IZIN = ['verildi' => 'Verildi', 'acik' => 'Verildi', 'gecici' => 'Sessiz verildi', 'reddedildi' => 'Reddedildi', 'kapatildi' => 'Ebeveyn kapattı', 'kapali' => 'Kapalı', 'sorulmadi' => 'Sorulmadı', 'belirsiz' => 'Bilinmiyor'];

    /** Uygulama ancak bu kadar açık metin (ve aralarında bu kadar bulmaca) varsa yalnızca bu listeyi kullanır (app: Kalip.birlestir) */
    private const EN_AZ = 30;
    private const EN_AZ_BULMACA = 8;

    public static function goster(string $hata = ''): void
    {
        $d = new Donem(30);
        $etkin = (bool) Ayarlar::al('bildirim_etkin');
        $acan = array_column(Vt::hepsi("SELECT deger, SUM(sayi) n FROM gunluk_sayac WHERE tur = 'bildirim' AND gun BETWEEN ? AND ? GROUP BY deger", [$d->bas, $d->son]), 'n', 'deger');
        $r = Vt::hepsi('SELECT * FROM bildirim_kaliplari ORDER BY sira, kod');
        $acik = count(array_filter($r, static fn (array $k): bool => (bool) $k['etkin']));
        $bulmaca = count(array_filter($r, static fn (array $k): bool => $k['etkin'] && str_contains($k['baslik'] . $k['metin'], '{a}')));
        $az = $etkin && ($acik < self::EN_AZ || $bulmaca < self::EN_AZ_BULMACA)
            ? '<p class="bildiri kotu">En az ' . self::EN_AZ . ' metin ve ' . self::EN_AZ_BULMACA . ' bulmaca açık kalmalı (şu an ' . $acik . ' ve ' . $bulmaca . '). Daha azında uygulama kendi içindeki metinleri de kullanır; kapattıklarınız geri gelebilir.</p>' : '';
        $h = $az . ($hata !== '' ? '<p class="bildiri kotu" role="alert">' . Gorunum::e($hata) . '</p>' : '')
            . '<div class="iki">' . Gorunum::bolum('Hatırlatmalar', '<p>' . ($etkin ? 'Açık. Uygulama ' . $acik . ' metinden seçip günün saatlerine dağıtır; saatleri ve günlük sayıyı ebeveyn belirler.' : 'Kapalı. Uygulama sunucudan yeni metin almaz ve hatırlatma planlamaz.') . '</p><p class="soluk">Değişiklik, uygulama bir sonraki açılışında internete bağlanınca geçerli olur. Hatırlatmayı cihaz gönderir; kaçının gönderildiği değil, kaçına dokunulduğu bilinir.</p>'
                . Form::post('/bildirimler/' . ($etkin ? 'durdur' : 'baslat'), '', $etkin ? 'Bütün hatırlatmaları durdur' : 'Hatırlatmaları aç', $etkin ? 'sade' : ''))
            . Gorunum::bolum('Bildirim izni', Ozet::sayac($d, 'izin', static fn (string $x): string => self::IZIN[$x] ?? Gorunum::e($x), 'Bu dönemde izin yanıtı gelmedi.'), '<span class="soluk">' . $d->metin() . '</span>') . '</div>';
        foreach (self::DILIM as $dilim => $ad) {
            $k = '';
            foreach ($r as $x) {
                if ($x['dilim'] === $dilim) {
                    $n = (int) ($acan[$x['kod']] ?? 0);
                    $k .= '<details class="kalip' . ($x['etkin'] ? '' : ' kapali') . '"><summary><span class="on"><img src="/assets/simge-192.png" width="36" height="36" alt=""><span><b>' . Gorunum::e($x['baslik']) . '</b>' . Gorunum::e($x['metin']) . '</span></span>'
                        . '<span class="sayi">' . ($x['etkin'] ? '' : Gorunum::rozet('Kapalı') . ' ') . '<b>' . Gorunum::n($n) . '</b> dokunma</span></summary>' . self::form('/bildirimler/' . $x['kod'] . '/kaydet', $x)
                        . Form::onayli('Sil', '/bildirimler/' . $x['kod'] . '/sil', '<p>Metin kalıcı olarak silinir. Yalnızca durdurmak istiyorsanız “Kullanılsın” işaretini kaldırın.</p>', 'Kalıcı olarak sil') . '</details>';
                }
            }
            $h .= $k === '' ? '' : Gorunum::bolum($ad, $k);
        }
        $h .= Gorunum::bolum('Yeni metin', self::form('/bildirimler/yeni/ekle', ['kod' => '', 'baslik' => Panel::alan('baslik'), 'metin' => Panel::alan('metin'), 'dilim' => 'herhangi', 'etkin' => 1, 'sira' => 100]));
        Gorunum::sayfa('bildirimler', 'Bildirimler', $h, $d->sekmeler('/bildirimler'), $hata === '' ? 200 : 400);
    }

    /** @param array<string,mixed> $k */
    private static function form(string $adres, array $k): string
    {
        return Form::post($adres, ($k['kod'] === '' ? Form::metin('Kod', 'kod', '', 'required pattern="[a-z0-9]{1,20}([_\-][a-z0-9]{1,16}){0,4}" maxlength="40" autocapitalize="none"', 'Yalnızca istatistikte kullanılır: küçük harf, rakam, alt çizgi. Sonradan değişmez.') : '')
            . Form::metin('Başlık', 'baslik', (string) $k['baslik'], 'required maxlength="60"') . Form::uzun('Metin', 'metin', (string) $k['metin'], 2, 'required maxlength="160"', 'Çocuğun adı kullanılamaz: kilit ekranında herkes görür. {ada} sıradaki adanın, {kalan} çıkartma sayfasındaki boş yerin yerine geçer; {a} ve {b} bulmacanın sayılarıdır.')
            . '<div class="yanyana">' . Form::secim('Zaman', 'dilim', self::DILIM, (string) $k['dilim']) . Form::metin('Sıra', 'sira', (string) $k['sira'], 'required min="0" max="9999"', '', 'number') . '</div>'
            . Form::kutu('Kullanılsın', 'etkin', (bool) $k['etkin']), $k['kod'] === '' ? 'Ekle' : 'Kaydet');
    }

    /** Uygulamanın dolduramayacağı metni göndermeden yakalar; uygunsa boş döner */
    private static function yerTutucu(string $kod, string $metin): string
    {
        preg_match_all('/\{([^}]*)\}/', $metin, $m);
        if (strpbrk((string) preg_replace('/\{[^}]*\}/', '', $metin), '{}') !== false || array_diff($m[1], ['a', 'b', 'ada', 'kalan']) !== []) {
            return 'Yalnızca {ada}, {kalan}, {a} ve {b} kullanılabilir: çocuğun adı hatırlatmaya konmaz.';
        }
        $sayi = array_intersect(['a', 'b'], $m[1]);
        if ($sayi === []) {
            return '';
        }
        // Bulmacanın işlemini (+ - x) uygulama bilir; yeni kodla bulmaca kurulamaz
        $hazir = array_column(json_decode((string) file_get_contents(MM_KOK . '/database/bildirimler.json'), true) ?: [], 'metin', 'kod');
        return count($sayi) === 2 && str_contains($hazir[$kod] ?? '', '{a}') ? '' : '{a} ve {b} yalnızca hazır bulmaca metinlerinde, ikisi birlikte kullanılabilir.';
    }

    /** Kalıp kodu sayı değil metindir: adresten okunur */
    public static function yap(?int $id, string $islem): ?bool
    {
        if ($islem === 'durdur' || $islem === 'baslat') {
            Ayarlar::koy('bildirim_etkin', $islem === 'baslat');
            Oturum::gunluge("bildirim.$islem");
            Panel::git('/bildirimler?m=kaydedildi');
            return null;
        }
        $parca = explode('/', trim((string) parse_url((string) $_SERVER['REQUEST_URI'], PHP_URL_PATH), '/'));
        $kod = $islem === 'ekle' ? Panel::alan('kod') : (string) ($parca[2] ?? '');
        if ($islem === 'sil') {
            if (Vt::calistir('DELETE FROM bildirim_kaliplari WHERE kod = ?', [$kod])->rowCount() === 0) {
                return false;
            }
            Oturum::gunluge('bildirim.sil', $kod);
            Panel::git('/bildirimler?m=silindi');
            return null;
        }
        if (!in_array($islem, ['ekle', 'kaydet'], true)) {
            return false;
        }
        $v = ['baslik' => Panel::alan('baslik'), 'metin' => preg_replace('/\s+/u', ' ', Panel::alan('metin')) ?? '', 'dilim' => Panel::alan('dilim'), 'etkin' => Panel::alan('etkin') === '' ? 0 : 1, 'sira' => max(0, min(9999, (int) Panel::alan('sira')))];
        $hata = match (true) {
            preg_match('/^[a-z0-9]{1,20}([_-][a-z0-9]{1,16}){0,4}$/D', $kod) !== 1 || strlen($kod) > 40 => 'Kod yalnızca küçük harf, rakam ve alt çizgiden oluşmalı.',
            $v['baslik'] === '' || mb_strlen($v['baslik']) > 60 => 'Başlık 1-60 karakter olmalı.',
            $v['metin'] === '' || mb_strlen($v['metin']) > 160 => 'Metin 1-160 karakter olmalı.',
            preg_match('~https?:|www\.~i', $v['baslik'] . ' ' . $v['metin']) === 1 => 'Çocuğa giden metinde bağlantı olamaz.',
            ($yer = self::yerTutucu($kod, $v['baslik'] . ' ' . $v['metin'])) !== '' => $yer,
            !isset(self::DILIM[$v['dilim']]) => 'Zaman seçin.',
            default => '',
        };
        if ($hata === '' && $islem === 'ekle' && Vt::deger('SELECT 1 FROM bildirim_kaliplari WHERE kod = ?', [$kod]) !== null) {
            $hata = 'Bu kod zaten var.';
        }
        if ($hata !== '') {
            self::goster($hata);
            return null;
        }
        if ($islem === 'ekle') {
            Vt::ekle('bildirim_kaliplari', ['kod' => $kod] + $v);
        } elseif (Vt::deger('SELECT 1 FROM bildirim_kaliplari WHERE kod = ?', [$kod]) === null) {
            return false;
        } else {
            Vt::calistir('UPDATE bildirim_kaliplari SET baslik = ?, metin = ?, dilim = ?, etkin = ?, sira = ? WHERE kod = ?', [...array_values($v), $kod]);
        }
        Oturum::gunluge("bildirim.$islem", $kod, $v['baslik'] . ' / ' . $v['metin']);
        Panel::git('/bildirimler?m=' . ($islem === 'ekle' ? 'eklendi' : 'kaydedildi'));
        return null;
    }
}
