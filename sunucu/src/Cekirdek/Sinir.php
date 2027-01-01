<?php
declare(strict_types=1);

namespace Matematik\Cekirdek;

/** Sabit pencereli hız sınırı. IP adresi saklanmaz: anahtar, sunucunun gizli anahtarıyla özetlenir ve kısa sürede silinir. */
final class Sinir
{
    /** $ad olayını sayar; $saniye içinde $enCok aşılırsa 429 */
    public static function say(string $ad, int $enCok, int $saniye): void
    {
        $enCok *= max(1, (int) Ayar::al('sinir.carpan', 1));
        [$anahtar, $pencere] = self::anahtar($ad, $saniye);
        Vt::calistir(
            'INSERT INTO hiz_siniri (anahtar, bitis, sayi) VALUES (?, ?, 1) ON DUPLICATE KEY UPDATE sayi = sayi + 1',
            [$anahtar, gmdate('Y-m-d H:i:s', ($pencere + 1) * $saniye)]
        );
        $n = (int) Vt::deger('SELECT sayi FROM hiz_siniri WHERE anahtar = ?', [$anahtar]);
        if (random_int(1, 200) === 1) {
            Vt::calistir('DELETE FROM hiz_siniri WHERE bitis < UTC_TIMESTAMP() LIMIT 1000');
        }
        if ($n > $enCok) {
            throw Hata::cokFazla(($pencere + 1) * $saniye - time());
        }
    }

    public static function ip(string $ad, int $enCok, int $saniye): void
    {
        self::say($ad . ':' . self::ipBlogu(Istek::istemciIp()), $enCok, $saniye);
    }

    public static function sifirla(string $ad, int $saniye): void
    {
        Vt::calistir('DELETE FROM hiz_siniri WHERE anahtar = ?', [self::anahtar($ad, $saniye)[0]]);
    }

    /** Bütün sayaçları siler: SSH ile kurtarılan yönetici beklemeden girebilsin */
    public static function hepsiniSifirla(): void
    {
        Vt::calistir('DELETE FROM hiz_siniri');
    }

    /** IPv6'da tek abonenin adresi çok değişir: /64 bloğu sayılır */
    private static function ipBlogu(string $ip): string
    {
        $b = @inet_pton($ip);
        return $b !== false && strlen($b) === 16 ? bin2hex(substr($b, 0, 8)) : $ip;
    }

    /** @return array{0:string,1:int} */
    private static function anahtar(string $ad, int $saniye): array
    {
        $pencere = intdiv(time(), $saniye);
        return [hash_hmac('sha256', $ad . '|' . $saniye . '|' . $pencere, Ayar::metin('gizli.anahtar'), true), $pencere];
    }
}
