<?php
declare(strict_types=1);

// Testlerin ortak araçları. Testler tests/calistir.php ile, boş bir veritabanında ve kendi php -S sunucusunda koşar.
const MM_KOK_TEST = __DIR__ . '/..';
require MM_KOK_TEST . '/src/baslat.php';

use Matematik\Cekirdek\Vt;
use Matematik\Panel\Totp;

/** @var array{gecti:int,kaldi:int} */
$GLOBALS['sonuc'] = ['gecti' => 0, 'kaldi' => 0];

function esit(mixed $beklenen, mixed $gelen, string $ad): void
{
    dogru($beklenen === $gelen, $ad, 'beklenen ' . var_export($beklenen, true) . ', gelen ' . var_export($gelen, true));
}

function dogru(bool $k, string $ad, string $ayrinti = ''): void
{
    $GLOBALS['sonuc'][$k ? 'gecti' : 'kaldi']++;
    if (!$k) {
        $yer = debug_backtrace(DEBUG_BACKTRACE_IGNORE_ARGS);
        $y = $yer[1]['function'] === 'esit' || ($yer[1]['file'] ?? '') === __FILE__ ? $yer[1] : $yer[0];
        echo "  KALDI: $ad ($ayrinti) @ " . basename((string) ($y['file'] ?? '')) . ':' . ($y['line'] ?? '') . "\n";
    }
}

function icerir(string $aranan, string $metin, string $ad): void
{
    dogru(str_contains($metin, $aranan), $ad, "'$aranan' yok: " . mb_substr(trim(strip_tags($metin)), 0, 160));
}

function bitir(): never
{
    ['gecti' => $g, 'kaldi' => $k] = $GLOBALS['sonuc'];
    echo '  ' . $g . ' geçti' . ($k > 0 ? ", $k KALDI" : '') . "\n";
    exit($k > 0 ? 1 : 0);
}

/** @return array{durum:int,govde:string,baslik:array<string,string>,cerez:array<string,string>,json:mixed} */
function istek(string $yontem, string $yol, mixed $govde = null, array $baslik = []): array
{
    $ch = curl_init((getenv('TEST_ADRES') ?: 'http://127.0.0.1:8098') . $yol);
    $b = [];
    $c = [];
    if ($govde instanceof stdClass || is_array($govde) && !array_key_exists('Form', $baslik)) {
        $baslik += ['Content-Type' => 'application/json'];
        $govde = json_encode($govde, JSON_UNESCAPED_UNICODE | JSON_PRESERVE_ZERO_FRACTION);
    } elseif (is_array($govde)) {
        $govde = http_build_query($govde);
    }
    // "Kaynak-IP": isteğin çıktığı adres (127.0.0.0/8); hız sınırlarını birden çok adresle denemek için
    $kaynak = $baslik['Kaynak-IP'] ?? null;
    unset($baslik['Form'], $baslik['Kaynak-IP']);
    curl_setopt_array($ch, [
        CURLOPT_CUSTOMREQUEST => $yontem, CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 60, CURLOPT_PROXY => '', CURLOPT_NOBODY => $yontem === 'HEAD',
        CURLOPT_HTTPHEADER => array_map(static fn ($k, $v): string => "$k: $v", array_keys($baslik), $baslik),
        CURLOPT_HEADERFUNCTION => static function ($_, string $s) use (&$b, &$c): int {
            if (preg_match('/^Set-Cookie: ([^=]+)=([^;]*)/i', $s, $m) === 1) {
                $c[$m[1]] = $m[2];
                $b['set-cookie'] = ($b['set-cookie'] ?? '') . trim($s) . "\n";
            } elseif (str_contains($s, ':')) {
                [$k, $v] = explode(':', $s, 2);
                $b[strtolower($k)] = trim($v);
            }
            return strlen($s);
        },
    ] + ($govde !== null ? [CURLOPT_POSTFIELDS => $govde] : []) + ($kaynak !== null ? [CURLOPT_INTERFACE => $kaynak] : []));
    $y = curl_exec($ch);
    if ($y === false) {
        throw new RuntimeException("$yontem $yol: " . curl_error($ch));
    }
    return ['durum' => (int) curl_getinfo($ch, CURLINFO_RESPONSE_CODE), 'govde' => (string) $y, 'baslik' => $b, 'cerez' => $c, 'json' => json_decode((string) $y, true)];
}

