<?php
declare(strict_types=1);

namespace Matematik\Kurulum;

use Matematik\Cekirdek\Ayar;
use Matematik\Cekirdek\Kasa;
use Matematik\Cekirdek\Sinir;
use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;
use Matematik\Hizmet\Ayarlar;

/** SSH komutları: kurulum anahtarı ve panele girilemediğinde yönetici kurtarma */
final class Komut
{
    public const ANAHTAR_OMRU = 7200;

    /** @param list<string> $arg */
    public static function calistir(array $arg): int
    {
        try {
            return match ($arg[1] ?? '') {
                'anahtar' => self::anahtar(),
                'yonetici' => self::yonetici((string) ($arg[2] ?? '')),
                default => self::yardim(),
            };
        } catch (\Throwable $e) {
            fwrite(STDERR, 'HATA: ' . $e->getMessage() . "\n");
            return 1;
        }
    }

    private static function yardim(): int
    {
        echo "php setup.php anahtar              kurulum sihirbazı için 2 saat geçerli anahtar üretir\n"
            . "php setup.php yonetici KULLANICI   yöneticiye yeni şifre verir, iki aşamalı doğrulamayı, IP kısıtını ve deneme sınırını kaldırır\n";
        return 2;
    }

    private static function anahtar(): int
    {
        if (Ayar::kurulu()) {
            echo "Kurulum zaten tamamlanmış. Yeniden kurmak için şu dosyayı silin:\n  " . Ayar::dizin() . "/kurulum-kilidi.php\n";
            return 1;
        }
        $abc = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
        $k = '';
        for ($i = 0; $i < 24; $i++) {
            $k .= $abc[random_int(0, strlen($abc) - 1)];
        }
        AyarYazici::yaz('kurulum-anahtari.php', ['ozet' => hash('sha256', $k), 'bitis' => time() + self::ANAHTAR_OMRU], 'Kurulum anahtarının özeti');
        echo "Kurulum anahtarı (2 saat geçerli, tek kurulum için):\n\n    " . implode('-', str_split($k, 6)) . "\n\n"
            . 'Tarayıcıda açın: ' . Ayar::metin('site.adres') . "/setup.php\nAyar klasörü: " . Ayar::dizin() . "\n";
        return 0;
    }

    private static function yonetici(string $ad): int
    {
        $y = Vt::satir('SELECT id FROM yoneticiler WHERE kullanici = ?', [$ad]);
        if ($y === null) {
            $olan = implode(', ', array_column(Vt::hepsi('SELECT kullanici FROM yoneticiler ORDER BY kullanici'), 'kullanici'));
            echo 'Böyle bir yönetici yok. Kayıtlı olanlar: ' . ($olan ?: '-') . "\n";
            return 1;
        }
        $sifre = substr(Kasa::jeton(), 0, 20);
        Vt::calistir('UPDATE yoneticiler SET sifre = ?, totp_gizli = NULL, totp_sayac = NULL, devre_disi = 0 WHERE id = ?', [Kasa::sifrele($sifre), $y['id']]);
        Vt::calistir('DELETE FROM yonetici_oturumlari WHERE yonetici_id = ?', [$y['id']]);
        Ayarlar::koy('izinli_ip', []);
        Sinir::hepsiniSifirla();
        Vt::ekle('islem_gunlugu', ['islem' => 'yonetici.kurtarma', 'hedef' => $ad, 'ip' => 'ssh', 'zaman' => Zaman::utc()]);
        echo "Yeni şifre: $sifre\nİki aşamalı doğrulama, IP kısıtı ve deneme sınırı kaldırıldı. Girince şifrenizi değiştirin.\n";
        return 0;
    }
}
