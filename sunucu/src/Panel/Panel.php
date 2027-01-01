<?php
declare(strict_types=1);

namespace Matematik\Panel;

use Matematik\Cekirdek\Hata;

/** /mathx altını dağıtır. Bu adres sitenin hiçbir yerinde ve robots.txt'de geçmez. */
final class Panel
{
    public const KOK = '/mathx';

    private const SAYFALAR = [
        '' => Sayfalar\Ozet::class, 'acilislar' => Sayfalar\Acilislar::class, 'oyunlar' => Sayfalar\Oyunlar::class, 'kurulumlar' => Sayfalar\Kurulumlar::class,
        'uyeler' => Sayfalar\Uyeler::class, 'kodlar' => Sayfalar\Kodlar::class, 'ziyaretler' => Sayfalar\Ziyaretler::class, 'bildirimler' => Sayfalar\Bildirimler::class,
        'ayarlar' => Sayfalar\AyarSayfasi::class, 'yoneticiler' => Sayfalar\Yoneticiler::class, 'gunluk' => Sayfalar\IslemGunlugu::class,
    ];

    /** $yol: /mathx sonrası, "/" ile başlar */
    public static function calistir(string $yontem, string $yol): void
    {
        ob_start(null, 1 << 20);
        try {
            Oturum::ipDenetle();
            $parca = explode('/', trim($yol, '/'));
            $post = $yontem === 'POST';
            if ($parca === ['giris']) {
                $post ? Sayfalar\Giris::gonder() : Sayfalar\Giris::goster();
            } elseif (Oturum::yonetici() === null) {
                self::git('/giris');
            } else {
                if ($post) {
                    Oturum::csrfDenetle();
                }
                self::dagit($post, $parca);
            }
        } catch (Dur) {
            // yanıt hazır
        } catch (Hata $h) {
            Gorunum::mesaj('İşlem yapılamadı', $h->getMessage(), $h->durum);
        } catch (\Throwable $e) {
            error_log('[matematik] panel: ' . $e->getMessage() . ' @ ' . $e->getFile() . ':' . $e->getLine());
            ob_clean();
            Gorunum::mesaj('Sayfa hazırlanamadı', 'Ayrıntı sunucunun hata günlüğüne yazıldı.', 500);
        }
        if (ob_get_level() > 0) {
            ob_end_flush();
        }
    }

    /** @param list<string> $p */
    private static function dagit(bool $post, array $p): void
    {
        if ($post && $p === ['cikis']) {
            Oturum::cikis();
            self::git('/giris');
            return;
        }
        $sinif = self::SAYFALAR[$p[0]] ?? null;
        $id = isset($p[1]) && ctype_digit($p[1]) && strlen($p[1]) < 10 ? (int) $p[1] : null;
        $tamam = false;
        if ($sinif !== null) {
            if ($post && count($p) >= 2 && method_exists($sinif, 'yap')) {
                // /sayfa/islem ya da /sayfa/12/islem
                $tamam = $sinif::yap($id, (string) end($p)) !== false;
            } elseif (!$post && count($p) === 1) {
                $sinif::goster();
                $tamam = true;
            } elseif (!$post && count($p) === 2 && $id !== null && method_exists($sinif, 'ayrinti')) {
                $tamam = $sinif::ayrinti($id) !== false;
            }
        }
        if (!$tamam) {
            Gorunum::sayfa('', 'Sayfa bulunamadı', '<p>Kayıt silinmiş ya da adres yanlış olabilir.</p><p><a class="dugme" href="' . self::KOK . '">Özete dön</a></p>', '', 404);
        }
    }

    public static function git(string $yol): void
    {
        header('Cache-Control: no-store');
        header('Location: ' . self::KOK . $yol, true, 303);
    }

    /** $_POST'tan kırpılmış metin */
    public static function alan(string $ad): string
    {
        return is_string($_POST[$ad] ?? null) ? trim($_POST[$ad]) : '';
    }

    /** $_GET'ten izinli değer; değilse boş @param list<int|string> $izinli */
    public static function suz(string $ad, array $izinli): string
    {
        $d = is_string($_GET[$ad] ?? null) ? $_GET[$ad] : '';
        return in_array($d, array_map('strval', $izinli), true) ? $d : '';
    }
}
