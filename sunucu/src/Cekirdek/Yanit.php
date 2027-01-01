<?php
declare(strict_types=1);

namespace Matematik\Cekirdek;

/** JSON yanıtı. $etag verilirse yanıt herkese açık önbelleğe uygundur. */
final class Yanit
{
    /** @param array<string,mixed> $veri */
    public function __construct(public readonly array $veri = [], public readonly int $durum = 200, public readonly int $onbellek = 0)
    {
    }

    /** @param array<string,mixed> $veri */
    public static function tamam(array $veri = [], int $durum = 200): self
    {
        return new self(['ok' => true] + $veri, $durum);
    }

    public static function hata(Hata $h): self
    {
        return new self(['ok' => false, 'hata' => ['kod' => $h->kod, 'mesaj' => $h->getMessage()]] + $h->ek, $h->durum);
    }

    public function gonder(): void
    {
        $govde = (string) json_encode($this->veri, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_PRESERVE_ZERO_FRACTION | JSON_INVALID_UTF8_SUBSTITUTE);
        header('Content-Type: application/json; charset=utf-8');
        header('X-Content-Type-Options: nosniff');
        header('X-Robots-Tag: noindex');
        if ($this->durum === 429) {
            header('Retry-After: ' . (int) ($this->veri['bekle'] ?? 60));
        }
        if ($this->onbellek > 0) {
            $etag = '"' . substr(hash('sha256', $govde), 0, 32) . '"';
            header('ETag: ' . $etag);
            header('Cache-Control: public, max-age=' . $this->onbellek);
            // nginx sıkıştırınca etiketi zayıf (W/) yapar
            $istenen = array_map(static fn (string $e): string => preg_replace('/^W\//', '', trim($e)) ?? '', explode(',', (string) ($_SERVER['HTTP_IF_NONE_MATCH'] ?? '')));
            if (in_array($etag, $istenen, true)) {
                http_response_code(304);
                return;
            }
        } else {
            header('Cache-Control: no-store');
        }
        http_response_code($this->durum);
        echo $govde;
    }
}
