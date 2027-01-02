// Soru üretimi: arayüzden bağımsız, tohumlanabilir Random ile denenebilir.
//
// Alanların oyuna göre anlamı:
//   balon  : a (+|-) b, secenekler sayılar, cevap sonuç
//   meyve  : topla == false -> ağaçta a meyve var, secenekler sayılar, cevap a
//            topla == true  -> sepete a meyve konur (ağaçta b meyve var), secenekler boş
//   tren   : dizi (boş vagon dahil doğru değerleriyle), a = boş vagonun sırası, secenekler sayılar, cevap dizi[a]
//   roket  : carpma: a sıra × b yıldız; bolme: a yıldız b rokete eşit paylaşılır; secenekler sayılar, cevap sonuç
//   pizza  : a / b kesri. topla == false -> tabakta b dilimin a tanesi duruyor, kaçta kaçı kaldı; secenekler pay değerleri, cevap a
//            topla == true  -> pizzanın a/b kadarını tabağa taşı, secenekler boş
//            dizi[0]: pizza çeşidi (pizzaCesitleri sırası), malzeme çizimi buna göre değişir
//   dukkan : fiyat a lira; secenekler tezgâhtaki para değerleri (tekrar kullanılabilir), toplamı a olmalı
//   tahterevalli : dizi karşılaştırılacak sayılar, b görev (KiyasGorevi sırası), a ilk dokunulacak sayı;
//            topla == false -> iki sayıdan birine dokunulur, topla == true -> sayılar sırayla dizilir
//   sekil  : b görev (SekilGorevi sırası). bul: dizi sahnedeki şekiller (Sekil sırası), a aranan; hepsine dokunulur (topla).
//            kenar, kose: a gösterilen şekil; cevre: dizi [en, boy] santimetre; secenekler sayılar
//   saat   : zaman dakika olarak (saat*60+dakika, saat 1..12). a gösterilen ya da kurulacak zaman, b dakika adımı.
//            topla == true -> saat kurulur; dizi [a, süre] doluysa süre sonraki zaman sorulur; secenekler zamanlar

import 'dart:math';

import 'mufredat.dart';

class Soru {
  const Soru({
    required this.oyun,
    required this.konu,
    required this.yazi,
    required this.okunus,
    required this.ipucu,
    this.ipucuOkunus,
    this.dogruSoz,
    required this.cevap,
    this.a = 0,
    this.b = 0,
    this.secenekler = const [],
    this.dizi = const [],
    this.topla = false,
  });

  final OyunTuru oyun;
  final Konu konu;

  /// Ekranda görünen soru
  final String yazi;

  /// Seslendirilen soru (işaretler sözcük olarak)
  final String okunus;
  final String ipucu;
  final String? ipucuOkunus;

  /// Doğru yanıttan sonra övgü yerine söylenen: okunan saat gibi
  final String? dogruSoz;
  final int cevap;
  final int a;
  final int b;
  final List<int> secenekler;
  final List<int> dizi;

  /// Seçmek yerine toplama, taşıma görevi
  final bool topla;

  bool get bolme => konu == Konu.bolme;

  /// Çocuğun gözünde sorunun kendisi. Ağaçtaki toplam elma, satılan ürün, pizza çeşidi gibi süsler sayılmaz.
  String get gorev => '$yazi|$a|${oyun == OyunTuru.pizza ? b : ''}|${switch (oyun) { OyunTuru.tren || OyunTuru.tahterevalli || OyunTuru.sekil || OyunTuru.saat => dizi, _ => '' }}|$topla#';
  String get imza => oyun == OyunTuru.pizza ? '$gorev$dizi' : gorev;

  static const _tamOldu = 'Tam oldu. Şimdi Tamam’a dokun.';

  /// Yanlıştan sonraki ipucu, tabakta [konan] dilim varken
  String dilimIpucu(int konan) {
    if (konan == 0) return ipucu;
    if (konan == a) return _tamOldu;
    return konan > a ? 'Fazla oldu. ${konan - a} dilimi geri al.' : 'Tabakta $a dilim olmalı. ${a - konan} dilim daha taşı.';
  }

  /// Yanlıştan sonraki ipucu, tezgâhta [konan] paralar varken; tezgâha en çok [enCok] para sığar
  String paraIpucu(List<int> konan, {required int enCok}) {
    if (konan.isEmpty) return ipucu;
    final kalan = a - konan.fold(0, (t, p) => t + p);
    if (kalan == 0) return _tamOldu;
    if (kalan < 0) {
      // Fazlayı karşılayan en küçük para; yoksa en büyüğü
      final sirali = [...konan]..sort();
      return 'Fazla oldu. ${sirali.firstWhere((p) => p >= -kalan, orElse: () => sirali.last)} lirayı geri al.';
    }
    if (konan.length >= enCok) return 'Tezgâh doldu. Küçük paraları geri al, büyük para koy.';
    final en = secenekler.where((p) => p <= kalan).reduce(max);
    return en == kalan ? '$kalan lira daha koy, sonra Tamam’a dokun.' : '$kalan lira daha gerek. Önce $en lira koy.';
  }
}

