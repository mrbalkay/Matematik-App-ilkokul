<?php
declare(strict_types=1);

namespace Matematik\Cekirdek;

/** Yanıt gönderildikten sonra çalışacak işler (e-posta): istemci beklemez, yanıt süresi bilgi sızdırmaz. */
final class Ertelenen
{
    /** @var list<callable():void> */
    private static array $isler = [];

    /** @param callable():void $is */
    public static function ekle(callable $is): void
    {
        self::$isler[] = $is;
    }

    public static function bitir(): void
    {
        if (self::$isler === []) {
            return;
        }
        if (function_exists('fastcgi_finish_request')) {
            fastcgi_finish_request();
        }
        // Ertelenen iş de iş ekleyebilir (hesap bulununca e-posta gibi)
        while (($is = array_shift(self::$isler)) !== null) {
            try {
                $is();
            } catch (\Throwable $e) {
                error_log('[matematik] ertelenen iş: ' . $e->getMessage());
            }
        }
    }
}
