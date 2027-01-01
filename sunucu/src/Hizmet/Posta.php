<?php
declare(strict_types=1);

namespace Matematik\Hizmet;

use Matematik\Cekirdek\Ayar;
use Matematik\Cekirdek\Ertelenen;
use Matematik\Cekirdek\Kasa;
use Matematik\Cekirdek\Vt;
use Matematik\Cekirdek\Zaman;

/** E-posta kuyruğu: yanıttan sonra hemen denenir, olmazsa cron en çok 6 kez (yaklaşık bir gün) yeniden dener. */
final class Posta
{
    private const BEKLE = [300, 900, 3600, 14400, 43200];

    public static function gonder(string $alici, string $konu, string $metin): void
    {
        $metin .= "\n\nMatematik Macerası\n" . Ayar::metin('site.adres') . "\n";
        $kutu = Kasa::kilitle((string) json_encode([$alici, $konu, $metin], JSON_UNESCAPED_UNICODE), 'posta');
        $id = Vt::ekle('posta_kuyrugu', ['kutu' => $kutu, 'sonraki' => Zaman::utc()]);
        Ertelenen::ekle(static fn () => self::isle($id));
    }

    /** Bekleyen e-postaları gönderir. @return array{0:int,1:int} [giden, kalan] */
    public static function isle(?int $id = null): array
    {
        $giden = $kalan = 0;
        $satirlar = $id === null
            ? Vt::hepsi('SELECT id, kutu, deneme FROM posta_kuyrugu WHERE sonraki <= UTC_TIMESTAMP() ORDER BY id LIMIT 50')
            : Vt::hepsi('SELECT id, kutu, deneme FROM posta_kuyrugu WHERE id = ?', [$id]);
        foreach ($satirlar as $r) {
            // Satırı sahiplen: aynı anda çalışan başka bir süreç aynı e-postayı göndermesin
            $bekle = self::BEKLE[(int) $r['deneme']] ?? null;
            $al = Vt::calistir(
                'UPDATE posta_kuyrugu SET deneme = deneme + 1, sonraki = ? WHERE id = ? AND deneme = ?',
                [Zaman::utc($bekle ?? 86400), $r['id'], $r['deneme']]
            );
            if ($al->rowCount() !== 1) {
                continue;
            }
            try {
                [$alici, $konu, $metin] = json_decode(Kasa::ac((string) $r['kutu'], 'posta'), true, 4, JSON_THROW_ON_ERROR);
                self::yolla($alici, $konu, $metin);
                $giden++;
                Vt::calistir('DELETE FROM posta_kuyrugu WHERE id = ?', [$r['id']]);
            } catch (\Throwable $e) {
                $kalan++;
                error_log('[matematik] e-posta gönderilemedi: ' . $e->getMessage());
                if ($bekle === null) {
                    Vt::calistir('DELETE FROM posta_kuyrugu WHERE id = ?', [$r['id']]);
                }
            }
        }
        return [$giden, $kalan];
    }

    /** Hemen gönderir; olmazsa istisna */
    public static function yolla(string $alici, string $konu, string $metin): void
    {
        $gonderen = Ayar::metin('posta.gonderen');
        $alan = (string) parse_url(Ayar::metin('site.adres'), PHP_URL_HOST) ?: 'localhost';
        $b64 = static fn (string $s): string => '=?UTF-8?B?' . base64_encode($s) . '?=';
        $basliklar = [
            'From: ' . $b64(Ayar::metin('posta.ad')) . " <$gonderen>",
            'MIME-Version: 1.0',
            'Content-Type: text/plain; charset=UTF-8',
            'Content-Transfer-Encoding: base64',
            'Auto-Submitted: auto-generated',
        ];
        $govde = rtrim(chunk_split(base64_encode($metin)));

        // Yalnızca testler: e-posta dosyaya yazılır
        $dizin = Ayar::metin('posta.dizin');
        if ($dizin !== '') {
            file_put_contents(sprintf('%s/%.6f-%s.json', $dizin, microtime(true), bin2hex(random_bytes(3))), json_encode(compact('alici', 'konu', 'metin'), JSON_UNESCAPED_UNICODE));
            return;
        }
        if (Ayar::metin('posta.smtp_sunucu') === '') {
            $zarf = filter_var($gonderen, FILTER_VALIDATE_EMAIL) ? '-f' . $gonderen : '';
            if (!mail($alici, $b64($konu), $govde, implode("\r\n", $basliklar), $zarf)) {
                throw new \RuntimeException('mail() başarısız.');
            }
            return;
        }
        self::smtp($gonderen, $alici, [
            "To: <$alici>", 'Subject: ' . $b64($konu), 'Date: ' . date('r'), 'Message-ID: <' . bin2hex(random_bytes(12)) . "@$alan>", ...$basliklar,
        ], $govde);
    }