/// Üleştirme sayısı, ekranda rakamla: 2’şer, 6’şar, 9’ar
String ulestirme(int n) => '$n’${const ['', 'er', 'şer', 'er', 'er', 'er', 'şar', 'şer', 'er', 'ar', 'ar'][n]}';

enum KiyasGorevi { buyuk, kucuk, artan, azalan }

enum SekilGorevi { bul, kenar, kose, cevre }

enum Sekil {
  daire('daireleri', 0, 'Dairenin köşesi yoktur, yuvarlaktır.'),
  ucgen('üçgenleri', 3, 'Üçgenin üç kenarı vardır.'),
  kare('kareleri', 4, 'Karenin dört kenarı da eşittir.'),
  dikdortgen('dikdörtgenleri', 4, 'Dikdörtgenin iki kenarı uzun, iki kenarı kısadır.'),
  besgen('beşgenleri', 5, 'Beşgenin beş kenarı vardır.'),
  altigen('altıgenleri', 6, 'Altıgenin altı kenarı vardır.'),
  kup('küpleri', 0, 'Küp, oyun zarına benzer.'),
  kure('küreleri', 0, 'Küre, top gibi yuvarlaktır.'),
  silindir('silindirleri', 0, 'Silindir, konserve kutusuna benzer.'),
  koni('konileri', 0, 'Koni, dondurma külahına benzer.'),
  darAci('dar açıları', 0, 'Dar açı, dik açıdan küçüktür.'),
  dikAci('dik açıları', 0, 'Dik açı, kitabın köşesine benzer.'),
  genisAci('geniş açıları', 0, 'Geniş açı, dik açıdan büyüktür.');

  const Sekil(this.cogul, this.kenar, this.tarif);

  /// "Bütün … bul" cümlesindeki hâli
  final String cogul;
  final int kenar;
  final String tarif;

  bool get cisim => index >= kup.index && index <= koni.index;
  bool get aci => index >= darAci.index;
}

/// Zamanı 1.00 ile 12.59 arasına getirir
int saatDuzelt(int z) => (z - 60) % 720 + 60;

/// 7.05
String saatYazisi(int z) => '${z ~/ 60}.${'${z % 60}'.padLeft(2, '0')}';

const _saatler = ['', 'bir', 'iki', 'üç', 'dört', 'beş', 'altı', 'yedi', 'sekiz', 'dokuz', 'on', 'on bir', 'on iki'];
const _gosterilen = ['', 'biri', 'ikiyi', 'üçü', 'dördü', 'beşi', 'altıyı', 'yediyi', 'sekizi', 'dokuzu', 'onu', 'on biri', 'on ikiyi'];
const _saatlere = ['', 'bire', 'ikiye', 'üçe', 'dörde', 'beşe', 'altıya', 'yediye', 'sekize', 'dokuza', 'ona', 'on bire', 'on ikiye'];
const _dakikalar = {5: 'beş', 10: 'on', 15: 'çeyrek', 20: 'yirmi', 25: 'yirmi beş'};

/// "Saat yediyi çeyrek geçiyor."
String saatSozu(int z) {
  final h = z ~/ 60, m = z % 60;
  if (m == 0) return 'Saat ${_saatler[h]}.';
  if (m == 30) return 'Saat ${_saatler[h]} buçuk.';
  return m < 30 ? 'Saat ${_gosterilen[h]} ${_dakikalar[m]} geçiyor.' : 'Saat ${_saatlere[h % 12 + 1]} ${_dakikalar[60 - m]} var.';
}

/// Doğru yanıttan sonra Elif Öğretmen'in söylediği, ekranda da yazan övgüler
const ovguler = ['Harika, doğru buldun!', 'Süpersin!', 'Çok güzel!', 'Aferin sana!', 'Başardın!', 'Muhteşem!'];

const _tamam = 'Bitince Tamam’a dokun.';

const pizzaCesitleri = ['domatesli', 'mantarlı', 'mısırlı', 'zeytinli'];

/// En yüksek zorluk basamağı (0 en kolay)
const enYuksekSeviye = 4;

class SoruUretici {
  SoruUretici([Random? rastgele]) : _r = rastgele ?? Random();
  final Random _r;

  int _ara(int enAz, int enCok) => enAz + _r.nextInt(max(1, enCok - enAz + 1));

  /// [seviye] 0..4. [oncekiler] soruluş sırasındadır. Aynı turda [oncekiler] içindeki bir sorunun aynısı sorulmaz (mümkünse).
  Soru uret(Ada ada, int seviye, {Set<String> oncekiler = const {}}) {
    final s = seviye.clamp(0, enYuksekSeviye);
    late Soru soru;
    for (var i = 0; i < 100; i++) {
      soru = switch (ada.oyun) {
        OyunTuru.balon => _balon(ada, s),
        OyunTuru.meyve => _meyve(ada, s),
        OyunTuru.tren => _tren(ada, s),
        OyunTuru.roket => _roket(ada, s),
        OyunTuru.pizza => _pizza(ada, s),
        OyunTuru.dukkan => _dukkan(ada, s),
        OyunTuru.tahterevalli => _kiyas(ada, s),
        OyunTuru.sekil => _sekil(ada, s),
        OyunTuru.saat => _saat(ada, s),
      };
      // Önce bambaşka bir görev aranır; kalmadıysa yalnızca süsü farklı olan da olur
      // ama aynı görev art arda gelmez
      if (i < 25 ? !oncekiler.any((o) => o.startsWith(soru.gorev)) : !oncekiler.contains(soru.imza) && !oncekiler.last.startsWith(soru.gorev)) return soru;
    }
    return soru;
  }

