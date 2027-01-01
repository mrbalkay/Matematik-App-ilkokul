<?php
// Temel şema. Tarih-saatler UTC; "gun" sütunları Türkiye günüdür.
return <<<'SQL'
CREATE TABLE yoneticiler (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  kullanici VARCHAR(40) NOT NULL UNIQUE,
  sifre VARCHAR(255) NOT NULL,
  totp_gizli VARCHAR(64) NULL,
  totp_sayac BIGINT UNSIGNED NULL,
  devre_disi TINYINT(1) NOT NULL DEFAULT 0,
  son_giris DATETIME NULL,
  olusturma DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE yonetici_oturumlari (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  yonetici_id INT UNSIGNED NOT NULL,
  jeton_ozet BINARY(32) NOT NULL UNIQUE,
  csrf CHAR(43) NOT NULL,
  olusturma DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  bitis DATETIME NOT NULL,
  KEY yonetici (yonetici_id),
  CONSTRAINT yo_yonetici FOREIGN KEY (yonetici_id) REFERENCES yoneticiler (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE islem_gunlugu (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  yonetici_id INT UNSIGNED NULL,
  islem VARCHAR(60) NOT NULL,
  hedef VARCHAR(190) NULL,
  ayrinti VARCHAR(1000) NULL,
  ip VARCHAR(45) NOT NULL DEFAULT '',
  zaman DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY zaman (zaman),
  CONSTRAINT ig_yonetici FOREIGN KEY (yonetici_id) REFERENCES yoneticiler (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE hiz_siniri (
  anahtar BINARY(32) NOT NULL PRIMARY KEY,
  sayi INT UNSIGNED NOT NULL,
  bitis DATETIME NOT NULL,
  KEY bitis (bitis)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE ayarlar (
  ad VARCHAR(60) NOT NULL PRIMARY KEY,
  deger TEXT NOT NULL,
  guncelleme DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Üye ebeveyndir. Çocuğa ait bilgi bu tabloda yoktur.
-- pro_kaynak: kod, yonetici (sonraki aşamada apple, google)
CREATE TABLE uyeler (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  eposta VARCHAR(190) NOT NULL UNIQUE,
  sifre VARCHAR(255) NOT NULL,
  dogrulandi DATETIME NULL,
  metin_surumu VARCHAR(20) NOT NULL,
  onay DATETIME NOT NULL,
  pro_bitis DATETIME NULL,
  pro_kaynak VARCHAR(12) NULL,
  askida TINYINT(1) NOT NULL DEFAULT 0,
  son_giris DATETIME NULL,
  olusturma DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY olusturma (olusturma),
  KEY pro_bitis (pro_bitis)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE uye_oturumlari (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  uye_id INT UNSIGNED NOT NULL,
  jeton_ozet BINARY(32) NOT NULL UNIQUE,
  olusturma DATETIME NOT NULL,
  son_kullanim DATETIME NOT NULL,
  bitis DATETIME NOT NULL,
  KEY uye (uye_id),
  KEY bitis (bitis),
  CONSTRAINT uo_uye FOREIGN KEY (uye_id) REFERENCES uyeler (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- E-postayla gönderilen tek kullanımlık bağlantılar. tur: dogrula, sifre, sil
CREATE TABLE eposta_jetonlari (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  uye_id INT UNSIGNED NOT NULL,
  tur VARCHAR(10) NOT NULL,
  jeton_ozet BINARY(32) NOT NULL UNIQUE,
  bitis DATETIME NOT NULL,
  KEY uye_tur (uye_id, tur),
  KEY bitis (bitis),
  CONSTRAINT ej_uye FOREIGN KEY (uye_id) REFERENCES uyeler (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- kutu: alıcı, konu ve metin şifrelidir; gönderilince silinir
CREATE TABLE posta_kuyrugu (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  kutu BLOB NOT NULL,
  deneme TINYINT UNSIGNED NOT NULL DEFAULT 0,
  sonraki DATETIME NOT NULL,
  olusturma DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY sonraki (sonraki)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- İlerleme yedeği: çocukların takma adlarını içerir, şifreli durur, panelde gösterilmez
CREATE TABLE yedekler (
  uye_id INT UNSIGNED NOT NULL PRIMARY KEY,
  surum INT UNSIGNED NOT NULL,
  kutu MEDIUMBLOB NOT NULL,
  guncelleme DATETIME NOT NULL,
  CONSTRAINT ye_uye FOREIGN KEY (uye_id) REFERENCES uyeler (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE uyelik_kodlari (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  kod VARCHAR(20) CHARACTER SET ascii NOT NULL UNIQUE,
  gun SMALLINT UNSIGNED NOT NULL,
  hak INT UNSIGNED NOT NULL DEFAULT 1,
  kullanilan INT UNSIGNED NOT NULL DEFAULT 0,
  son_tarih DATETIME NULL,
  devre_disi TINYINT(1) NOT NULL DEFAULT 0,
  aciklama VARCHAR(120) NOT NULL DEFAULT '',
  olusturma DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE kod_kullanimlari (
  kod_id INT UNSIGNED NOT NULL,
  uye_id INT UNSIGNED NOT NULL,
  zaman DATETIME NOT NULL,
  PRIMARY KEY (kod_id, uye_id),
  KEY uye (uye_id),
  CONSTRAINT kk_kod FOREIGN KEY (kod_id) REFERENCES uyelik_kodlari (id) ON DELETE CASCADE,
  CONSTRAINT kk_uye FOREIGN KEY (uye_id) REFERENCES uyeler (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Kurulum: uygulamanın ürettiği rastgele numara. Cihaz ya da reklam kimliği değildir.
CREATE TABLE kurulumlar (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  uuid BINARY(16) NOT NULL UNIQUE,
  jeton_ozet BINARY(32) NOT NULL UNIQUE,
  platform ENUM('android','ios','web') NOT NULL,
  surum VARCHAR(20) CHARACTER SET ascii NOT NULL,
  dil VARCHAR(5) CHARACTER SET ascii NOT NULL,
  isletim VARCHAR(20) NOT NULL,
  model_turu ENUM('telefon','tablet','web') NOT NULL,
  uye_id INT UNSIGNED NULL,
  acilis INT UNSIGNED NOT NULL DEFAULT 0,
  oyun INT UNSIGNED NOT NULL DEFAULT 0,
  saniye INT UNSIGNED NOT NULL DEFAULT 0,
  ilk DATETIME NOT NULL,
  son DATETIME NOT NULL,
  KEY son (son),
  KEY ilk (ilk),
  KEY uye (uye_id),
  CONSTRAINT ku_uye FOREIGN KEY (uye_id) REFERENCES uyeler (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Kurulumun hangi zaman aralığında hangi üyeye bağlı olduğu: olayın üye/üyesiz ayrımı bundan çıkar
CREATE TABLE kurulum_uye (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  kurulum_id INT UNSIGNED NOT NULL,
  uye_id INT UNSIGNED NOT NULL,
  oturum_id BIGINT UNSIGNED NOT NULL,
  baslangic DATETIME NOT NULL,
  bitis DATETIME NULL,
  KEY oturum (oturum_id),
  KEY kurulum (kurulum_id, baslangic),
  KEY uye (uye_id),
  CONSTRAINT kuu_kurulum FOREIGN KEY (kurulum_id) REFERENCES kurulumlar (id) ON DELETE CASCADE,
  CONSTRAINT kuu_uye FOREIGN KEY (uye_id) REFERENCES uyeler (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Ham olaylar. liste: 1 açılış, 2 biten ya da bırakılan oyun, 0 diğer (paneldeki listelerin dizini).
-- Yabancı anahtar yoktur; silme işleri Hizmet\Silme ve cron/gorev.php içindedir.
CREATE TABLE olaylar (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  kurulum_id INT UNSIGNED NOT NULL,
  no BINARY(16) NOT NULL,
  liste TINYINT UNSIGNED NOT NULL,
  tur ENUM('acilis','oturum','oyun_basladi','oyun_bitti','oyun_birakildi','profil_eklendi','bildirim_izni','bildirim_acildi','sayfa') NOT NULL,
  zaman DATETIME NOT NULL,
  gun DATE NOT NULL,
  uye TINYINT(1) NOT NULL,
  uye_id INT UNSIGNED NULL,
  platform ENUM('android','ios','web') NOT NULL,
  surum VARCHAR(20) CHARACTER SET ascii NOT NULL,
  ada VARCHAR(24) CHARACTER SET ascii NULL,
  oyun ENUM('balon','meyve','tren','roket','pizza','dukkan') NULL,
  sinif TINYINT UNSIGNED NULL,
  yildiz TINYINT UNSIGNED NULL,
  dogru SMALLINT UNSIGNED NULL,
  yanlis SMALLINT UNSIGNED NULL,
  soru SMALLINT UNSIGNED NULL,
  saniye INT UNSIGNED NULL,
  deger VARCHAR(40) CHARACTER SET ascii NULL,
  UNIQUE KEY tekil (kurulum_id, no),
  KEY kurulum_zaman (kurulum_id, zaman),
  KEY liste_zaman (liste, zaman),
  KEY gun (gun),
  KEY uye_zaman (uye_id, zaman)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Günlük toplamlar: olay gelirken güncellenir, kişiye ya da kuruluma bağlanamaz, süresiz kalır
CREATE TABLE gunluk (
  gun DATE NOT NULL PRIMARY KEY,
  acilis INT UNSIGNED NOT NULL DEFAULT 0,
  acilis_uye INT UNSIGNED NOT NULL DEFAULT 0,
  aktif INT UNSIGNED NOT NULL DEFAULT 0,
  yeni_kurulum INT UNSIGNED NOT NULL DEFAULT 0,
  yeni_uye INT UNSIGNED NOT NULL DEFAULT 0,
  oyun INT UNSIGNED NOT NULL DEFAULT 0,
  oyun_uyesiz INT UNSIGNED NOT NULL DEFAULT 0,
  oyun_saniye INT UNSIGNED NOT NULL DEFAULT 0,
  oturum_saniye INT UNSIGNED NOT NULL DEFAULT 0,
  ziyaret INT UNSIGNED NOT NULL DEFAULT 0,
  ziyaret_tekil INT UNSIGNED NOT NULL DEFAULT 0,
  ziyaret_bot INT UNSIGNED NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE gunluk_oyun (
  gun DATE NOT NULL,
  ada VARCHAR(24) CHARACTER SET ascii NOT NULL,
  oyun ENUM('balon','meyve','tren','roket','pizza','dukkan') NOT NULL,
  uye TINYINT(1) NOT NULL,
  sinif TINYINT UNSIGNED NOT NULL,
  basladi INT UNSIGNED NOT NULL DEFAULT 0,
  bitti INT UNSIGNED NOT NULL DEFAULT 0,
  birakildi INT UNSIGNED NOT NULL DEFAULT 0,
  yildiz INT UNSIGNED NOT NULL DEFAULT 0,
  dogru INT UNSIGNED NOT NULL DEFAULT 0,
  yanlis INT UNSIGNED NOT NULL DEFAULT 0,
  saniye INT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (gun, ada, oyun, uye)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Ada kaçıncı soruda bırakıldı
CREATE TABLE gunluk_birakma (
  gun DATE NOT NULL,
  ada VARCHAR(24) CHARACTER SET ascii NOT NULL,
  soru SMALLINT UNSIGNED NOT NULL,
  sayi INT UNSIGNED NOT NULL,
  PRIMARY KEY (gun, ada, soru)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Küçük kırılımlar. tur: platform, surum, kaynak, sayfa, bildirim, izin, sinif, karakter
CREATE TABLE gunluk_sayac (
  gun DATE NOT NULL,
  tur VARCHAR(12) CHARACTER SET ascii NOT NULL,
  deger VARCHAR(40) CHARACTER SET ascii NOT NULL,
  sayi INT UNSIGNED NOT NULL,
  PRIMARY KEY (gun, tur, deger)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Dönemlik aktif kurulum sayımı için. Ham olaylarla birlikte silinir.
CREATE TABLE gunluk_kurulum (
  gun DATE NOT NULL,
  kurulum_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (gun, kurulum_id),
  KEY kurulum (kurulum_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Site ziyaretleri. ziyaretci: günlük tuzla özet; tuz gün bitince silinir, IP'ye dönülemez
CREATE TABLE ziyaret_tuzlari (
  gun DATE NOT NULL PRIMARY KEY,
  tuz BINARY(32) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE ziyaretler (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  no BINARY(16) NOT NULL UNIQUE,
  gun DATE NOT NULL,
  zaman DATETIME NOT NULL,
  ziyaretci BINARY(16) NOT NULL,
  yol VARCHAR(60) NOT NULL,
  kaynak VARCHAR(190) NULL,
  cihaz ENUM('telefon','tablet','bilgisayar','diger') NOT NULL,
  tarayici VARCHAR(20) NOT NULL,
  isletim VARCHAR(20) NOT NULL,
  bot VARCHAR(30) NULL,
  insan TINYINT(1) NOT NULL DEFAULT 0,
  KEY gun_ziyaretci (gun, ziyaretci, insan),
  KEY zaman (zaman)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE bildirim_kaliplari (
  kod VARCHAR(40) CHARACTER SET ascii NOT NULL PRIMARY KEY,
  baslik VARCHAR(60) NOT NULL,
  metin VARCHAR(160) NOT NULL,
  dilim ENUM('sabah','ogleden_sonra','aksam','herhangi') NOT NULL,
  etkin TINYINT(1) NOT NULL DEFAULT 1,
  sira SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  guncelleme DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
SQL;
