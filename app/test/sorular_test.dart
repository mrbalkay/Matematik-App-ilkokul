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
          }
        }
      }
    }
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