  /// Cevap ve ona yakın, birbirinden farklı yanlışlar; karışık sırada.
  /// Cevabın büyüklük sırası da rastgeledir: "hep ortadaki sayı" kestirmesi işe yaramaz.
  /// [yakin]: tipik hataların sonuçları, önce bunlar kullanılır.
  List<int> _secenek(int cevap, int adet, {List<int> yakin = const [], int adim = 1, int enAz = 0, int? enCok}) {
    bool uygun(int y) => y != cevap && y >= enAz && (enCok == null || y <= enCok);
    final aday = yakin.where(uygun).toSet().toList()..shuffle(_r);
    int yer(int yon) {
      if (yon > 0 && enCok == null) return adet;
      return max((yon > 0 ? enCok! - cevap : cevap - enAz) ~/ adim, aday.where((y) => (y - cevap).sign == yon).length);
    }

    final kucuk = _ara(max(0, adet - 1 - yer(1)), min(adet - 1, yer(-1)));
    final k = <int>{cevap};
    for (final (yon, hedef) in [(-1, kucuk + 1), (1, adet)]) {
      for (final y in aday.where((y) => (y - cevap).sign == yon)) {
        if (k.length < hedef) k.add(y);
      }
      for (var tur = 0; k.length < hedef; tur++) {
        final y = cevap + yon * adim * _ara(1, 3 + tur ~/ 6);
        if (uygun(y)) k.add(y);
      }
    }
    return k.toList()..shuffle(_r);
  }

  Soru _balon(Ada ada, int s) {
    // Sınıf ve basamağa göre en büyük sonuç
    final enCok = switch (ada.sinif) {
      1 => const [5, 8, 10, 15, 20][s],
      2 => const [20, 30, 50, 75, 100][s],
      3 => const [100, 200, 400, 700, 1000][s],
      _ => const [1000, 2000, 4000, 7000, 10000][s],
    };
    final yuvarla = switch (ada.sinif) { 3 => s < 2 ? 10 : 1, _ => 1 };
    final birim = enCok ~/ yuvarla;
    final adim = ada.sinif == 1 || (ada.sinif == 2 && s < 2) ? 1 : 10;
    // 4. sınıfta iki sayı da en az üç basamaklıdır
    final enAzParca = ada.sinif == 4 ? 100 : 1;
    final sonuc = _ara(max(2, birim ~/ 3), birim) * yuvarla;
    final parca = _ara(enAzParca, max(enAzParca, sonuc ~/ yuvarla - enAzParca)) * yuvarla;
    if (ada.konu == Konu.toplama) {
      final x = sonuc - parca, y = parca;
      final buyuk = max(x, y), kucuk = min(x, y);
      return Soru(
        oyun: ada.oyun,
        konu: ada.konu,
        a: x,
        b: y,
        cevap: sonuc,
        yazi: '$x + $y',
        okunus: '$x artı $y kaç eder? Doğru balona dokun.',
        ipucu: _toplamaIpucu(buyuk, kucuk),
        secenekler: _secenek(sonuc, 4, adim: adim, yakin: [if (sonuc > 20) ...[sonuc + 10, sonuc - 10], if (sonuc > 200) ...[sonuc + 100, sonuc - 100]]),
      );
    }
    final kalan = sonuc - parca;
    // Küçük sonuçta onar onar inecek yer yoktur: yanlışlar birer birer uzaklaşır, yoksa cevap hep en küçük sayı olurdu
    final kalanAdim = yuvarla == 1 && kalan < 30 ? 1 : adim;
    return Soru(
      oyun: ada.oyun,
      konu: ada.konu,
      a: sonuc,
      b: parca,
      cevap: kalan,
      yazi: '$sonuc − $parca',
      okunus: '$sonuc eksi $parca kaç eder? Doğru balona dokun.',
      ipucu: _cikarmaIpucu(sonuc, parca),
      secenekler: _secenek(kalan, 4, adim: kalanAdim, yakin: [if (kalan > 200) ...[kalan + 100, kalan - 100]]),
    );
  }

  /// Sayının en büyük basamağı ve adı: 348 -> (100, yüzlük)
  (int, String) _basamak(int n) => n >= 1000 ? (1000, 'binlik') : (n >= 100 ? (100, 'yüzlük') : (10, 'onluk'));

  String _toplamaIpucu(int x, int y) {
    if (y < 10) {
      // Onluğa tamamlama: 8 + 7 -> önce 2, sonra 5
      final u = 10 - x % 10;
      if (y > 5 && u < y) return 'Önce $u ekle, ${x + u} olsun. Sonra ${y - u} ekle.';
      return 'Büyük sayıdan başla: $x. Sonra $y tane daha say.';
    }
    final (b, ad) = _basamak(y);
    final n = y ~/ b, son = y % b;
    if (son != 0) return '$x sayısına önce ${n * b} ekle, sonra $son ekle.';
    if (x % b == 0 && x ~/ b < 10) return '${x ~/ b} $ad ile $n $ad kaç $ad eder?';
    return '$x sayısına $n $ad ekle.';
  }