function api(string $yontem, string $yol, mixed $govde = null, ?string $jeton = null, ?string $uye = null): array
{
    return istek($yontem, '/api/v1' . $yol, $govde, ($jeton !== null ? ['Authorization' => "Bearer $jeton"] : []) + ($uye !== null ? ['X-Uye' => $uye] : []));
}

function uuid(): string
{
    $b = random_bytes(16);
    $b[6] = chr(ord($b[6]) & 0x0F | 0x40);
    $b[8] = chr(ord($b[8]) & 0x3F | 0x80);
    return vsprintf('%s%s-%s-%s-%s-%s%s%s', str_split(bin2hex($b), 4));
}

/** @return array{uuid:string,jeton:string} */
function kurulumAc(string $platform = 'ios', string $surum = '1.0.0'): array
{
    $u = uuid();
    $y = api('POST', '/kurulum', ['kurulum' => $u, 'platform' => $platform, 'surum' => $surum, 'dil' => 'tr', 'isletim' => $platform === 'ios' ? 'iOS 18' : 'Android 14', 'model_turu' => 'telefon']);
    return ['uuid' => $u, 'jeton' => (string) ($y['json']['jeton'] ?? '')];
}

/** @param array<string,mixed> $veri */
function olay(string $tur, array $veri = [], int $once = 0): array
{
    return ['no' => uuid(), 'tur' => $tur, 'zaman' => gmdate('Y-m-d\TH:i:s\Z', time() - $once), 'veri' => $veri === [] ? new stdClass() : $veri];
}

/** Konusu $konu ile başlayan son e-posta @return array{alici:string,konu:string,metin:string}|null */
function sonPosta(string $alici, string $konu = ''): ?array
{
    // E-posta yanıttan sonra gider
    for ($i = 0; $i < 30; $i++) {
        foreach (array_reverse(glob(getenv('MM_POSTA_DIZINI') . '/*.json') ?: []) as $d) {
            $p = json_decode((string) file_get_contents($d), true);
            if (($p['alici'] ?? '') === $alici && str_starts_with($p['konu'], $konu)) {
                unlink($d);
                return $p;
            }
        }
        usleep(100000);
    }
    return null;
}

function baglanti(?array $posta): string
{
    return preg_match('#https?://[^\s/]+(/\S+)#', (string) ($posta['metin'] ?? ''), $m) === 1 ? $m[1] : '';
}

/** Tarayıcı gibi davranan oturum: çerez ve CSRF taşır */
final class Tarayici
{
    /** @var array<string,string> */
    public array $cerez = [];
    public string $son = '';

    public function __construct(private readonly ?string $ip = null)
    {
    }

    public function git(string $yol): array
    {
        return $this->iste('GET', $yol);
    }

    public function yolla(string $yol, array $alan, ?string $csrf = null): array
    {
        $csrf ??= preg_match('/name="csrf" value="([^"]+)"/', $this->son, $m) === 1 ? $m[1] : '';
        return $this->iste('POST', $yol, ['csrf' => $csrf] + $alan);
    }

    private function iste(string $yontem, string $yol, ?array $govde = null): array
    {
        $b = $govde !== null ? ['Form' => 1, 'Origin' => getenv('TEST_ADRES')] : [];
        if ($this->ip !== null) {
            $b['Kaynak-IP'] = $this->ip;
        }
        if ($this->cerez !== []) {
            $b['Cookie'] = implode('; ', array_map(static fn ($k, $v): string => "$k=$v", array_keys($this->cerez), $this->cerez));
        }
        $y = istek($yontem, $yol, $govde, $b);
        $this->cerez = array_filter($y['cerez'] + $this->cerez, static fn (string $v): bool => $v !== '');
        if ($y['durum'] !== 303) {
            $this->son = $y['govde'];
        }
        return $y;
    }

    public static function yonetici(string $ad = 'deneme', string $sifre = 'cok-gizli-sifre'): self
    {
        Vt::calistir('INSERT IGNORE INTO yoneticiler (kullanici, sifre) VALUES (?, ?)', [$ad, \Matematik\Cekirdek\Kasa::sifrele($sifre)]);
        $t = new self();
        $t->git('/mathx/giris');
        $y = $t->yolla('/mathx/giris', ['kullanici' => $ad, 'sifre' => $sifre, 'kod' => '']);
        esit(303, $y['durum'], 'yönetici girişi');
        $t->git('/mathx');
        return $t;
    }
}
