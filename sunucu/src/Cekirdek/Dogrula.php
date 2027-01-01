<?php
declare(strict_types=1);

namespace Matematik\Cekirdek;

/** İstek alanlarını denetler; geçersizse 400 */
final class Dogrula
{
    private static function yanlis(string $alan): Hata
    {
        return Hata::gecersiz("'$alan' alanı eksik ya da geçersiz.");
    }

    public static function desen(\stdClass $v, string $alan, string $desen): string
    {
        $d = $v->$alan ?? null;
        if (!is_string($d) || preg_match($desen, $d) !== 1) {
            throw self::yanlis($alan);
        }
        return $d;
    }

    /** @param list<string> $izinli */
    public static function biri(\stdClass $v, string $alan, array $izinli): string
    {
        $d = $v->$alan ?? null;
        if (!is_string($d) || !in_array($d, $izinli, true)) {
            throw self::yanlis($alan);
        }
        return $d;
    }

    public static function tam(\stdClass $v, string $alan, int $enAz, int $enCok): int
    {
        $d = $v->$alan ?? null;
        if (is_float($d) && floor($d) === $d) {
            $d = (int) $d;
        }
        if (!is_int($d) || $d < $enAz || $d > $enCok) {
            throw self::yanlis($alan);
        }
        return $d;
    }

    public static function uuid(mixed $d, string $alan): string
    {
        if (!is_string($d) || preg_match('/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i', $d) !== 1) {
            throw self::yanlis($alan);
        }
        return (string) hex2bin(str_replace('-', '', $d));
    }

    public static function eposta(mixed $d): string
    {
        $e = is_string($d) ? mb_strtolower(trim($d)) : '';
        if ($e === '' || strlen($e) > 190 || filter_var($e, FILTER_VALIDATE_EMAIL) === false) {
            throw new Hata(400, 'eposta_gecersiz', 'Geçerli bir e-posta adresi girin.');
        }
        return $e;
    }

    public static function yeniSifre(mixed $d): string
    {
        // bcrypt 72 bayttan sonrasını yok sayar: uzun şifre kabul edilip sessizce kısaltılmasın
        if (!is_string($d) || mb_strlen($d) < 8 || strlen($d) > 72 || trim($d) === '') {
            throw new Hata(400, 'sifre_zayif', 'Şifre en az 8 karakter olmalı (en çok 72).');
        }
        return $d;
    }
}
