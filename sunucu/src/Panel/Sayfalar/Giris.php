<?php
declare(strict_types=1);

namespace Matematik\Panel\Sayfalar;

use Matematik\Cekirdek\Hata;
use Matematik\Panel\Form;
use Matematik\Panel\Gorunum;
use Matematik\Panel\Oturum;
use Matematik\Panel\Panel;

final class Giris
{
    public static function goster(string $hata = '', string $ad = '', int $durum = 200, bool $kod = false): void
    {
        if ($hata === '' && Oturum::yonetici() !== null) {
            Panel::git('');
            return;
        }
        Gorunum::basliklar($durum);
        Gorunum::kart('Giriş', '<h1>Giriş</h1>' . ($hata !== '' ? '<p class="bildiri kotu" role="alert">' . Gorunum::e($hata) . '</p>' : '')
            . '<form class="form" method="post" action="' . Panel::KOK . '/giris"><input type="hidden" name="csrf" value="' . Gorunum::e(Oturum::girisCsrf()) . '">'
            . Form::metin('Kullanıcı adı', 'kullanici', $ad, 'required autocomplete="username" autocapitalize="none"' . ($ad === '' ? ' autofocus' : ''))
            . Form::metin('Şifre', 'sifre', '', 'required autocomplete="current-password"', '', 'password')
            . Form::metin('Doğrulama kodu', 'kod', '', 'inputmode="numeric" autocomplete="one-time-code"' . ($kod ? ' autofocus' : ''), 'İki aşamalı doğrulama açıksa 6 haneli kod; değilse boş bırakın.')
            . '<button class="dugme" type="submit">Giriş yap</button></form>');
    }

    public static function gonder(): void
    {
        Oturum::csrfDenetle(true);
        $ad = Panel::alan('kullanici');
        try {
            $s = Oturum::giris($ad, is_string($_POST['sifre'] ?? null) ? $_POST['sifre'] : '', Panel::alan('kod'));
        } catch (Hata $h) {
            self::goster($h->getMessage(), $ad, $h->durum);
            return;
        }
        if ($s === true) {
            Panel::git('');
            return;
        }
        self::goster($s === 'kod' ? 'Doğrulama kodu eksik ya da yanlış. Şifrenizle birlikte güncel kodu girin.' : 'Kullanıcı adı ya da şifre yanlış.', $ad, 403, $s === 'kod');
    }
}
