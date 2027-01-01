<?php
// İşlem günlüğünde kalmış kişisel metinler: CSV indirirken aranan üye adresi ve kayıtlı olmayan giriş adları.
// Artık yazılmıyorlar (Panel\Liste, Panel\Oturum).
return <<<'SQL'
UPDATE islem_gunlugu SET ayrinti = CONCAT('arama=var', SUBSTRING(ayrinti, LOCATE('&durum=', ayrinti)))
 WHERE islem = 'csv' AND hedef = 'uyeler' AND ayrinti LIKE 'q=_%' AND ayrinti NOT LIKE 'q=&%';
UPDATE islem_gunlugu g LEFT JOIN yoneticiler y ON y.kullanici = g.hedef SET g.hedef = NULL
 WHERE g.islem = 'giris.basarisiz' AND y.id IS NULL;
SQL;
