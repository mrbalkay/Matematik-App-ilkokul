<?php
// Varsayılan ayarlar. Kurulum sihirbazı (setup.php) asıl değerleri ayar.php dosyasına yazar;
// bu dosyayı değiştirmeyin, güncellemede yenilenir.
return [
    'vt' => ['sunucu' => 'localhost', 'port' => 3306, 'ad' => '', 'kullanici' => '', 'sifre' => ''],
    'site' => ['adres' => 'https://maths.balkay.net'],
    // Yasal sayfalarda görünen veri sorumlusu ve iletişim adresi
    'yasal' => ['ad' => '', 'adres' => '', 'eposta' => ''],
    // smtp_sunucu boşsa PHP mail() kullanılır
    'posta' => [
        'gonderen' => '', 'ad' => 'Matematik Macerası',
        'smtp_sunucu' => '', 'smtp_port' => 587, 'smtp_kullanici' => '', 'smtp_sifre' => '', 'smtp_guvenlik' => 'tls',
    ],
    // 32 baytlık anahtar (base64). Yedekler ve kuyruktaki e-postalar bununla şifrelenir; kaybolursa yedekler okunamaz.
    'gizli' => ['anahtar' => ''],
];
