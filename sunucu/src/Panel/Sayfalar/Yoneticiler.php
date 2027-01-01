<?php
declare(strict_types=1);

namespace Matematik\Panel\Sayfalar;

use Matematik\Cekirdek\Kasa;
use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;
use Matematik\Panel\Form;
use Matematik\Panel\Gorunum;
use Matematik\Panel\Oturum;
use Matematik\Panel\Panel;
use Matematik\Panel\Totp;

final class Yoneticiler
{
    private const SIFRE = 'required minlength="12" maxlength="72" autocomplete="new-password"';

    public static function goster(string $hata = ''): void
    {
        $ben = Oturum::yonetici();
        $onay = static fn (): string => Form::metin('Kendi şifreniz', 'onay', '', 'required autocomplete="current-password"', '', 'password');
        $r = Vt::hepsi('SELECT id, kullanici, totp_gizli IS NOT NULL totp, devre_disi, son_giris FROM yoneticiler ORDER BY kullanici');
        if ($ben['totp']) {
            $totp = '<p>Açık. Girişte şifreyle birlikte telefondaki kod da istenir.</p>' . Form::onayli('Kapat', '/yoneticiler/totp-kapat', $onay(), 'Doğrulamayı kapat');
        } else {
            // Anahtar formda taşınır, kod doğrulanınca kaydedilir
            $gizli = preg_match('/^[A-Z2-7]{32}$/D', Panel::alan('gizli')) === 1 ? Panel::alan('gizli') : Totp::gizliUret();
            $totp = '<p>Kapalı. Açarsanız şifreniz ele geçse bile telefonunuz olmadan panele girilemez.</p><details' . (Panel::alan('gizli') !== '' ? ' open' : '') . '><summary class="dugme">Doğrulamayı aç</summary>' . Gorunum::totpKutusu($gizli, $ben['kullanici'])
                . Form::post('/yoneticiler/totp-ac', '<input type="hidden" name="gizli" value="' . $gizli . '">' . Form::metin('Uygulamadaki 6 haneli kod', 'kod', '', 'required inputmode="numeric" autocomplete="one-time-code"'), 'Doğrula ve aç') . '</details>';
        }
        $h = ($hata !== '' ? '<p class="bildiri kotu" role="alert">' . Gorunum::e($hata) . '</p>' : '')
            . Gorunum::bolum('Yöneticiler', Gorunum::tablo(['Kullanıcı', 'İki aşamalı', 'Son giriş', 'Durum', ''], array_map(static function (array $y) use ($ben): array {
                $id = (int) $y['id'];
                return [Gorunum::e($y['kullanici']), $y['totp'] ? 'Açık' : 'Kapalı', Zaman::goster($y['son_giris']), $y['devre_disi'] ? Gorunum::rozet('Kapalı', 'kotu') : Gorunum::rozet('Etkin', 'iyi'),
                    $id === $ben['id'] ? '<span class="soluk">Siz</span>' : '<div class="islemler">' . Form::post("/yoneticiler/$id/" . ($y['devre_disi'] ? 'ac' : 'kapat'), '', $y['devre_disi'] ? 'Aç' : 'Kapat', 'sade kucuk')
                        . Form::onayli('Sil', "/yoneticiler/$id/sil", '<p>Yönetici silinir; işlem günlüğündeki kayıtları kalır.</p>', 'Kalıcı olarak sil') . '</div>'];
            }, $r))) . '<div class="uc">'
            . Gorunum::bolum('Şifreniz', Form::post('/yoneticiler/sifre', $onay() . Form::metin('Yeni şifre', 'sifre', '', self::SIFRE, 'En az 12 karakter.', 'password') . Form::metin('Yeni şifre, tekrar', 'sifre2', '', self::SIFRE, '', 'password'), 'Şifreyi değiştir'))
            . Gorunum::bolum('İki aşamalı doğrulama', $totp)
            . Gorunum::bolum('Yönetici ekle', Form::post('/yoneticiler/ekle', Form::metin('Kullanıcı adı', 'kullanici', '', 'required pattern="[a-z0-9_.\-]{3,40}" autocapitalize="none" autocomplete="off"') . Form::metin('Şifresi', 'sifre', '', self::SIFRE, 'En az 12 karakter. Kişi girince değiştirmeli.', 'password') . $onay(), 'Yönetici ekle')) . '</div>';
        Gorunum::sayfa('yoneticiler', 'Yöneticiler', $h, '', $hata === '' ? 200 : 400);
    }

