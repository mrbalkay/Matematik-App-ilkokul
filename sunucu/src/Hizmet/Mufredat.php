<?php
declare(strict_types=1);

namespace Matematik\Hizmet;

/** Adaların ve oyunların panelde görünen adları (app/lib/cekirdek/mufredat.dart ile aynı). Bilinmeyen ada kimliğiyle gösterilir. */
final class Mufredat
{
    public const OYUNLAR = [
        'balon' => 'Balon patlatma', 'meyve' => 'Meyve sayma', 'tren' => 'Sayı treni',
        'roket' => 'Çarpım roketi', 'pizza' => 'Pizza kesirleri', 'dukkan' => 'Simit dükkânı',
        'tahterevalli' => 'Tahterevalli', 'sekil' => 'Şekil bahçesi', 'saat' => 'Saat kulesi',
    ];

    public const KONULAR = [
        'sayma' => 'Sayma', 'toplama' => 'Toplama', 'cikarma' => 'Çıkarma', 'oruntu' => 'Örüntüler',
        'carpma' => 'Çarpma', 'bolme' => 'Bölme', 'kesir' => 'Kesirler', 'para' => 'Paralarımız',
        'kiyas' => 'Karşılaştırma', 'sekil' => 'Şekiller', 'saat' => 'Saatler',
    ];

    public const KARAKTERLER = ['kedi' => 'Mırnav', 'kopek' => 'Karabaş', 'tavsan' => 'Pamuk', 'penguen' => 'Paytak'];

    public const DUNYALAR = [1 => 'Meyve Adaları', 2 => 'Tren Vadisi', 3 => 'Yıldız Üssü', 4 => 'Buluş Şehri'];

    private const ADALAR = [
        '1-kesir' => 'Bütün ve yarım', '2-oruntu' => 'Ritmik sayma', '2-kesir' => 'Yarım ve çeyrek', '2-para' => 'Alışveriş',
        '3-para' => 'Alışveriş', '4-toplama' => 'Büyük toplama', '4-cikarma' => 'Büyük çıkarma', '4-oruntu' => 'Sayı örüntüleri',
        '3-sekil' => 'Şekiller ve cisimler', '4-kiyas' => 'Büyük sayılar', '4-sekil' => 'Açılar ve çevre', '4-saat' => 'Zaman hesabı',
    ];

    public static function konu(string $ada): string
    {
        $k = substr($ada, 2);
        return self::KONULAR[$k] ?? $k;
    }

    public static function ada(string $ada): string
    {
        return self::ADALAR[$ada] ?? self::konu($ada);
    }

    public static function oyun(?string $oyun): string
    {
        return self::OYUNLAR[$oyun ?? ''] ?? (string) $oyun;
    }
}