  String _cikarmaIpucu(int x, int y) {
    if (y < 10) {
      // Onluğa inme: 14 − 9 -> önce 4, sonra 5
      final u = x % 10;
      if (y > 5 && u > 0 && u < y) return 'Önce $u çıkar, ${x - u} kalsın. Sonra ${y - u} çıkar.';
      return '$x sayısından geriye $y adım say.';
    }
    final (b, ad) = _basamak(y);
    final n = y ~/ b, son = y % b;
    if (son != 0) return '$x sayısından önce ${n * b} çıkar, sonra $son çıkar.';
    if (x % b == 0 && x ~/ b <= 10) return '${x ~/ b} $ad vardı. $n $ad çıkınca kaç $ad kalır?';
    return '$x sayısından $n $ad çıkar.';
  }

  Soru _meyve(Ada ada, int s) {
    final enCok = const [5, 8, 10, 14, 18][s];
    final enAz = const [2, 3, 5, 8, 11][s];
    final n = _ara(enAz, enCok);
    if (_r.nextBool()) {
      return Soru(
        oyun: ada.oyun,
        konu: ada.konu,
        a: n,
        b: n,
        cevap: n,
        yazi: 'Ağaçta kaç elma var?',
        okunus: 'Ağaçta kaç elma var? Elmalara dokunarak say, sonra doğru sayıya dokun.',
        ipucu: 'Her elmaya bir kez dokun, birlikte sayalım.',
        secenekler: _secenek(n, 3, enAz: 1),
      );
    }
    return Soru(
      oyun: ada.oyun,
      konu: ada.konu,
      a: n,
      b: min(20, n + _ara(2, 4)),
      cevap: n,
      topla: true,
      yazi: 'Sepete $n elma koy',
      okunus: 'Sepete $n elma koy. Elmaya dokun ya da sürükle. $_tamam',
      ipucu: 'Sepetteki sayıya bak. $n olunca Tamam’a dokun.',
    );
  }

  Soru _tren(Ada ada, int s) {
    final artis = switch (ada.sinif) {
      1 => const [1, 1, 2, 2, 5][s],
      2 => const [2, 5, 10, 3, 4][s],
      _ => [_ara(5, 9), _ara(11, 15), 25, _ara(40, 60), 125][s],
    };
    // 1. sınıfta beşer sayma yalnızca ileriye ve beşin katlarındandır
    final besli = ada.sinif == 1 && artis == 5;
    final azalan = !besli && s >= 2 && _r.nextInt(3) == 0;
    final bas = switch (ada.sinif) {
      1 => besli ? 5 * _ara(0, 3) : _ara(1, s == 0 ? 9 : 12),
      2 => artis * _ara(1, s < 2 ? 9 : 6),
      _ => _ara(10, 200),
    };
    var dizi = [for (var i = 0; i < 5; i++) bas + artis * i];
    if (azalan) dizi = dizi.reversed.toList();
    // İlk iki vagon görünür kalır ki kural bulunabilsin
    final bos = s == 0 ? 4 : _ara(2, 4);
    final c = dizi[bos];
    return Soru(
      oyun: ada.oyun,
      konu: ada.konu,
      dizi: dizi,
      a: bos,
      b: azalan ? -artis : artis,
      cevap: c,
      yazi: 'Boş vagona hangi sayı gelir?',
      okunus: 'Boş vagona hangi sayı gelir? Vagonu sürükle ya da dokun.',
      ipucu: azalan ? 'Sayılar her vagonda $artis azalıyor.' : 'Sayılar her vagonda $artis artıyor.',
      secenekler: _secenek(c, 3, enAz: 1, adim: artis == 10 ? 10 : 1, yakin: [
        for (final y in const [1, -1]) ...[
          c + y * artis,
          // Onar saymada yalnızca cevap sıfırla bitmesin
          if (artis == 10) c + y * 20 else ...[c + y, c + y * 2, c + y * (artis + 1), if (artis > 2) c + y * (artis - 1)],
        ],
      ]),
    );
  }

