// Dünyalar, adalar ve konular. Her sınıf bir dünya; ilk iki ada ücretsizdir, ötekiler sırayla açılır.

enum OyunTuru { balon, meyve, tren, roket, pizza, dukkan, tahterevalli, sekil, saat }

enum Konu {
  sayma('Sayma'),
  toplama('Toplama'),
  cikarma('Çıkarma'),
  oruntu('Örüntüler'),
  carpma('Çarpma'),
  bolme('Bölme'),
  kesir('Kesirler'),
  para('Paralarımız'),
  kiyas('Karşılaştırma'),
  sekil('Şekiller'),
  saat('Saatler');

  const Konu(this.ad);
  final String ad;
}

class Ada {
  const Ada(this.id, this.ad, this.oyun, this.konu, {this.ucretsiz = false});

  /// Kayıtta kullanılan kalıcı kimlik: "1-sayma"
  final String id;
  final String ad;
  final OyunTuru oyun;
  final Konu konu;
  final bool ucretsiz;

  int get sinif => int.parse(id.split('-').first);
}

class Dunya {
  const Dunya(this.sinif, this.ad, this.adalar);
  final int sinif;
  final String ad;
  final List<Ada> adalar;
}

const dunyalar = [
  Dunya(1, 'Meyve Adaları', [
    Ada('1-sayma', 'Sayma', OyunTuru.meyve, Konu.sayma, ucretsiz: true),
    Ada('1-toplama', 'Toplama', OyunTuru.balon, Konu.toplama, ucretsiz: true),
    Ada('1-cikarma', 'Çıkarma', OyunTuru.balon, Konu.cikarma),
    Ada('1-oruntu', 'Örüntüler', OyunTuru.tren, Konu.oruntu),
    Ada('1-kesir', 'Bütün ve yarım', OyunTuru.pizza, Konu.kesir),
    Ada('1-para', 'Paralarımız', OyunTuru.dukkan, Konu.para),
    Ada('1-kiyas', 'Karşılaştırma', OyunTuru.tahterevalli, Konu.kiyas),
    Ada('1-sekil', 'Şekiller', OyunTuru.sekil, Konu.sekil),
    Ada('1-saat', 'Saatler', OyunTuru.saat, Konu.saat),
  ]),
  Dunya(2, 'Tren Vadisi', [
    Ada('2-oruntu', 'Ritmik sayma', OyunTuru.tren, Konu.oruntu, ucretsiz: true),
    Ada('2-toplama', 'Toplama', OyunTuru.balon, Konu.toplama, ucretsiz: true),
    Ada('2-cikarma', 'Çıkarma', OyunTuru.balon, Konu.cikarma),
    Ada('2-carpma', 'Çarpma', OyunTuru.roket, Konu.carpma),
    Ada('2-kesir', 'Yarım ve çeyrek', OyunTuru.pizza, Konu.kesir),
    Ada('2-para', 'Alışveriş', OyunTuru.dukkan, Konu.para),
    Ada('2-kiyas', 'Karşılaştırma', OyunTuru.tahterevalli, Konu.kiyas),
    Ada('2-sekil', 'Şekiller', OyunTuru.sekil, Konu.sekil),
    Ada('2-saat', 'Saatler', OyunTuru.saat, Konu.saat),
  ]),
  Dunya(3, 'Yıldız Üssü', [
    Ada('3-carpma', 'Çarpma', OyunTuru.roket, Konu.carpma, ucretsiz: true),
    Ada('3-toplama', 'Toplama', OyunTuru.balon, Konu.toplama, ucretsiz: true),
    Ada('3-cikarma', 'Çıkarma', OyunTuru.balon, Konu.cikarma),
    Ada('3-bolme', 'Bölme', OyunTuru.roket, Konu.bolme),
    Ada('3-kesir', 'Kesirler', OyunTuru.pizza, Konu.kesir),
    Ada('3-para', 'Alışveriş', OyunTuru.dukkan, Konu.para),
    Ada('3-kiyas', 'Karşılaştırma', OyunTuru.tahterevalli, Konu.kiyas),
    Ada('3-sekil', 'Şekiller ve cisimler', OyunTuru.sekil, Konu.sekil),
    Ada('3-saat', 'Saatler', OyunTuru.saat, Konu.saat),
  ]),
  Dunya(4, 'Buluş Şehri', [
    Ada('4-toplama', 'Büyük toplama', OyunTuru.balon, Konu.toplama, ucretsiz: true),
    Ada('4-cikarma', 'Büyük çıkarma', OyunTuru.balon, Konu.cikarma, ucretsiz: true),
    Ada('4-carpma', 'Çarpma', OyunTuru.roket, Konu.carpma),
    Ada('4-bolme', 'Bölme', OyunTuru.roket, Konu.bolme),
    Ada('4-kesir', 'Kesirler', OyunTuru.pizza, Konu.kesir),
    Ada('4-oruntu', 'Sayı örüntüleri', OyunTuru.tren, Konu.oruntu),
    Ada('4-kiyas', 'Büyük sayılar', OyunTuru.tahterevalli, Konu.kiyas),
    Ada('4-sekil', 'Açılar ve çevre', OyunTuru.sekil, Konu.sekil),
    Ada('4-saat', 'Zaman hesabı', OyunTuru.saat, Konu.saat),
  ]),
];

Dunya dunyaBul(int sinif) => dunyalar.firstWhere((d) => d.sinif == sinif, orElse: () => dunyalar.first);
Ada adaBul(String id) => dunyalar.expand((d) => d.adalar).firstWhere((a) => a.id == id);
