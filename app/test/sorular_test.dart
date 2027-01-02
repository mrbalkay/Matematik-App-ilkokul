import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/cekirdek/sorular.dart';

void main() {
  test('her ada ve basamakta 400 soru: cevap doğru, seçenekler geçerli', () {
    final u = SoruUretici(Random(1));
    for (final ada in dunyalar.expand((d) => d.adalar)) {
      for (var s = 0; s <= enYuksekSeviye; s++) {
        for (var i = 0; i < 400; i++) {
          final q = u.uret(ada, s);
          final yer = '${ada.id} s$s ${q.imza} ${q.secenekler}';
          expect(q.oyun, ada.oyun, reason: yer);
          expect(q.ipucu, isNotEmpty);
          if (!q.topla) {
            expect(q.secenekler.toSet().length, q.secenekler.length, reason: 'yinelenen seçenek $yer');
            expect(q.secenekler, contains(q.cevap), reason: yer);
            expect(q.secenekler.every((x) => x >= 0), isTrue, reason: yer);
          }
          switch (q.oyun) {
            case OyunTuru.balon:
              expect(q.cevap, q.konu == Konu.toplama ? q.a + q.b : q.a - q.b, reason: yer);
              expect(q.a > 0 && q.b > 0 && q.cevap > 0, isTrue, reason: yer);
              expect(q.secenekler.length, 4);
            case OyunTuru.meyve:
              expect(q.cevap, q.a);
              expect(q.b, inInclusiveRange(q.a, 20), reason: yer);
            case OyunTuru.tren:
              expect(q.dizi.length, 5);
              expect(q.a, inInclusiveRange(2, 4));
              expect(q.cevap, q.dizi[q.a]);
              expect(q.dizi.every((x) => x >= 0), isTrue, reason: yer);
              for (var k = 1; k < 5; k++) {
                expect(q.dizi[k] - q.dizi[k - 1], q.b, reason: yer);
              }
            case OyunTuru.roket:
              if (q.bolme) {
                expect(q.cevap * q.b, q.a, reason: yer);
              } else {
                expect(q.cevap, q.a * q.b, reason: yer);
              }
              expect(q.secenekler.length, 3);
            case OyunTuru.pizza:
              expect(q.a, inInclusiveRange(1, q.b), reason: yer);
              expect(q.dizi.single, inInclusiveRange(0, pizzaCesitleri.length - 1));
              if (!q.topla) {
                expect(q.secenekler.length, 3, reason: yer);
                expect(q.secenekler.every((x) => x >= 1 && x <= q.b), isTrue, reason: yer);
              }
            case OyunTuru.dukkan:
              expect(q.a, greaterThan(0));
              // 1 lira her zaman var: her fiyat ödenebilir. En az para sayısı tezgâha sığar.
              var kalan = q.a, adet = 0;
              for (final p in q.secenekler.reversed) {
                adet += kalan ~/ p;
                kalan %= p;
              }
              expect(kalan, 0);
              expect(adet, lessThanOrEqualTo(12), reason: yer);
            case OyunTuru.tahterevalli:
              final sirali = [...q.dizi]..sort(), g = KiyasGorevi.values[q.b];
              expect(q.dizi.toSet().length, q.dizi.length, reason: yer);
              expect(q.dizi.length, q.topla ? inInclusiveRange(3, 4) : 2, reason: yer);
              expect(q.cevap, g == KiyasGorevi.buyuk || g == KiyasGorevi.azalan ? sirali.last : sirali.first, reason: yer);
            case OyunTuru.sekil:
              final x = Sekil.values[q.a];
              switch (SekilGorevi.values[q.b]) {
                case SekilGorevi.bul:
                  expect(q.dizi.where((i) => i == q.a).length, q.cevap, reason: yer);
                  expect(q.cevap, inInclusiveRange(1, q.dizi.length - 1), reason: yer);
                  if (x == Sekil.dikdortgen) expect(q.dizi, isNot(contains(Sekil.kare.index)), reason: 'kare de dikdörtgendir');
                case SekilGorevi.kenar || SekilGorevi.kose:
                  expect(q.cevap, x.kenar, reason: yer);
                case SekilGorevi.cevre:
                  expect(q.cevap, 2 * (q.dizi[0] + q.dizi[1]), reason: yer);
                  expect(x == Sekil.kare, q.dizi[0] == q.dizi[1], reason: yer);
              }
              if (!q.topla) expect(q.secenekler.length, 3, reason: yer);
            case OyunTuru.saat:
              for (final z in [q.a, q.cevap, ...q.secenekler]) {
                expect(z, inInclusiveRange(60, 779), reason: yer);
                expect(z % 5, 0, reason: yer);
                expect(z, isNot(750), reason: '12.30 "yarım" okunur');
              }
              if (q.dizi.isNotEmpty) expect(q.cevap, saatDuzelt(q.dizi[0] + q.dizi[1]), reason: yer);
              if (!q.topla) expect(q.secenekler.length, 3, reason: yer);
          }
        }
      }
    }
  });

  test('saat Türkçe okunur', () {
    expect({for (final z in [180, 450, 435, 465, 440, 755, 775]) saatYazisi(z): saatSozu(z)}, {
      '3.00': 'Saat üç.', '7.30': 'Saat yedi buçuk.', '7.15': 'Saat yediyi çeyrek geçiyor.', '7.45': 'Saat sekize çeyrek var.', //
      '7.20': 'Saat yediyi yirmi geçiyor.', '12.35': 'Saat bire yirmi beş var.', '12.55': 'Saat bire beş var.',
    });
    expect([for (final z in [780, 60, 59, 1500]) saatDuzelt(z)], [60, 60, 779, 60]);
  });

  test('aynı turda soru yinelenmez (mümkün olduğunda)', () {
    final u = SoruUretici(Random(2));
    final ada = adaBul('2-toplama');
    final gorulen = <String>{};
    for (var i = 0; i < turSorusu; i++) {
      final q = u.uret(ada, 2, oncekiler: gorulen);
      expect(gorulen.add(q.imza), isTrue);
    }
  });

  test('her ada ve basamakta bir turluk farklı soru var', () {
    final u = SoruUretici(Random(3));
    for (final ada in dunyalar.expand((d) => d.adalar)) {
      for (var s = 0; s <= enYuksekSeviye; s++) {
        final farkli = {for (var i = 0; i < 600; i++) u.uret(ada, s).imza};
        expect(farkli.length, greaterThanOrEqualTo(turSorusu), reason: '${ada.id} s$s: $farkli');
      }
    }
  });

  // Her ada ve basamaktan [adet] soru
  Iterable<(Ada, int, Soru)> hepsi(int tohum, int adet, {bool Function(Ada)? sec}) sync* {
    final u = SoruUretici(Random(tohum));
    for (final ada in dunyalar.expand((d) => d.adalar).where(sec ?? (_) => true)) {
      for (var s = 0; s <= enYuksekSeviye; s++) {
        for (var i = 0; i < adet; i++) {
          yield (ada, s, u.uret(ada, s));
        }
      }
    }
  }

  test('üç seçenekte cevap hep ortanca değildir', () {
    final orta = <String, int>{}, toplam = <String, int>{};
    for (final (ada, s, q) in hepsi(5, 600)) {
      if (q.secenekler.length != 3 || q.topla) continue;
      final k = '${ada.id} s$s';
      toplam.update(k, (v) => v + 1, ifAbsent: () => 1);
      orta.update(k, (v) => v + (([...q.secenekler]..sort())[1] == q.cevap ? 1 : 0), ifAbsent: () => 0);
    }
    expect(toplam, isNotEmpty);
    for (final k in toplam.keys) {
      expect(orta[k]! / toplam[k]!, inInclusiveRange(.15, .55), reason: k);
    }
  });

  test('onar saymada cevap tek sıfırlı seçenek değildir', () {
    for (final (_, _, q) in hepsi(6, 200, sec: (a) => a.id == '2-oruntu').where((e) => e.$3.b.abs() == 10)) {
      expect(q.secenekler.every((x) => x % 10 == 0), isTrue, reason: '${q.secenekler}');
    }
  });

  test('aynı turda yalnızca süsü değişen soru yinelenmez', () {
    for (final id in const ['1-sayma', '1-para', '2-para', '3-para']) {
      for (var tohum = 0; tohum < 40; tohum++) {
        final u = SoruUretici(Random(tohum)), once = <String>{}, yazilar = <String>{};
        for (var i = 0; i < turSorusu; i++) {
          final q = u.uret(adaBul(id), 0, oncekiler: once);
          once.add(q.imza);
          expect(yazilar.add('${q.yazi}${q.a}'), isTrue, reason: '$id: ${q.yazi}');
        }
      }
    }
  });

  test('kesirde aynı görev art arda gelmez', () {
    for (final ada in dunyalar.expand((d) => d.adalar).where((a) => a.konu == Konu.kesir)) {
      for (var s = 0; s <= enYuksekSeviye; s++) {
        for (var tohum = 0; tohum < 100; tohum++) {
          final u = SoruUretici(Random(tohum)), once = <String>{};
          String? son;
          for (var i = 0; i < turSorusu; i++) {
            final q = u.uret(ada, s, oncekiler: once);
            once.add(q.imza);
            expect(q.gorev, isNot(son), reason: '${ada.id} s$s');
            son = q.gorev;
          }
        }
      }
    }
  });

  test('"en küçüğe dokun" kestirmesi işe yaramaz: çıkarma ve kesir', () {
    final en = <String, int>{}, toplam = <String, int>{};
    for (final (ada, s, q) in hepsi(12, 3000, sec: (a) => a.konu == Konu.cikarma || (a.konu == Konu.kesir && a.sinif > 2))) {
      if (q.topla) continue;
      final k = '${ada.id} s$s';
      toplam.update(k, (v) => v + 1, ifAbsent: () => 1);
      en.update(k, (v) => v + (q.secenekler.reduce(min) == q.cevap ? 1 : 0), ifAbsent: () => q.secenekler.reduce(min) == q.cevap ? 1 : 0);
    }
    // Çok küçük sayılarda (1. sınıf ilk basamak, üçte bir) altta yer yoktur
    for (final k in toplam.keys.where((k) => k != '1-cikarma s0' && k != '3-kesir s0')) {
      expect(en[k]! / toplam[k]!, lessThan(k.contains('kesir') ? .37 : .38), reason: k);
    }
  });

  test('tek parayla ödenen fiyatta ipucu kalandan söz etmez', () {
    for (final (_, _, q) in hepsi(13, 400, sec: (a) => a.konu == Konu.para)) {
      expect(q.ipucu.contains('kalan'), !q.secenekler.contains(q.a), reason: '${q.yazi}: ${q.ipucu}');
    }
  });

  test('para ipucu duruma uyar ve uygulanınca sonuca götürür', () {
    final r = Random(14);
    for (final (_, _, q) in hepsi(14, 60, sec: (a) => a.konu == Konu.para)) {
      final konan = [for (var i = 0; i < 1 + r.nextInt(6); i++) q.secenekler[r.nextInt(q.secenekler.length)]];
      for (var adim = 0; konan.fold(0, (t, p) => t + p) != q.a; adim++) {
        expect(adim, lessThan(40), reason: '${q.a}: $konan');
        final ipucu = konan.isEmpty ? '' : q.paraIpucu(konan, enCok: 40);
        final geri = RegExp(r'(\d+) lirayı geri al').firstMatch(ipucu), koy = RegExp(r'(?:Önce (\d+) lira koy|^(\d+) lira daha koy)').firstMatch(ipucu.isEmpty ? q.ipucu.replaceFirst(RegExp(r'^(?=\d)'), 'Önce ') : ipucu);
        geri != null ? expect(konan.remove(int.parse(geri[1]!)), isTrue, reason: ipucu) : konan.add(int.parse((koy![1] ?? koy[2])!));
      }
      expect(q.paraIpucu(konan, enCok: 40), contains('Tamam'));
    }
  });

  test('üleştirme ekleri', () {
    expect([for (var i = 1; i <= 10; i++) ulestirme(i)], ['1’er', '2’şer', '3’er', '4’er', '5’er', '6’şar', '7’şer', '8’er', '9’ar', '10’ar']);
  });

  test('ipuçları somut ve doğru: toplama, çıkarma, çarpma', () {
    for (final (ada, _, q) in hepsi(7, 400, sec: (a) => const {Konu.toplama, Konu.cikarma, Konu.carpma}.contains(a.konu))) {
      final yer = '${ada.id} ${q.yazi} => ${q.ipucu}';
      expect(q.ipucu, isNot(contains('birkaç')), reason: yer);
      expect(q.ipucu, isNot(contains('× 0')), reason: yer);
      if (q.konu == Konu.cikarma) expect(q.ipucu, isNot(contains('sayısına')), reason: yer);
      // "Önce n çıkar, m kalsın. Sonra k çıkar." adımları soruyla tutar
      final m = RegExp(r'^Önce (\d+) (ekle|çıkar), (\d+) (?:olsun|kalsın)\. Sonra (\d+)').firstMatch(q.ipucu);
      if (m != null) {
        final n = int.parse(m[1]!), ara = int.parse(m[3]!), k = int.parse(m[4]!);
        expect(ara % 10, 0, reason: yer);
        expect(m[2] == 'ekle' ? ara + k : ara - k, q.cevap, reason: yer);
        expect(n + k, min(q.konu == Konu.cikarma ? q.b : q.a, q.b), reason: yer);
      }
    }
  });

  test('4. sınıf toplama ve çıkarma: en az üç basamaklı, birler basamağı kullanılır', () {
    final l = [for (final (_, _, q) in hepsi(8, 300, sec: (a) => a.sinif == 4 && a.oyun == OyunTuru.balon)) q];
    expect(l.every((q) => q.a >= 100 && q.b >= 100 && q.cevap >= 100), isTrue);
    expect(l.where((q) => q.b % 10 != 0).length / l.length, greaterThan(.8));
  });

  test('1. ve 2. sınıf kesir: dil düzeye uygun, basamaklar farklı', () {
    final paydalar = <String, Set<int>>{};
    for (final (ada, s, q) in hepsi(9, 300, sec: (a) => a.konu == Konu.kesir && a.sinif <= 2)) {
      paydalar.putIfAbsent('${ada.sinif}$s', () => {}).add(q.b);
      if (ada.sinif == 1 || s < 3) expect('${q.yazi} ${q.okunus}', isNot(matches(RegExp(r'\d/|dörtte|Ne kadarı'))));
      if (q.yazi.contains('yarısını')) expect(q.a * 2, q.b);
      if (q.yazi.contains('çeyreğini')) expect(q.a * 4, q.b);
    }
    expect(paydalar['10'], {2});
    expect(paydalar['14'], {6, 8, 10});
    expect(paydalar['20'], isNot(paydalar['24']));
  });

  test('taşıma görevlerinde Tamam söylenir; dükkânda ürün fiyata uyar', () {
    for (final (_, _, q) in hepsi(10, 200)) {
      // Sıralama ve şekil bulma, son dokunuşla kendiliğinden biter
      if (q.topla && q.oyun != OyunTuru.tahterevalli && q.oyun != OyunTuru.sekil) expect(q.okunus, contains('Tamam'));
      if (q.oyun == OyunTuru.dukkan) expect(q.b <= 2, q.a <= 40, reason: q.okunus);
    }
  });

  test('örüntü: 1. sınıf 35’i geçmez, 2. sınıf katlardan başlar', () {
    for (final (ada, _, q) in hepsi(11, 200, sec: (a) => a.konu == Konu.oruntu && a.sinif <= 2)) {
      ada.sinif == 1 ? expect(q.dizi.every((x) => x <= 35), isTrue) : expect(q.dizi.every((x) => x % q.b == 0), isTrue, reason: '${q.dizi}');
      if (ada.sinif == 1 && q.b.abs() == 5) expect(q.b > 0 && q.dizi.first % 5 == 0, isTrue);
    }
  });

  test('zorluk: 3 doğru çıkarır, 2 yanlış indirir, sınırda kalır', () {
    final u = Uyarlama(0);
    for (var i = 0; i < 3; i++) {
      u.isle(true);
    }
    expect(u.seviye, 1);
    u.isle(false);
    expect(u.seviye, 1);
    u.isle(false);
    expect(u.seviye, 0);
    u
      ..isle(false)
      ..isle(false);
    expect(u.seviye, 0);
    final y = Uyarlama(4);
    for (var i = 0; i < 9; i++) {
      y.isle(true);
    }
    expect(y.seviye, 4);
  });

  test('yıldız en az 1, en çok 3', () {
    expect([for (var i = 0; i <= 6; i++) yildizHesapla(i)], [1, 1, 1, 2, 2, 3, 3]);
  });
}
