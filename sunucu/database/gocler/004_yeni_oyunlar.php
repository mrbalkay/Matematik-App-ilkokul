<?php
// Üç yeni oyun: tahterevalli, şekil bahçesi ve saat kulesi.
return <<<'SQL'
ALTER TABLE olaylar MODIFY oyun ENUM('balon','meyve','tren','roket','pizza','dukkan','tahterevalli','sekil','saat') NULL;
ALTER TABLE gunluk_oyun MODIFY oyun ENUM('balon','meyve','tren','roket','pizza','dukkan','tahterevalli','sekil','saat') NOT NULL;
SQL;