    public static function yap(?int $id, string $islem): ?bool
    {
        $ben = Oturum::yonetici();
        $ham = static fn (string $a): string => is_string($_POST[$a] ?? null) ? $_POST[$a] : '';
        $hedef = null;
        $m = 'yonetici';
        if ($id !== null) {
            $hedef = Vt::deger('SELECT kullanici FROM yoneticiler WHERE id = ?', [$id]);
            if ($hedef === null || $id === $ben['id']) {
                return false;
            }
        }
        if (in_array($islem, ['sifre', 'totp-kapat', 'ekle'], true) && !Oturum::sifreOnayi($ham('onay'))) {
            self::goster('Kendi şifreniz yanlış.');
            return null;
        }
        $sifre = $ham('sifre');
        if (in_array($islem, ['sifre', 'ekle'], true) && (mb_strlen($sifre) < 12 || strlen($sifre) > 72)) {
            self::goster('Şifre 12-72 karakter olmalı.');
            return null;
        }
        switch (($id !== null ? 'baskasi.' : '') . $islem) {
            case 'sifre':
                if ($sifre !== $ham('sifre2')) {
                    self::goster('Yeni şifreler aynı değil.');
                    return null;
                }
                Vt::calistir('UPDATE yoneticiler SET sifre = ? WHERE id = ?', [Kasa::sifrele($sifre), $ben['id']]);
                Oturum::digerleriniKapat($ben['id']);
                $m = 'sifre';
                break;
            case 'totp-ac':
                $gizli = Panel::alan('gizli');
                $sayac = preg_match('/^[A-Z2-7]{32}$/D', $gizli) === 1 && !$ben['totp'] ? Totp::esles($gizli, Panel::alan('kod')) : null;
                if ($sayac === null) {
                    self::goster('Kod tutmadı. Uygulamadaki güncel 6 haneyi girin; telefonun saati doğru olmalı.');
                    return null;
                }
                Vt::calistir('UPDATE yoneticiler SET totp_gizli = ?, totp_sayac = ? WHERE id = ?', [$gizli, $sayac, $ben['id']]);
                Oturum::digerleriniKapat($ben['id']);
                $m = 'totp-acik';
                break;
            case 'totp-kapat':
                Vt::calistir('UPDATE yoneticiler SET totp_gizli = NULL, totp_sayac = NULL WHERE id = ?', [$ben['id']]);
                $m = 'totp-kapali';
                break;
            case 'ekle':
                $hedef = strtolower(Panel::alan('kullanici'));
                if (preg_match('/^[a-z0-9_.-]{3,40}$/D', $hedef) !== 1 || Vt::deger('SELECT 1 FROM yoneticiler WHERE kullanici = ?', [$hedef]) !== null) {
                    self::goster('Kullanıcı adı kullanılıyor ya da geçersiz: 3-40 karakter, a-z, rakam, nokta, tire, alt çizgi.');
                    return null;
                }
                Vt::ekle('yoneticiler', ['kullanici' => $hedef, 'sifre' => Kasa::sifrele($sifre)]);
                $m = 'eklendi';
                break;
            case 'baskasi.ac':
            case 'baskasi.kapat':
                Vt::calistir('UPDATE yoneticiler SET devre_disi = ? WHERE id = ?', [$islem === 'kapat' ? 1 : 0, $id]);
                Vt::calistir('DELETE FROM yonetici_oturumlari WHERE yonetici_id = ?', [$id]);
                break;
            case 'baskasi.sil':
                Vt::calistir('DELETE FROM yoneticiler WHERE id = ?', [$id]);
                $m = 'silindi';
                break;
            default:
                return false;
        }
        Oturum::gunluge("yonetici.$islem", (string) ($hedef ?? $ben['kullanici']));
        Panel::git("/yoneticiler?m=$m");
        return null;
    }
}