  Soru _roket(Ada ada, int s) {
    int x, y; // x sıra, y yıldız
    switch (ada.sinif) {
      case 2:
        x = _ara(2, const [5, 5, 5, 6, 8][s]);
        y = const [[2, 5], [2, 5, 10], [2, 3, 5], [2, 3, 4, 5], [3, 4, 5]][s][_r.nextInt(const [2, 3, 3, 4, 3][s])];
      case 3:
        x = _ara(2, const [4, 5, 7, 9, 10][s]);
        y = _ara(const [2, 3, 4, 6, 6][s], const [5, 6, 8, 9, 10][s]);
      default:
        x = _ara(const [3, 4, 5, 6, 7][s], 9);
        y = ada.konu == Konu.bolme ? _ara(4, const [9, 10, 12, 15, 20][s]) : _ara(const [6, 11, 12, 15, 21][s], const [10, 15, 20, 30, 49][s]);
    }
    final carpim = x * y;
    if (ada.konu == Konu.bolme) {
      return Soru(
        oyun: ada.oyun,
        konu: ada.konu,
        a: carpim,
        b: x,
        cevap: y,
        yazi: '$carpim ÷ $x',
        okunus: '$carpim yıldızı $x rokete eşit paylaştır. Her rokete kaç yıldız düşer?',
        ipucu: '$x ile hangi sayıyı çarparsan $carpim olur?',
        secenekler: _secenek(y, 3, enAz: 1),
      );
    }
    return Soru(
      oyun: ada.oyun,
      konu: ada.konu,
      a: x,
      b: y,
      cevap: carpim,
      yazi: '$x × $y',
      okunus: '$x çarpı $y kaç eder? $x sıra var, her sırada $y yıldız.',
      ipucu: y <= 10 ? '$x sıra var. ${ulestirme(y)} ${ulestirme(y)} say: $y, ${2 * y}, …' : _carpmaIpucu(x, y, '×'),
      ipucuOkunus: y <= 10 ? '$x sıra var. Her sırada $y yıldız. Sıraları toplayarak say. $y, ${2 * y}.' : _carpmaIpucu(x, y, 'çarpı'),
      secenekler: _secenek(carpim, 3, enAz: 1, yakin: [
        carpim + y, carpim - y, if ((x + y) * 2 > carpim) x + y, //
        if (y % 10 == 0) ...[carpim + 10, carpim - 10, carpim + 10 * x, carpim - 10 * x] else ...[carpim + x, carpim - x, carpim + 1, carpim - 1],
      ]),
    );
  }

  String _carpmaIpucu(int x, int y, String carpi) =>
      y % 10 == 0 ? '$x $carpi ${y ~/ 10} kaç eder? Sonuna bir sıfır koy.' : 'Önce $x $carpi ${y ~/ 10 * 10}, sonra $x $carpi ${y % 10} bul ve topla.';

  Soru _pizza(Ada ada, int s) {
    // 1. sınıf bütün ve yarım, 2. sınıf bütün, yarım ve çeyrek: zorluk dilim sayısıyla artar
    final paydalar = switch (ada.sinif) {
      1 => const [[2], [2, 4], [4, 6], [4, 6, 8], [6, 8, 10]][s],
      2 => const [[2, 4], [4], [4, 8], [4, 8], [4, 8, 12]][s],
      3 => const [[3, 4], [4, 5], [5, 6], [6, 8], [8]][s],
      _ => [const [5, 6, 8, 10, 12][s]],
    };
    final payda = paydalar[_r.nextInt(paydalar.length)], kucuk = ada.sinif <= 2;
    // Kesir yazısı (3/4) 2. sınıfta yalnızca üst basamaklarda ve dört dilimle görünür
    final kesirli = !kucuk || (ada.sinif == 2 && s >= 3 && payda == 4 && _r.nextBool());
    final boluler = [1, 2, if (ada.sinif == 2 && payda >= 4) 4];
    var pay = kesirli ? _ara(1, payda - 1) : payda ~/ boluler[_r.nextInt(boluler.length)];
    // 1 hep en küçük seçenektir: seyrek gelsin
    if (kesirli && pay == 1 && payda > 3) pay = _ara(1, payda - 1);
    final cesit = _r.nextInt(pizzaCesitleri.length);
    if (!kesirli || (!kucuk && _r.nextBool())) {
      final tam = pay == payda, yarim = pay * 2 == payda;
      final ne = tam ? 'bütününü' : (yarim ? 'yarısını' : 'çeyreğini');
      return Soru(
        oyun: ada.oyun,
        konu: ada.konu,
        a: pay,
        b: payda,
        dizi: [cesit],
        cevap: pay,
        topla: true,
        yazi: kesirli ? 'Tabağa pizzanın $pay/$payda kadarını koy' : 'Tabağa pizzanın $ne koy',
        okunus: '${kesirli ? 'Tabağa pizzanın ${kesirAdi(pay, payda)} kadarını koy.' : 'Tabağa pizzanın $ne koy.'} $_tamam',
        ipucu: 'Pizza $payda eşit dilim. ${kesirli ? '' : (tam ? 'Bütünü: ' : (yarim ? 'Yarısı: ' : 'Çeyreği: '))}$pay dilim taşı, sonra Tamam’a dokun.',
      );
    }
    return Soru(
      oyun: ada.oyun,
      konu: ada.konu,
      a: pay,
      b: payda,
      dizi: [cesit],
      cevap: pay,
      yazi: 'Pizzanın ne kadarı kaldı?',
      okunus: 'Pizza $payda eşit dilimdi. Ne kadarı kaldı?',
      ipucu: 'Altta bütün dilimler: $payda. Üstte kalan dilimler. Say ve seç.',
      secenekler: _secenek(pay, 3, enAz: 1, enCok: payda),
    );
  }

