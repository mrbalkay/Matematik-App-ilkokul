<?php
declare(strict_types=1);

namespace Matematik\Cekirdek;

/** Şifreleme (libsodium; yoksa OpenSSL AES-256-GCM) ve jetonlar */
final class Kasa
{
    private static function anahtar(): string
    {
        $a = base64_decode(Ayar::metin('gizli.anahtar'), true);
        if ($a === false || strlen($a) !== 32) {
            throw new \RuntimeException('Gizli anahtar (gizli.anahtar) eksik ya da geçersiz.');
        }
        return $a;
    }

    /** $bag şifreye bağlanır: bir üyenin kaydı başka üyenin satırına taşınırsa açılmaz */
    public static function kilitle(string $metin, string $bag): string
    {
        if (function_exists('sodium_crypto_aead_xchacha20poly1305_ietf_encrypt')) {
            $n = random_bytes(24);
            return 'S' . $n . sodium_crypto_aead_xchacha20poly1305_ietf_encrypt($metin, $bag, $n, self::anahtar());
        }
        $n = random_bytes(12);
        $s = openssl_encrypt($metin, 'aes-256-gcm', self::anahtar(), OPENSSL_RAW_DATA, $n, $imza, $bag);
        if ($s === false) {
            throw new \RuntimeException('Şifreleme başarısız.');
        }
        return 'O' . $n . $imza . $s;
    }

    public static function ac(string $kutu, string $bag): string
    {
        $acik = match ($kutu[0] ?? '') {
            'S' => sodium_crypto_aead_xchacha20poly1305_ietf_decrypt(substr($kutu, 25), $bag, substr($kutu, 1, 24), self::anahtar()),
            'O' => openssl_decrypt(substr($kutu, 29), 'aes-256-gcm', self::anahtar(), OPENSSL_RAW_DATA, substr($kutu, 1, 12), substr($kutu, 13, 16), $bag),
            default => false,
        };
        if ($acik === false) {
            throw new \RuntimeException('Şifreli kayıt açılamadı.');
        }
        return $acik;
    }

    /** 256 bit rastgele, adreste kullanılabilir: 43 karakter */
    public static function jeton(): string
    {
        return rtrim(strtr(base64_encode(random_bytes(32)), '+/', '-_'), '=');
    }

    /** Veritabanında jetonun kendisi değil bu özeti durur */
    public static function ozet(string $jeton): string
    {
        return hash('sha256', $jeton, true);
    }

    public static function sifrele(string $sifre): string
    {
        return password_hash($sifre, PASSWORD_BCRYPT, ['cost' => 11]);
    }

    /** Kayıt yoksa ($ozet null) da aynı sürede yanıt verir: hesabın var olup olmadığı süreden anlaşılmaz */
    public static function sifreDogru(string $sifre, ?string $ozet): bool
    {
        $dogru = password_verify($sifre, $ozet ?? '$2y$11$6Ic0wFkfgzJNa3B6juqEg.jNXRTszv24QHeBAv5yL4InXcPzEw1v6');
        return $dogru && $ozet !== null;
    }
}
