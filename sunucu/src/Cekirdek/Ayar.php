<?php
declare(strict_types=1);

namespace Matematik\Cekirdek;

/**
 * Sunucu ayarları (ayar.php) ve ayar klasörünün yeri.
 * Hestia'da klasör public_html'in dışındadır (…/ALANADI/private/matematik); "private" yoksa config/ kullanılır.
 * Ayar dosyasını yalnızca kurulum sihirbazı yazar; paket ve güncelleyici hiç dokunmaz.
 */
final class Ayar
{
    /** @var array<string,mixed> */
    private static array $veri = [];
    private static string $dizin = '';

    /** Ortam değişkenleri (testler ve geliştirme) dosyadaki değerlerin önüne geçer */
    private const ORTAM = [
        'MM_VT_SUNUCU' => 'vt.sunucu',
        'MM_VT_PORT' => 'vt.port',
        'MM_VT_AD' => 'vt.ad',
        'MM_VT_KULLANICI' => 'vt.kullanici',
        'MM_VT_SIFRE' => 'vt.sifre',
        'MM_ADRES' => 'site.adres',
        'MM_GIZLI' => 'gizli.anahtar',
        'MM_POSTA_DIZINI' => 'posta.dizin',
        'MM_SINIR_CARPANI' => 'sinir.carpan',
    ];

    public static function yukle(): void
    {
        self::$dizin = self::dizinBul();
        $varsayilan = require MM_KOK . '/config/ayar.ornek.php';
        $dosya = self::dosya();
        $yerel = is_file($dosya) ? require $dosya : [];
        self::$veri = array_replace_recursive($varsayilan, is_array($yerel) ? $yerel : []);
        foreach (self::ORTAM as $ad => $anahtar) {
            $deger = getenv($ad);
            if ($deger !== false && $deger !== '') {
                self::koy($anahtar, $deger);
            }
        }
    }

    private static function dizinBul(): string
    {
        $ortam = getenv('MM_AYAR_DIZIN');
        if ($ortam !== false && $ortam !== '') {
            return rtrim($ortam, '/');
        }
        if (is_file(MM_KOK . '/config/ayar.php')) {
            return MM_KOK . '/config';
        }
        // open_basedir bu klasöre izin vermiyorsa is_dir uyarı üretir; yok sayılır
        $ozel = dirname(MM_KOK) . '/private';
        if (basename(MM_KOK) === 'public_html' && @is_dir($ozel)) {
            return $ozel . '/matematik';
        }
        return MM_KOK . '/config';
    }

    public static function dizin(): string
    {
        return self::$dizin;
    }

    public static function dosya(): string
    {
        return self::$dizin . '/ayar.php';
    }

    /** Kurulum sihirbazı tamamlandı mı */
    public static function kurulu(): bool
    {
        return is_file(self::$dizin . '/kurulum-kilidi.php');
    }

    public static function al(string $anahtar, mixed $varsayilan = null): mixed
    {
        $d = self::$veri;
        foreach (explode('.', $anahtar) as $p) {
            if (!is_array($d) || !array_key_exists($p, $d)) {
                return $varsayilan;
            }
            $d = $d[$p];
        }
        return $d;
    }

    public static function metin(string $anahtar): string
    {
        $v = self::al($anahtar, '');
        return is_scalar($v) ? (string) $v : '';
    }

    public static function koy(string $anahtar, mixed $deger): void
    {
        $d = &self::$veri;
        foreach (explode('.', $anahtar) as $p) {
            if (!isset($d[$p]) || !is_array($d[$p])) {
                $d[$p] = $d[$p] ?? [];
            }
            $d = &$d[$p];
        }
        $d = $deger;
    }
}
