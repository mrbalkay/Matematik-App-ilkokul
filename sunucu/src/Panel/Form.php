<?php
declare(strict_types=1);

namespace Matematik\Panel;

/** Form parçaları. $oznitelik koddan gelen sabit HTML'dir. */
final class Form
{
    private static int $sira = 0;

    public static function metin(string $etiket, string $ad, string $deger = '', string $oznitelik = '', string $ipucu = '', string $tur = 'text'): string
    {
        $id = 'a' . ++self::$sira;
        return '<div class="alan"><label for="' . $id . '">' . $etiket . '</label><input id="' . $id . '" type="' . $tur . '" name="' . $ad . '" value="' . Gorunum::e($deger) . '" ' . $oznitelik
            . ($ipucu !== '' ? ' aria-describedby="' . $id . 'i"' : '') . '>' . self::ipucu($id, $ipucu) . '</div>';
    }

    public static function uzun(string $etiket, string $ad, string $deger, int $satir, string $oznitelik = '', string $ipucu = ''): string
    {
        $id = 'a' . ++self::$sira;
        return '<div class="alan"><label for="' . $id . '">' . $etiket . '</label><textarea id="' . $id . '" name="' . $ad . '" rows="' . $satir . '" ' . $oznitelik
            . ($ipucu !== '' ? ' aria-describedby="' . $id . 'i"' : '') . '>' . Gorunum::e($deger) . '</textarea>' . self::ipucu($id, $ipucu) . '</div>';
    }

    /** @param array<int|string,string> $secenekler */
    public static function secim(string $etiket, string $ad, array $secenekler, string $secili): string
    {
        $id = 'a' . ++self::$sira;
        $h = '';
        foreach ($secenekler as $d => $e) {
            $h .= '<option value="' . Gorunum::e($d) . '"' . ((string) $d === $secili ? ' selected' : '') . '>' . Gorunum::e($e) . '</option>';
        }
        return '<div class="alan"><label for="' . $id . '">' . $etiket . '</label><select id="' . $id . '" name="' . $ad . '">' . $h . '</select></div>';
    }

    public static function kutu(string $etiket, string $ad, bool $isaretli, string $ipucu = ''): string
    {
        $id = 'a' . ++self::$sira;
        return '<div class="alan kutu"><label><input type="checkbox" name="' . $ad . '" value="1"' . ($isaretli ? ' checked' : '') . ($ipucu !== '' ? ' aria-describedby="' . $id . 'i"' : '') . '> <span>' . $etiket . '</span></label>' . self::ipucu($id, $ipucu) . '</div>';
    }

    /** Oturumlu POST formu */
    public static function post(string $adres, string $ic, string $dugme, string $sinif = ''): string
    {
        return '<form class="form" method="post" action="' . Gorunum::e(Panel::KOK . $adres) . '"><input type="hidden" name="csrf" value="' . Oturum::csrf() . '">' . $ic
            . '<button class="dugme ' . $sinif . '" type="submit">' . $dugme . '</button></form>';
    }

    /** Geri alınamaz iş: düğme önce açıklamayı açar, asıl düğme içeridedir */
    public static function onayli(string $baslik, string $adres, string $ic, string $dugme): string
    {
        return '<details class="onay"><summary class="dugme tehlike">' . $baslik . '</summary><div>' . self::post($adres, $ic, $dugme, 'tehlike dolu') . '</div></details>';
    }

    private static function ipucu(string $id, string $m): string
    {
        return $m === '' ? '' : '<p class="ipucu" id="' . $id . 'i">' . Gorunum::e($m) . '</p>';
    }
}
