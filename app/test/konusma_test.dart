import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/konusma.dart';
import 'package:matematik/cekirdek/konusma_paketi.dart';

import 'araclar/konusma_metinleri.dart';

void main() {
  final yerler = (jsonDecode(File('assets/konusma/elif.json').readAsStringSync()) as Map<String, dynamic>).map((k, v) => MapEntry(k, ((v as List)[0] as int, v[1] as int)));
  final bin = File('assets/konusma/elif.bin').readAsBytesSync();
  final paket = KonusmaPaketi(bin.buffer.asByteData(), yerler);

  test('sayılar okunur', () {
    expect({for (final n in [0, 7, 10, 48, 100, 101, 348, 1000, 1001, 2340, 10000]) n: sayiOku(n)}, {
      0: 'sıfır', 7: 'yedi', 10: 'on', 48: 'kırk sekiz', 100: 'yüz', 101: 'yüz bir', //
      348: 'üç yüz kırk sekiz', 1000: 'bin', 1001: 'bin bir', 2340: 'iki bin üç yüz kırk', 10000: 'on bin',
    });
  });

  test('söyleniş: ad okunmaz, uzun ipucu sadeleşir, öykü tek cümledir', () {
    expect(soylenis('Merhaba, Ela!'), 'Merhaba!');
    expect(soylenis('Bravo Ali Can! 6 yıldız kazandın. Bir de hediyen var, kutuya dokun.'), 'Bravo! 6 yıldız kazandın. Bir de hediyen var, kutuya dokun.');
    expect(soylenis('348 sayısına önce 200 ekle, sonra 15 ekle.'), 'Önce yüzlükleri ekle, sonra kalanı ekle.');
    expect(soylenis('Çarpma: 6 sıra var, her sırada 15 yıldız.'), 'Çarpma:');
    expect(bulmacaSoylenisi('Mırnav’ın 12 balonu vardı, 5 tanesi patladı. Kaç balonu kaldı?', 12, 5, '-'), 'Mırnav’ın balonları vardı, birkaçı patladı. 12 eksi 5 kaç eder?');
    expect(bulmacaSoylenisi('Sunucudan gelen yeni öykü', 3, 4, 'x'), 'Hadi bulmacayı çözelim! 3 çarpı 4 kaç eder?');
  });

  test('oyunun söylediği her cümlenin kaydı vardır', () {
    final eksik = <String>{};
    for (final m in butunSozler(300, 91).toSet()) {
      final c = cumleler(m);
      if (konusmaPlani(m, paket.varMi).length != c.length || c.isEmpty) eksik.add(m);
    }
    expect(eksik, isEmpty);
  });

  test('paket: her parça bütün karelerden oluşur', () {
    expect(yerler.values.fold(0, (t, y) => t + y.$2), bin.length);
    for (final MapEntry(:key, value: (yer, boy)) in yerler.entries) {
      expect(boy % KonusmaPaketi.kareBayt, 0, reason: key);
      expect(KonusmaPaketi.sure(boy).inMilliseconds, inInclusiveRange(200, 7000), reason: key);
      for (var i = yer; i < yer + boy; i += KonusmaPaketi.kareBayt) {
        expect((bin[i], bin[i + 1] & 0xE0), (0xFF, 0xE0), reason: key);
      }
    }
    final a = paket.birlestir('3 artı 4 kaç eder?')!, b = paket.birlestir('3 artı 4 kaç eder? Bravo!')!;
    expect(b.length, greaterThan(a.length));
    expect(paket.birlestir('Hiç kaydedilmemiş bir söz.'), isNull);
  });
}
