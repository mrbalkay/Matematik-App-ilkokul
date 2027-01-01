<?php
declare(strict_types=1);

namespace Matematik\Panel;

/** RFC 6238 zaman tabanlı tek kullanımlık şifre (SHA1, 6 hane, 30 saniye). */
final class Totp
{
    private const ALFABE = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

    /** 160 bitlik rastgele gizli anahtar, base32 (32 karakter) */
    public static function gizliUret(): string
    {
        return self::base32Kodla(random_bytes(20));
    }

    public static function kod(string $gizli, ?int $an = null, int $fark = 0): string
    {
        $sayac = intdiv($an ?? time(), 30) + $fark;
        $ozet = hash_hmac('sha1', pack('J', $sayac), self::base32Coz($gizli), true);
        $o = ord($ozet[19]) & 0x0F;
        $bin = ((ord($ozet[$o]) & 0x7F) << 24) | (ord($ozet[$o + 1]) << 16) | (ord($ozet[$o + 2]) << 8) | ord($ozet[$o + 3]);
        return str_pad((string) ($bin % 1000000), 6, '0', STR_PAD_LEFT);
    }

    /** Kodun eşleştiği zaman adımı (sayaç); eşleşmezse null. Tekrar kullanımı önlemek için saklanır. */
    public static function esles(string $gizli, string $kod, int $pencere = 1, ?int $an = null): ?int
    {
        $kod = preg_replace('/\s+/', '', $kod) ?? '';
        if (!preg_match('/^\d{6}$/', $kod) || $gizli === '') {
            return null;
        }
        $an ??= time(); // saat bir kez okunur: dönen adım, eşleşen kodun adımıyla aynı olsun
        $taban = intdiv($an, 30);
        for ($i = -$pencere; $i <= $pencere; $i++) {
            if (hash_equals(self::kod($gizli, $an, $i), $kod)) {
                return $taban + $i;
            }
        }
        return null;
    }

    public static function adres(string $gizli, string $kullanici): string
    {
        $veren = rawurlencode('Matematik Macerası');
        return 'otpauth://totp/' . $veren . ':' . rawurlencode($kullanici) . '?secret=' . $gizli . '&issuer=' . $veren;
    }

    private static function base32Kodla(string $bin): string
    {
        $bitler = '';
        foreach (str_split($bin) as $c) {
            $bitler .= str_pad(decbin(ord($c)), 8, '0', STR_PAD_LEFT);
        }
        $cikti = '';
        foreach (str_split($bitler, 5) as $parca) {
            $cikti .= self::ALFABE[bindec(str_pad($parca, 5, '0'))];
        }
        return $cikti;
    }

    private static function base32Coz(string $s): string
    {
        $s = strtoupper(preg_replace('/[\s=]/', '', $s) ?? '');
        $bitler = '';
        foreach (str_split($s) as $c) {
            $v = strpos(self::ALFABE, $c);
            if ($v === false) {
                return '';
            }
            $bitler .= str_pad(decbin($v), 5, '0', STR_PAD_LEFT);
        }
        $cikti = '';
        foreach (str_split($bitler, 8) as $bayt) {
            if (strlen($bayt) === 8) {
                $cikti .= chr(bindec($bayt));
            }
        }
        return $cikti;
    }
}
