<?php
declare(strict_types=1);

namespace Matematik\Panel\Sayfalar;

use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;
use Matematik\Hizmet\Silme;
use Matematik\Hizmet\Uyelik;
use Matematik\Panel\Donem;
use Matematik\Panel\Form;
use Matematik\Panel\Gorunum;
use Matematik\Panel\Liste;
use Matematik\Panel\Oturum;
use Matematik\Panel\Panel;

final class Uyeler
{
    private const KAYNAK = ['kod' => 'hediye koduyla', 'yonetici' => 'yönetici verdi', 'apple' => 'App Store', 'google' => 'Google Play'];

    public static function goster(): void
    {
        $q = mb_substr(trim(is_string($_GET['q'] ?? null) ? $_GET['q'] : ''), 0, 100);
        $durum = Panel::suz('durum', ['pro', 'ucretsiz', 'askida', 'dogrulanmamis']);
        // Üyelik tarihi süzgeci; seçilmezse bütün üyeler
        $d = Donem::secili();
        $l = new Liste('/uyeler', ['q' => $q, 'durum' => $durum] + ($d?->parametre() ?? []));
        if ($d !== null) {
            $l->kosul('u.olusturma >= ? AND u.olusturma < ?', $d->anlar());
        }
        if ($q !== '') {
            $l->kosul('u.eposta LIKE ?', ['%' . addcslashes($q, '%_\\') . '%']);
        }
        if ($durum !== '') {
            $l->kosul(['pro' => 'u.pro_bitis > UTC_TIMESTAMP()', 'ucretsiz' => '(u.pro_bitis IS NULL OR u.pro_bitis <= UTC_TIMESTAMP())', 'askida' => 'u.askida = 1', 'dogrulanmamis' => 'u.dogrulandi IS NULL'][$durum]);
        }
        $sec = 'u.*, (SELECT COUNT(*) FROM kurulumlar k WHERE k.uye_id = u.id) cihaz, (SELECT MAX(k.son) FROM kurulumlar k WHERE k.uye_id = u.id) gorulme';
        if (Liste::csvMi()) {
            $l->csv('uyeler', $sec, 'uyeler u', '', 'u.id DESC', ['E-posta', 'Üyelik tarihi', 'Doğrulandı', 'Pro bitişi', 'Askıda', 'Bağlı cihaz', 'Son görülme'], static fn (array $r): array => [
                $r['eposta'], Zaman::goster($r['olusturma']), $r['dogrulandi'] !== null ? 'Evet' : 'Hayır', $r['pro_bitis'] === null ? '' : Zaman::goster($r['pro_bitis']), $r['askida'] ? 'Evet' : 'Hayır', $r['cihaz'], $r['gorulme'] === null ? '' : Zaman::goster($r['gorulme']),
            ]);
        }
        $h = '<form class="suzgec" method="get" action="' . Panel::KOK . '/uyeler">' . Form::metin('E-posta', 'q', $q, 'placeholder="Adresin bir bölümü"', '', 'search')
            . Form::secim('Durum', 'durum', ['' => 'Hepsi', 'pro' => 'Pro', 'ucretsiz' => 'Ücretsiz', 'askida' => 'Askıda', 'dogrulanmamis' => 'E-postası doğrulanmamış'], $durum)
            . Form::metin('Üyelik başlangıcı', 'bas', $d?->bas ?? '', '', '', 'date') . Form::metin('Üyelik bitişi', 'son', $d?->son ?? '', '', '', 'date') . '<button class="dugme" type="submit">Süz</button></form>'
            . $l->html($sec, 'uyeler u', '', 'u.id DESC', ['E-posta', 'Plan', 'Üyelik tarihi', '#Bağlı cihaz', 'Son görülme'], static fn (array $r): array => [
                '<a href="' . Panel::KOK . '/uyeler/' . (int) $r['id'] . '">' . Gorunum::e($r['eposta']) . '</a>' . ($r['askida'] ? ' ' . Gorunum::rozet('Askıda', 'kotu') : '') . ($r['dogrulandi'] === null ? ' ' . Gorunum::rozet('Doğrulanmadı', 'orta') : ''),
                self::plan($r), Zaman::goster($r['olusturma']), Gorunum::n($r['cihaz']), Zaman::goster($r['gorulme']),
            ], $q !== '' || $durum !== '' || $d !== null ? 'Bu süzgece uyan üye yok.' : 'Henüz üye yok. Ebeveynler uygulamanın ebeveyn bölümünden hesap açınca burada görünür.');
        Gorunum::sayfa('uyeler', 'Üyeler', $h);
    }

