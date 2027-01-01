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
  final int cevap;
  final int a;
  final int b;
  final List<int> secenekler;
  final List<int> dizi;

  /// Seçmek yerine toplama, taşıma görevi
  final bool topla;

  bool get bolme => konu == Konu.bolme;
  String get imza => '$yazi|$a|$b|$dizi|$topla';
}

const pizzaCesitleri = ['domatesli', 'mantarlı', 'mısırlı', 'zeytinli'];

/// En yüksek zorluk basamağı (0 en kolay)
const enYuksekSeviye = 4;

class SoruUretici {
  SoruUretici([Random? rastgele]) : _r = rastgele ?? Random();
  final Random _r;

  int _ara(int enAz, int enCok) => enAz + _r.nextInt(max(1, enCok - enAz + 1));

  /// [seviye] 0..4. Aynı turda [oncekiler] içindeki bir sorunun aynısı sorulmaz (mümkünse).
  Soru uret(Ada ada, int seviye, {Set<String> oncekiler = const {}}) {
    final s = seviye.clamp(0, enYuksekSeviye);
    late Soru soru;
    for (var i = 0; i < 40; i++) {
      soru = switch (ada.oyun) {
        OyunTuru.balon => _balon(ada, s),
        OyunTuru.meyve => _meyve(ada, s),
        OyunTuru.tren => _tren(ada, s),
        OyunTuru.roket => _roket(ada, s),
        OyunTuru.pizza => _pizza(ada, s),
        OyunTuru.dukkan => _dukkan(ada, s),
      };
      if (!oncekiler.contains(soru.imza)) return soru;
    }
    return soru;
  }