  /// Seslendirme: 1/2 yarım, 3/4 "dörtte üç"
  static String kesirAdi(int pay, int payda) {
    if (pay == payda) return 'bütün';
    if (pay == 1 && payda == 2) return 'yarım';
    if (pay == 1 && payda == 4) return 'çeyrek';
    const ek = {2: 'ikide', 3: 'üçte', 4: 'dörtte', 5: 'beşte', 6: 'altıda', 8: 'sekizde', 10: 'onda', 12: 'on ikide'};
    const sayi = ['', 'bir', 'iki', 'üç', 'dört', 'beş', 'altı', 'yedi', 'sekiz', 'dokuz', 'on', 'on bir', 'on iki'];
    return '${ek[payda] ?? '$payda parçada'} ${sayi[pay]}';
  }

  Soru _kiyas(Ada ada, int s) {
    final (enAz, enCok) = switch (ada.sinif) {
      1 => const [(1, 6), (1, 10), (2, 15), (5, 20), (10, 30)][s],
      2 => const [(10, 40), (10, 70), (10, 99), (20, 99), (50, 130)][s],
      3 => const [(60, 300), (100, 500), (100, 999), (200, 999), (500, 999)][s],
      _ => const [(500, 2000), (1000, 5000), (1000, 9999), (2000, 9999), (5000, 9999)][s],
    };
    // Zorlaştıkça sayılar birbirine yaklaşır, sıralanacaklar çoğalır
    final sirala = s > 0 && _r.nextInt(5) < 2 + s ~/ 2, adet = sirala ? (s < 3 ? 3 : 4) : 2;
    final fark = max(adet * 2, ((enCok - enAz) * const [1, .8, .5, .35, .25][s]).round()), bas = _ara(enAz, max(enAz, enCok - fark));
    final k = <int>{};
    while (k.length < adet) {
      k.add(_ara(bas, min(enCok, bas + fark)));
      // 407 ile 470 gibi yer değiştirmiş rakamlar en öğretici çifttir
      if (k.length == 1 && s >= 2 && ada.sinif > 1 && _r.nextBool()) {
        final h = '${k.first}'.split(''), i = h.length - 2;
        final t = h[i];
        h[i] = h[i + 1];
        h[i + 1] = t;
        final ters = int.parse(h.join());
        if (ters >= enAz && ters <= enCok) k.add(ters);
      }
    }
    final l = k.toList()..shuffle(_r), ters = _r.nextInt(3) == 0;
    final g = sirala ? (ters ? KiyasGorevi.azalan : KiyasGorevi.artan) : (ters ? KiyasGorevi.kucuk : KiyasGorevi.buyuk);
    final ilk = g == KiyasGorevi.buyuk || g == KiyasGorevi.azalan ? l.reduce(max) : l.reduce(min);
    final hane = '${l.reduce(max)}'.length == '${l.reduce(min)}'.length ? '${l.first}'.length : 0;
    return Soru(
      oyun: ada.oyun,
      konu: ada.konu,
      a: ilk,
      b: g.index,
      dizi: l,
      cevap: ilk,
      topla: sirala,
      yazi: const ['Hangisi daha büyük?', 'Hangisi daha küçük?', 'Küçükten büyüğe sırala', 'Büyükten küçüğe sırala'][g.index],
      okunus: switch (g) {
        KiyasGorevi.buyuk => 'Hangisi daha büyük? Büyük sayıya dokun.',
        KiyasGorevi.kucuk => 'Hangisi daha küçük? Küçük sayıya dokun.',
        KiyasGorevi.artan => 'Sayıları küçükten büyüğe sırala. Önce en küçük sayıya dokun.',
        KiyasGorevi.azalan => 'Sayıları büyükten küçüğe sırala. Önce en büyük sayıya dokun.',
      },
      ipucu: switch (hane) {
        0 => 'Basamağı çok olan sayı daha büyüktür.',
        1 => 'Sayarken sonra gelen sayı daha büyüktür.',
        2 => 'Önce onluklara bak. Aynıysa birliklere bak.',
        3 => 'Önce yüzlüklere bak. Aynıysa onluklara bak.',
        _ => 'Önce binliklere bak. Aynıysa yüzlüklere bak.',
      },
      secenekler: l,
    );
  }

