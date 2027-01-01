<?php
declare(strict_types=1);

namespace Matematik\Hizmet;

use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;

/** Hesap ve kullanım kaydı silme, saklama süresi temizliği. Geriye yalnızca kimseye bağlanamayan günlük toplamlar kalır. */
final class Silme
{
    /** Başarısız yönetim girişi denemeleri bu kadar gün durur (gizlilik metninde yazar) */
    public const DENEME_GUN = 30;

    /** Üyeyi, yedeğini, oturumlarını, kurulum bağlarını ve bağlı kurulumların kullanım kayıtlarını siler */
    public static function uye(int $id): void
    {
        $kurulumlar = array_map('intval', array_column(Vt::hepsi('SELECT DISTINCT kurulum_id FROM kurulum_uye WHERE uye_id = ?', [$id]), 'kurulum_id'));
        Vt::islem(static function () use ($id, $kurulumlar): void {
            Vt::calistir('DELETE FROM olaylar WHERE uye_id = ?', [$id]);
            foreach ($kurulumlar as $k) {
                // Aynı cihazda başka bir üyenin kayıtları varsa onlara dokunulmaz
                Vt::calistir('DELETE FROM olaylar WHERE kurulum_id = ? AND uye_id IS NULL', [$k]);
                Vt::calistir('DELETE FROM gunluk_kurulum WHERE kurulum_id = ?', [$k]);
                Vt::calistir('UPDATE kurulumlar SET acilis = 0, oyun = 0, saniye = 0 WHERE id = ?', [$k]);
            }
            // Silinen kişinin adresi yönetici günlüğünde de kalmaz
            Vt::calistir("UPDATE islem_gunlugu g JOIN uyeler u ON u.eposta = g.hedef SET g.hedef = CONCAT('üye ', u.id) WHERE u.id = ? AND g.islem LIKE 'uye.%'", [$id]);
            Vt::calistir('DELETE FROM uyeler WHERE id = ?', [$id]);
        });
    }

    /** Kurulumu ve bütün kullanım kayıtlarını siler; uygulama isterse yeni numarayla yeniden kaydolur */
    public static function kurulum(int $id): void
    {
        Vt::islem(static function () use ($id): void {
            Vt::calistir('DELETE FROM olaylar WHERE kurulum_id = ?', [$id]);
            Vt::calistir('DELETE FROM gunluk_kurulum WHERE kurulum_id = ?', [$id]);
            Vt::calistir('DELETE FROM kurulumlar WHERE id = ?', [$id]);
        });
    }

    /** Saklama süresi dolanları siler. @return array<string,int> tablo => silinen */
    public static function suresiDolanlar(): array
    {
        $sinir = (new \DateTimeImmutable(Zaman::gun()))->modify('-' . Ayarlar::saklamaAy() . ' months')->format('Y-m-d');
        $an = Zaman::gunBasi($sinir);
        // Bu süredir hiç açılmamış kurulumun kaydı da silinir
        return array_filter([
            'olaylar' => self::parcaParca('DELETE FROM olaylar WHERE gun < ?', [$sinir]),
            'gunluk_kurulum' => self::parcaParca('DELETE FROM gunluk_kurulum WHERE gun < ?', [$sinir]),
            'ziyaretler' => self::parcaParca('DELETE FROM ziyaretler WHERE gun < ?', [$sinir]),
            'kurulumlar' => self::parcaParca('DELETE FROM kurulumlar WHERE son < ?', [$an]),
            'islem_gunlugu' => self::parcaParca('DELETE FROM islem_gunlugu WHERE zaman < ?', [$an]),
            'giris_denemeleri' => self::parcaParca("DELETE FROM islem_gunlugu WHERE islem = 'giris.basarisiz' AND zaman < ?", [Zaman::utc(-self::DENEME_GUN * 86400)]),
            'ziyaret_tuzlari' => self::parcaParca('DELETE FROM ziyaret_tuzlari WHERE gun < ?', [Zaman::gun()]),
            'uye_oturumlari' => self::parcaParca('DELETE FROM uye_oturumlari WHERE bitis < UTC_TIMESTAMP()'),
            'yonetici_oturumlari' => self::parcaParca('DELETE FROM yonetici_oturumlari WHERE bitis < UTC_TIMESTAMP()'),
            'eposta_jetonlari' => self::parcaParca('DELETE FROM eposta_jetonlari WHERE bitis < UTC_TIMESTAMP()'),
            'hiz_siniri' => self::parcaParca('DELETE FROM hiz_siniri WHERE bitis < UTC_TIMESTAMP()'),
        ]);
    }

    /** Büyük tabloda uzun kilit tutmamak için beşer bin satır @param list<string> $p */
    private static function parcaParca(string $sql, array $p = []): int
    {
        $n = 0;
        do {
            $n += $s = Vt::calistir($sql . ' LIMIT 5000', $p)->rowCount();
        } while ($s === 5000);
        return $n;
    }
}