    /** @param array<string,mixed> $u */
    private static function plan(array $u): string
    {
        return $u['pro_bitis'] !== null && $u['pro_bitis'] > Zaman::utc() ? Gorunum::rozet('Pro', 'pro') . ' <small>' . Zaman::goster($u['pro_bitis'], 'd.m.Y') . '</small>' : 'Ücretsiz';
    }

    public static function ayrinti(int $id): bool
    {
        $u = Vt::satir('SELECT * FROM uyeler WHERE id = ?', [$id]);
        if ($u === null) {
            return false;
        }
        $pro = $u['pro_bitis'] !== null && $u['pro_bitis'] > Zaman::utc();
        $yedek = Vt::satir('SELECT surum, guncelleme, LENGTH(kutu) boyut FROM yedekler WHERE uye_id = ?', [$id]);
        $oyun = Vt::satir('SELECT COUNT(*) n, COALESCE(SUM(saniye), 0) s FROM olaylar WHERE uye_id = ? AND liste = 2', [$id]);
        $h = ($u['askida'] ? '<p class="bildiri kotu">Bu üye askıda: giriş yapamaz, yedeğine erişemez. Oyunlar cihazda çalışmaya devam eder.</p>' : '') . Gorunum::bilgi([
            'Plan' => self::plan($u) . ($pro ? ' <small>' . (self::KAYNAK[$u['pro_kaynak']] ?? '') . '</small>' : ''), 'E-posta' => $u['dogrulandi'] !== null ? 'Doğrulandı, ' . Zaman::goster($u['dogrulandi'], 'd.m.Y') : 'Doğrulanmadı',
            'Üyelik tarihi' => Zaman::goster($u['olusturma']), 'Son giriş' => Zaman::goster($u['son_giris']), 'Açık oturum' => Gorunum::n(Vt::deger('SELECT COUNT(*) FROM uye_oturumlari WHERE uye_id = ? AND bitis > UTC_TIMESTAMP()', [$id])),
            'Girişliyken oynanan' => Gorunum::n($oyun['n']) . ' oyun, ' . Gorunum::sure($oyun['s']), 'Onayladığı metin' => Gorunum::e($u['metin_surumu']) . ', ' . Zaman::goster($u['onay'], 'd.m.Y'),
            'İlerleme yedeği' => $yedek === null ? 'Yok' : Zaman::goster($yedek['guncelleme']) . ' <small>' . $yedek['surum'] . '. sürüm, ' . Gorunum::n(ceil($yedek['boyut'] / 1024)) . ' KB; içeriği şifreli, burada açılmaz</small>',
        ]);
        $h .= Gorunum::bolum('Pro üyelik', '<div class="yanyana">' . Form::post("/uyeler/$id/pro", Form::metin($pro ? 'Süreyi uzat (gün)' : 'Pro ver (gün)', 'gun', '365', 'required min="1" max="3650"', '', 'number'), $pro ? 'Uzat' : 'Pro ver')
            . ($pro ? Form::onayli('Pro üyeliği sonlandır', "/uyeler/$id/pro-bitir", '<p>Üye hemen ücretsiz plana döner.</p>', 'Sonlandır') : '') . '</div>');
        $c = Vt::hepsi('SELECT id, uuid, platform, isletim, model_turu, surum, son, oyun FROM kurulumlar WHERE uye_id = ? ORDER BY son DESC LIMIT 50', [$id]);
        $h .= Gorunum::bolum('Bağlı cihazlar', $c === [] ? Gorunum::bos('Bağlı cihaz yok.') : Gorunum::tablo(['Kurulum', 'Cihaz', 'Sürüm', '#Oyun', 'Son görülme'], array_map(static fn (array $r): array => [
            Gorunum::kurulum($r['id'], $r['uuid']), Gorunum::cihaz($r), Gorunum::e($r['surum']), Gorunum::n($r['oyun']), Zaman::goster($r['son']),
        ], $c)));
        $k = Vt::hepsi('SELECT k.id, k.kod, k.gun, x.zaman FROM kod_kullanimlari x JOIN uyelik_kodlari k ON k.id = x.kod_id WHERE x.uye_id = ? ORDER BY x.zaman DESC', [$id]);
        if ($k !== []) {
            $h .= Gorunum::bolum('Kullandığı kodlar', Gorunum::tablo(['Kod', '#Gün', 'Zaman'], array_map(static fn (array $r): array => ['<a class="kod" href="' . Panel::KOK . '/kodlar/' . $r['id'] . '">' . Uyelik::kodGoster($r['kod']) . '</a>', (string) $r['gun'], Zaman::goster($r['zaman'])], $k)));
        }
        $h .= Gorunum::bolum('Son kullanım', Kurulumlar::cizelge('uye_id', $id), '<span class="soluk">Girişliyken, son 200 olay</span>')
            . Gorunum::bolum('Hesap işlemleri', '<div class="islemler">' . Form::post("/uyeler/$id/oturumlar", '', 'Oturumlarını kapat', 'sade')
                . ($u['askida'] ? Form::post("/uyeler/$id/askidan-al", '', 'Askıdan al', 'sade') : Form::onayli('Askıya al', "/uyeler/$id/askiya-al", '<p>Bütün oturumları kapanır, yeniden giriş yapamaz. Verisi silinmez.</p>', 'Askıya al'))
                . Form::onayli('Üyeyi sil', "/uyeler/$id/sil", '<p>Hesap, ilerleme yedeği ve bağlı cihazların kullanım kayıtları silinir. Geri alınamaz.</p>' . Form::metin('Onay için üyenin e-postasını yazın', 'eposta', '', 'required autocomplete="off"'), 'Kalıcı olarak sil') . '</div>');
        Gorunum::sayfa('uyeler', (string) $u['eposta'], $h, '<a class="dugme sade" href="' . Panel::KOK . '/uyeler">Bütün üyeler</a>');
        return true;
    }