  Soru _sekil(Ada ada, int s) {
    const duz = [Sekil.daire, Sekil.ucgen, Sekil.kare, Sekil.dikdortgen], cok = [...duz, Sekil.besgen, Sekil.altigen];
    const cisim = [Sekil.kup, Sekil.kure, Sekil.silindir, Sekil.koni], aci = [Sekil.darAci, Sekil.dikAci, Sekil.genisAci];
    final sayma = switch (ada.sinif) { 1 => s >= 3 && _r.nextInt(3) == 0, 2 => s >= 1 && _r.nextInt(5) < 2, 3 => _r.nextInt(5) < 2, _ => false };
    if (ada.sinif == 4 && _r.nextInt(5) < 2 + s ~/ 2) {
      final en = _ara(2, const [5, 8, 10, 15, 25][s]), boy = _r.nextInt(4) == 0 ? en : _ara(2, const [5, 8, 10, 15, 25][s]), c = 2 * (en + boy);
      return Soru(
        oyun: ada.oyun,
        konu: ada.konu,
        a: (en == boy ? Sekil.kare : Sekil.dikdortgen).index,
        b: SekilGorevi.cevre.index,
        dizi: [max(en, boy), min(en, boy)],
        cevap: c,
        yazi: 'Çevresi kaç santimetre?',
        okunus: en == boy ? 'Bu karenin çevresi kaç santimetre?' : 'Bu dikdörtgenin çevresi kaç santimetre?',
        ipucu: 'Dört kenarı da topla.',
        // Yarısını toplamak ve çarpmak en sık yapılan hatalardır
        secenekler: _secenek(c, 3, enAz: 4, adim: 2, yakin: [en + boy, if (en * boy < 3 * c) en * boy, c + 2, c - 2]),
      );
    }
    if (sayma) {
      final l = ada.sinif == 1 ? const [Sekil.ucgen, Sekil.kare, Sekil.dikdortgen] : const [Sekil.ucgen, Sekil.kare, Sekil.dikdortgen, Sekil.besgen, Sekil.altigen];
      final x = l[_r.nextInt(l.length)], kose = _r.nextBool();
      return Soru(
        oyun: ada.oyun,
        konu: ada.konu,
        a: x.index,
        b: (kose ? SekilGorevi.kose : SekilGorevi.kenar).index,
        cevap: x.kenar,
        yazi: kose ? 'Kaç köşesi var?' : 'Kaç kenarı var?',
        okunus: kose ? 'Bu şeklin kaç köşesi var?' : 'Bu şeklin kaç kenarı var?',
        ipucu: kose ? 'Köşelere dokunarak say.' : 'Kenarlara dokunarak say.',
        secenekler: _secenek(x.kenar, 3, enAz: 2),
      );
    }
    final havuz = switch (ada.sinif) { 1 => duz, 2 => cok, 3 => s < 2 && _r.nextBool() ? cok : cisim, _ => aci };
    final x = havuz[_r.nextInt(havuz.length)];
    // Kare de bir dikdörtgendir: dikdörtgen aranırken sahneye konmaz
    final oteki = [for (final y in havuz) if (y != x && !(x == Sekil.dikdortgen && y == Sekil.kare)) y];
    final n = _ara(s < 2 ? 1 : 2, const [2, 3, 3, 4, 4][s]), toplam = const [4, 5, 6, 7, 8][s];
    final l = [for (var i = 0; i < n; i++) x.index, for (var i = n; i < toplam; i++) oteki[_r.nextInt(oteki.length)].index]..shuffle(_r);
    return Soru(
      oyun: ada.oyun,
      konu: ada.konu,
      a: x.index,
      b: SekilGorevi.bul.index,
      dizi: l,
      cevap: n,
      topla: true,
      yazi: 'Bütün ${x.cogul} bul',
      okunus: 'Bütün ${x.cogul} bul. Bulduklarına dokun.',
      ipucu: x.tarif,
    );
  }

  Soru _saat(Ada ada, int s) {
    // Dakika adımı: 60 tam, 30 buçuk, 15 çeyrek, 5 beşer dakika
    final adim = switch (ada.sinif) { 1 => const [60, 60, 30, 30, 30][s], 2 => const [60, 30, 30, 15, 15][s], 3 => const [30, 15, 15, 5, 5][s], _ => const [15, 15, 5, 5, 5][s] };
    int zaman() {
      while (true) {
        final z = 60 * _ara(1, 12) + adim * _r.nextInt(60 ~/ adim);
        // 12.30 "yarım" diye okunur; karışmasın diye sorulmaz
        if (z != 750 && (adim == 60 || z % 60 != 0 || _r.nextInt(3) == 0)) return z;
      }
    }

    final z = zaman();
    if (ada.sinif == 4 && _r.nextInt(5) < 3) {
      final sureler = const [[30, 60], [15, 30, 45], [10, 20, 30], [15, 25, 40], [35, 45, 50]][s];
      final sure = sureler[_r.nextInt(sureler.length)];
      final son = saatDuzelt(z + sure);
      if (son != 750) {
        return Soru(
          oyun: ada.oyun,
          konu: ada.konu,
          a: z,
          b: 5,
          dizi: [z, sure],
          cevap: son,
          yazi: '$sure dakika sonra saat kaç olur?',
          okunus: '${saatSozu(z)} $sure dakika sonra saat kaç olur?',
          ipucu: 'Uzun kolu ilerlet. Her sayı beş dakikadır.',
          dogruSoz: saatSozu(son),
          secenekler: _saatSecenek(son, [z + sure + 60, z + sure - 10, z + sure + 10, z + sure + 15, z + sure + 30, z + sure - 60]),
        );
      }
    }
    final h = z ~/ 60, m = z % 60;
    if (_r.nextBool()) {
      return Soru(
        oyun: ada.oyun,
        konu: ada.konu,
        a: z,
        b: adim,
        cevap: z,
        topla: true,
        yazi: 'Saati kur: ${saatYazisi(z)}',
        okunus: '${saatSozu(z)} Kolları çevir, saati kur. $_tamam',
        ipucu: m == 0 ? 'Kısa kol ${_gosterilen[h]} göstersin. Uzun kol on ikiyi göstersin.' : 'Uzun kol ${_gosterilen[m ~/ 5]} göstersin. Kısa kol ${_gosterilen[h]} biraz geçsin.',
      );
    }
    return Soru(
      oyun: ada.oyun,
      konu: ada.konu,
      a: z,
      b: adim,
      cevap: z,
      yazi: 'Saat kaç?',
      okunus: 'Saat kaç? Doğru saate dokun.',
      ipucu: switch (m) {
        0 => 'Uzun kol on ikideyse tam saattir. Kısa kol saati gösterir.',
        30 => 'Uzun kol altıdaysa buçuktur. Kısa kol saati gösterir.',
        15 => 'Uzun kol üçteyse çeyrek geçiyordur. Kısa kol saati gösterir.',
        45 => 'Uzun kol dokuzdaysa çeyrek vardır. Kısa kol saati gösterir.',
        _ => 'Kısa kol saati gösterir. Uzun kolda her sayı beş dakikadır.',
      },
      dogruSoz: saatSozu(z),
      secenekler: _saatSecenek(z, [
        // Kolları karıştıran çocuğun okuyacağı saat ilk yanlıştır
        if (m % 5 == 0) 60 * (m == 0 ? 12 : m ~/ 5) + (h % 12) * 5,
        z + 60, z - 60, z + 120, z - 120, if (adim < 60) ...[z + 30, z + adim, z - adim],
      ]),
    );
  }