  /// Cevap ve ona yakın, birbirinden farklı, negatif olmayan yanlışlar; karışık sırada
  List<int> _secenek(int cevap, int adet, {List<int> yakin = const [], int adim = 1, int enAz = 0}) {
    final k = <int>{cevap};
    for (final y in yakin) {
      if (k.length < adet && y >= enAz) k.add(y);
    }
    var tur = 0;
    while (k.length < adet) {
      final genis = 3 + tur ~/ 6;
      final y = cevap + (_ara(1, genis) * adim) * (_r.nextBool() ? 1 : -1);
      if (y >= enAz) k.add(y);
      tur++;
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
    final yuvarla = switch (ada.sinif) { 3 => s < 2 ? 10 : 1, 4 => s < 2 ? 100 : 10, _ => 1 };
    final birim = enCok ~/ yuvarla;
    final adim = switch (ada.sinif) { 1 => 1, 2 => s < 2 ? 1 : 10, _ => yuvarla == 1 ? 10 : yuvarla };
    final sonuc = _ara(max(2, birim ~/ 3), birim) * yuvarla;
    final parca = _ara(1, max(1, sonuc ~/ yuvarla - 1)) * yuvarla;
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
        ipucu: kucuk <= 5 ? 'Büyük sayıdan başla: $buyuk. Sonra $kucuk tane daha say.' : _basamakIpucu(buyuk, kucuk, true),
        secenekler: _secenek(sonuc, 4, adim: adim, yakin: [if (sonuc > 20) sonuc + 10 * (_r.nextBool() ? 1 : -1)]),
      );
    }
    final kalan = sonuc - parca;
    return Soru(
      oyun: ada.oyun,
      konu: ada.konu,
      a: sonuc,
      b: parca,
      cevap: kalan,
      yazi: '$sonuc − $parca',
      okunus: '$sonuc eksi $parca kaç eder? Doğru balona dokun.',
      ipucu: parca <= 5 ? '$sonuc sayısından geriye $parca adım say.' : _basamakIpucu(sonuc, parca, false),
      secenekler: _secenek(kalan, 4, adim: adim),
    );
  }

  String _basamakIpucu(int x, int y, bool arti) {
    final buyukluk = y >= 1000 ? 1000 : (y >= 100 ? 100 : 10);
    final bas = y ~/ buyukluk * buyukluk, son = y - bas;
    final eylem = arti ? 'ekle' : 'çıkar';
    if (bas == 0) return '$x sayısına önce birkaç tane $eylem, sonra kalanı.';
    return son == 0 ? 'Önce $x, sonra $bas $eylem.' : 'Önce $bas $eylem, sonra $son $eylem.';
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
        okunus: 'Ağaçta kaç elma var? Elmalara dokunarak say.',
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
      okunus: 'Sepete $n elma koy. Elmaya dokun ya da sürükle.',
      ipucu: 'Sepetteki sayıya bak. $n olunca sepete dokun.',
    );
  }

  Soru _tren(Ada ada, int s) {
    final artis = switch (ada.sinif) {
      1 => const [1, 1, 2, 2, 5][s],
      2 => const [2, 5, 10, 3, 4][s],
      _ => [_ara(5, 9), _ara(11, 15), 25, _ara(40, 60), 125][s],
    };
    final azalan = s >= 2 && _r.nextInt(3) == 0;
    final kat = ada.sinif == 2 && s < 3;
    final bas = switch (ada.sinif) {
      1 => s == 0 ? _ara(1, 9) : _ara(1, 12),
      2 => kat ? artis * _ara(1, s == 2 ? 6 : 9) : _ara(1, 20),
      _ => _ara(10, 200),
    };
    var dizi = [for (var i = 0; i < 5; i++) bas + artis * i];
    if (azalan) dizi = dizi.reversed.toList();
    // İlk iki vagon görünür kalır ki kural bulunabilsin
    final bos = s == 0 ? 4 : _ara(2, 4);
    return Soru(
      oyun: ada.oyun,
      konu: ada.konu,
      dizi: dizi,
      a: bos,
      b: azalan ? -artis : artis,
      cevap: dizi[bos],
      yazi: 'Boş vagona hangi sayı gelir?',
      okunus: 'Boş vagona hangi sayı gelir? Vagonu sürükle ya da dokun.',
      ipucu: azalan ? 'Sayılar her vagonda $artis azalıyor.' : 'Sayılar her vagonda $artis artıyor.',
      secenekler: _secenek(dizi[bos], 3, yakin: [dizi[bos] + 1, dizi[bos] - 1], adim: artis > 10 ? 5 : 1),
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
      ipucu: y > 10 ? 'Önce $x × ${y ~/ 10 * 10}, sonra $x × ${y % 10} bul ve topla.' : '$x sıra var. $y’er $y’er say: $y, ${2 * y}, …',
      ipucuOkunus: y > 10 ? 'Önce $x çarpı ${y ~/ 10 * 10}, sonra $x çarpı ${y % 10} bul ve topla.' : '$x sıra var. Her sırada $y yıldız. Sıraları toplayarak say. $y, ${2 * y}.',
      secenekler: _secenek(carpim, 3, yakin: [carpim + y, carpim - y, carpim + x]),
    );
  }

  Soru _pizza(Ada ada, int s) {
    final payda = switch (ada.sinif) {
      1 => 2,
      2 => 4,
      3 => const [3, 4, 5, 6, 8][s],
      _ => const [5, 6, 8, 10, 12][s],
    };
    // 1. sınıf: bütün (2/2) ya da yarım (1/2). Diğerleri: pay paydadan küçük.
    final pay = ada.sinif == 1 ? _ara(1, 2) : _ara(1, payda - 1);
    final ad = kesirAdi(pay, payda);
    final cesit = _r.nextInt(pizzaCesitleri.length);
    final pizza = '${pizzaCesitleri[cesit]} pizza';
    if (ada.sinif == 1 || _r.nextBool()) {
      return Soru(
        oyun: ada.oyun,
        konu: ada.konu,
        a: pay,
        b: payda,
        dizi: [cesit],
        cevap: pay,
        topla: true,
        yazi: ada.sinif == 1 ? 'Tabağa $ad $pizza koy' : 'Tabağa pizzanın $pay/$payda kadarını koy',
        okunus: ada.sinif == 1 ? 'Tabağa $ad $pizza koy.' : 'Tabağa pizzanın $ad kadarını koy.',
        ipucu: 'Pizza $payda eşit dilim. ${pay == payda ? 'Bütünü için hepsini' : '$pay dilim'} taşı, sonra tabağa dokun.',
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
      ipucu: 'Alttaki sayı bütün dilimler: $payda. Üste kalan dilimleri yaz.',
      secenekler: _payda(pay, payda),
    );
  }

  List<int> _payda(int pay, int payda) {
    final hepsi = [for (var i = 1; i <= payda; i++) if (i != pay) i]..sort((p, q) => (p - pay).abs().compareTo((q - pay).abs()));
    return [pay, ...hepsi.take(2)]..shuffle(_r);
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

  Soru _dukkan(Ada ada, int s) {
    // Türkiye'deki değerler: 1 ve 5 lira madeni; 5, 10, 20, 50, 100, 200 lira kâğıt
    final (fiyat, paralar) = switch (ada.sinif) {
      1 => (_ara(const [2, 3, 5, 8, 11][s], const [4, 7, 10, 15, 20][s]), s < 2 ? [1, 5] : [1, 5, 10]),
      2 => (_ara(const [6, 11, 20, 30, 50][s], const [20, 30, 50, 75, 100][s]), s < 2 ? [1, 5, 10] : [1, 5, 10, 20, 50]),
      _ => (_ara(const [20, 50, 80, 120, 200][s], const [60, 100, 150, 250, 400][s]), [1, 5, 10, 20, 50, 100]),
    };
    final urun = const ['simit', 'poğaça', 'ayran', 'kitap', 'top'][_r.nextInt(5)];
    final en = paralar.where((p) => p <= fiyat).last;
    return Soru(
      oyun: ada.oyun,
      konu: ada.konu,
      a: fiyat,
      b: const {'simit': 0, 'poğaça': 1, 'ayran': 2, 'kitap': 3, 'top': 4}[urun]!,
      cevap: fiyat,
      topla: true,
      yazi: 'Tam $fiyat lira öde',
      okunus: 'Bu $urun $fiyat lira. Tam $fiyat lira öde.',
      ipucu: 'Önce $en lira koy, sonra kalanı tamamla.',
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
