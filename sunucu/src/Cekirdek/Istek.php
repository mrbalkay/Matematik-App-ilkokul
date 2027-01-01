<?php
declare(strict_types=1);

namespace Matematik\Cekirdek;

/** Gelen HTTP isteği. Gövde yalnızca JSON nesnesidir. */
final class Istek
{
    /** @param array<string,string> $basliklar */
    public function __construct(
        public readonly string $yontem,
        public readonly string $yol,
        public readonly array $basliklar,
        public readonly string $ip,
        private readonly ?string $ham = null,
    ) {
    }

    public static function olustur(string $yontem, string $yol): self
    {
        $b = [];
        foreach ($_SERVER as $k => $v) {
            if (str_starts_with($k, 'HTTP_')) {
                $b[strtolower(str_replace('_', '-', substr($k, 5)))] = (string) $v;
            }
        }
        $b['content-type'] = (string) ($_SERVER['CONTENT_TYPE'] ?? '');
        // Apache bazı kurulumlarda Authorization başlığını düşürür
        $b['authorization'] ??= (string) ($_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '');
        return new self($yontem, $yol, $b, self::istemciIp());
    }

    public static function istemciIp(): string
    {
        return (string) ($_SERVER['REMOTE_ADDR'] ?? '0.0.0.0');
    }

    public function baslik(string $ad): string
    {
        return trim($this->basliklar[$ad] ?? '');
    }

    /** Gövdeyi nesne olarak çözer: {} ile [] ayrımı korunur */
    public function govde(int $enCok = 16384): \stdClass
    {
        if ((int) ($_SERVER['CONTENT_LENGTH'] ?? 0) > $enCok) {
            throw new Hata(413, 'cok_buyuk', 'Gönderilen veri çok büyük.');
        }
        $ham = $this->ham ?? (string) file_get_contents('php://input', false, null, 0, $enCok + 1);
        if (strlen($ham) > $enCok) {
            throw new Hata(413, 'cok_buyuk', 'Gönderilen veri çok büyük.');
        }
        if (stripos($this->baslik('content-type'), 'application/json') !== 0) {
            throw new Hata(415, 'json_gerekli', 'Content-Type application/json olmalıdır.');
        }
        $v = json_decode($ham, false, 64);
        if (!$v instanceof \stdClass) {
            throw Hata::gecersiz('Geçersiz JSON.');
        }
        return $v;
    }

    /** Authorization: Bearer jetonu; yoksa null */
    public function jeton(): ?string
    {
        return preg_match('/^Bearer\s+([A-Za-z0-9_-]{43,128})$/i', $this->baslik('authorization'), $m) === 1 ? $m[1] : null;
    }

    /** X-Uye: üye oturum jetonu; yoksa null */
    public function uyeJetonu(): ?string
    {
        return preg_match('/^(?:Bearer\s+)?([A-Za-z0-9_-]{43,128})$/i', $this->baslik('x-uye'), $m) === 1 ? $m[1] : null;
    }
}