  List<int> _saatSecenek(int z, List<int> aday) {
    final k = {for (final y in aday) saatDuzelt(y)}..removeAll([z, 750]);
    // Doğru saat kâh en erken, kâh en geç, kâh ortanca olsun
    final once = [for (final y in k) if (y < z) y]..shuffle(_r), sonra = [for (final y in k) if (y > z) y]..shuffle(_r);
    final sira = [
      if (once.length > 1) once.take(2),
      if (sonra.length > 1) sonra.take(2),
      if (once.isNotEmpty && sonra.isNotEmpty) [once.first, sonra.first],
    ];
    return [z, ...sira[_r.nextInt(sira.length)]]..shuffle(_r);
  }

  Soru _dukkan(Ada ada, int s) {
    // Türkiye'deki değerler: 1 ve 5 lira madeni; 5, 10, 20, 50, 100, 200 lira kâğıt
    final (fiyat, paralar) = switch (ada.sinif) {
      1 => (_ara(const [2, 3, 5, 8, 11][s], const [7, 9, 10, 15, 20][s]), s < 2 ? [1, 5] : [1, 5, 10]),
      2 => (_ara(const [6, 11, 20, 30, 50][s], const [20, 30, 50, 75, 100][s]), s < 2 ? [1, 5, 10] : [1, 5, 10, 20, 50]),
      _ => (_ara(const [20, 50, 80, 120, 200][s], const [60, 100, 150, 250, 400][s]), [1, 5, 10, 20, 50, 100, if (s >= 3) 200]),
    };
    // Ürün fiyatına uysun: 383 liralık simit olmaz
    final urunler = fiyat <= 40 ? const ['simit', 'poğaça', 'ayran'] : const ['kitap', 'top'];
    final urun = urunler[_r.nextInt(urunler.length)];
    final en = paralar.where((p) => p <= fiyat).last;
    return Soru(
      oyun: ada.oyun,
      konu: ada.konu,
      a: fiyat,
      b: const {'simit': 0, 'poğaça': 1, 'ayran': 2, 'kitap': 3, 'top': 4}[urun]!,
      cevap: fiyat,
      topla: true,
      yazi: 'Tam $fiyat lira öde',
      okunus: 'Bu $urun $fiyat lira. Tam $fiyat lira öde. $_tamam',
      ipucu: en == fiyat ? '$fiyat lira koy, sonra Tamam’a dokun.' : 'Önce $en lira koy, sonra kalanı tamamla.',
      secenekler: paralar,
    );
  }
}

/// Üst üste 3 doğruda bir basamak çıkar, üst üste 2 yanlışta bir basamak iner.
class Uyarlama {
  Uyarlama(int seviye) : _seviye = seviye.clamp(0, enYuksekSeviye);
  int _seviye;
  int _dogru = 0, _yanlis = 0;

  int get seviye => _seviye;

  /// Her sorunun yalnızca ilk denemesi sayılır
  void isle(bool ilkDenemedeDogru) {
    if (ilkDenemedeDogru) {
      _yanlis = 0;
      if (++_dogru >= 3) {
        _dogru = 0;
        _seviye = min(enYuksekSeviye, _seviye + 1);
      }
    } else {
      _dogru = 0;
      if (++_yanlis >= 2) {
        _yanlis = 0;
        _seviye = max(0, _seviye - 1);
      }
    }
  }
}

/// Bir turdaki soru sayısı
const turSorusu = 6;

/// Yıldız: bitiren herkes en az 1 alır
int yildizHesapla(int ilkDenemedeDogru, [int toplam = turSorusu]) => ilkDenemedeDogru >= toplam - 1 ? 3 : (ilkDenemedeDogru >= toplam / 2 ? 2 : 1);
