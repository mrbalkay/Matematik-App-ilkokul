<?php
// Hazır bildirim metinleri (database/bildirimler.json). Sonradan panelde değiştirilir; bu adım yalnızca bir kez çalışır.
return static function (\PDO $pdo): void {
    $kayitlar = json_decode((string) file_get_contents(dirname(__DIR__) . '/bildirimler.json'), true, 8, JSON_THROW_ON_ERROR);
    $s = $pdo->prepare('INSERT IGNORE INTO bildirim_kaliplari (kod, baslik, metin, dilim, sira) VALUES (?, ?, ?, ?, ?)');
    foreach ($kayitlar as $i => $k) {
        $s->execute([$k['kod'], $k['baslik'], $k['metin'], $k['dilim'], $i + 1]);
    }
};