    /** PHP'nin uyarılarını (ör. sertifika adı uyuşmuyor) günlüğe değil $neden'e yazar: hata iletisinde görünsün */
    private static function uyarili(callable $is, ?string &$neden): mixed
    {
        $u = [];
        set_error_handler(static function (int $no, string $m) use (&$u): bool {
            $u[] = trim((string) preg_replace('/^\w+\(\): /', '', $m));
            return true;
        });
        try {
            return $is();
        } finally {
            restore_error_handler();
            $neden = implode(' ', $u);
        }
    }

    /** @param list<string> $basliklar */
    private static function smtp(string $gonderen, string $alici, array $basliklar, string $govde): void
    {
        $guvenlik = Ayar::metin('posta.smtp_guvenlik');
        $adres = ($guvenlik === 'ssl' ? 'ssl://' : 'tcp://') . Ayar::metin('posta.smtp_sunucu') . ':' . (int) Ayar::al('posta.smtp_port', 587);
        $fp = self::uyarili(static fn () => stream_socket_client($adres, $no, $hata, 10), $neden);
        if ($fp === false) {
            throw new \RuntimeException('SMTP bağlantısı kurulamadı: ' . ($neden ?: $hata));
        }
        stream_set_timeout($fp, 15);
        $komut = static function (?string $c, int ...$beklenen) use ($fp): void {
            if ($c !== null) {
                fwrite($fp, $c . "\r\n");
            }
            $y = '';
            while (($s = fgets($fp, 1024)) !== false) {
                $y .= $s;
                if (($s[3] ?? ' ') !== '-') {
                    break;
                }
            }
            if (!in_array((int) substr($y, 0, 3), $beklenen, true)) {
                throw new \RuntimeException('SMTP: ' . trim($y));
            }
        };
        try {
            $ehlo = 'EHLO ' . (gethostname() ?: 'localhost');
            $komut(null, 220);
            $komut($ehlo, 250);
            if ($guvenlik === 'tls') {
                $komut('STARTTLS', 220);
                if (self::uyarili(static fn () => stream_socket_enable_crypto($fp, true, STREAM_CRYPTO_METHOD_TLS_CLIENT), $neden) !== true) {
                    throw new \RuntimeException('SMTP: STARTTLS başarısız. ' . $neden);
                }
                $komut($ehlo, 250);
            }
            if (Ayar::metin('posta.smtp_kullanici') !== '') {
                $komut('AUTH LOGIN', 334);
                $komut(base64_encode(Ayar::metin('posta.smtp_kullanici')), 334);
                $komut(base64_encode(Ayar::metin('posta.smtp_sifre')), 235);
            }
            $komut("MAIL FROM:<$gonderen>", 250);
            $komut("RCPT TO:<$alici>", 250, 251);
            $komut('DATA', 354);
            $komut(implode("\r\n", $basliklar) . "\r\n\r\n" . $govde . "\r\n.", 250);
            fwrite($fp, "QUIT\r\n");
        } finally {
            fclose($fp);
        }
    }
}