    public static function yap(?int $id, string $islem): ?bool
    {
        $u = $id === null ? null : Vt::satir('SELECT id, eposta FROM uyeler WHERE id = ?', [$id]);
        if ($u === null) {
            return false;
        }
        $ayrinti = '';
        switch ($islem) {
            case 'pro':
                $gun = (int) Panel::alan('gun');
                if ($gun < 1 || $gun > 3650) {
                    Gorunum::mesaj('Süre geçersiz', 'Gün sayısı 1-3650 arasında olmalı.', 400);
                    return null;
                }
                Uyelik::proEkle($id, $gun, 'yonetici');
                [$m, $ayrinti] = ['pro', "$gun gün"];
                break;
            case 'pro-bitir':
                Vt::calistir('UPDATE uyeler SET pro_bitis = NULL, pro_kaynak = NULL WHERE id = ?', [$id]);
                $m = 'pro-bitti';
                break;
            case 'oturumlar':
                Uyelik::oturumlariKapat($id);
                $m = 'oturumlar';
                break;
            case 'askiya-al':
                Vt::calistir('UPDATE uyeler SET askida = 1 WHERE id = ?', [$id]);
                Uyelik::oturumlariKapat($id);
                $m = 'askida';
                break;
            case 'askidan-al':
                Vt::calistir('UPDATE uyeler SET askida = 0 WHERE id = ?', [$id]);
                $m = 'askidan';
                break;
            case 'sil':
                if (strtolower(Panel::alan('eposta')) !== $u['eposta']) {
                    Gorunum::mesaj('Üye silinmedi', 'Yazılan e-posta üyenin adresiyle aynı değil.', 400);
                    return null;
                }
                Silme::uye($id);
                Oturum::gunluge('uye.sil', "üye $id");
                Panel::git('/uyeler?m=uye-silindi');
                return null;
            default:
                return false;
        }
        Oturum::gunluge("uye.$islem", (string) $u['eposta'], $ayrinti);
        Panel::git("/uyeler/$id?m=$m");
        return null;
    }
}
