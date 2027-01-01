<?php
declare(strict_types=1);

namespace Matematik\Cekirdek;

/** İstemciye kod ve Türkçe iletiyle dönen hata */
final class Hata extends \RuntimeException
{
    /** @param array<string,mixed> $ek yanıtın köküne eklenen alanlar */
    public function __construct(public readonly int $durum, public readonly string $kod, string $mesaj, public readonly array $ek = [])
    {
        parent::__construct($mesaj);
    }

    public static function gecersiz(string $mesaj): self
    {
        return new self(400, 'gecersiz_istek', $mesaj);
    }

    public static function yetkisiz(string $mesaj = 'Oturum açmanız gerekiyor.', string $kod = 'yetkisiz'): self
    {
        return new self(401, $kod, $mesaj);
    }

    public static function cokFazla(int $bekle): self
    {
        return new self(429, 'cok_fazla_istek', 'Çok fazla deneme yapıldı. Lütfen biraz sonra tekrar deneyin.', ['bekle' => $bekle]);
    }
}
