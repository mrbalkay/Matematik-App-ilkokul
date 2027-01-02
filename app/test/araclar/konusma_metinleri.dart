// Oyunun söyleyebileceği bütün cümleleri toplar: ses-uretim/cumleler.txt (kaydedilecek parçalar)
//   flutter test test/araclar/konusma_metinleri.dart

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/bildirim_plan.dart';
import 'package:matematik/cekirdek/konusma.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/cekirdek/sorular.dart';
import 'package:matematik/karakterler/cikartma_cizim.dart';
import 'package:matematik/karakterler/karakter.dart';

/// Bir kalıbın bundan az çeşidi varsa cümleler bölünmeden kaydedilir
const enCokTam = 70;

/// En sık duyulan sorular: 20'ye kadar olan sayı, ardındaki sözle birlikte kaydedilir
const bitisikler = {'# yıldız var.', '# artı # kaç eder?', '# eksi # kaç eder?', '# çarpı # kaç eder?', '# lira.', 'Bu simit # lira.', 'Bu poğaça # lira.', 'Bu ayran # lira.', 'Bu kitap # lira.', 'Bu top # lira.'};

/// Az çeşitli olsa da sayıdan bölünenler: sayı nasıl olsa kayıtlıdır
const bolunenler = {'# yıldız var.', 'Cevap: #.', 'Bu simit # lira.', 'Bu poğaça # lira.', 'Bu ayran # lira.', '# çarpı # kaç eder?', '#', '# onluk'};
final _kucukler = {for (var i = 1; i <= 20; i++) sayiOku(i)};

/// Sayıya bağlı olmayan ve ekranlara dağılmış sözler
Iterable<String> sabitler() sync* {
  yield* const [
    'Merhaba! Ben Mırnav. Hadi birlikte oynayalım!', 'Kim oynuyor?', 'Merhaba!', //
    'Merhaba! Sana ne diyelim? Arkadaşını ve sınıfını da seç.', 'Önce takma adını yaz.', 'Arkadaşını seç', 'Kaçıncı sınıftasın?',
    'Hadi oynayalım! Sarı düğmeye dokun.', 'Bitince Tamam’a dokun.', 'Burası şimdilik kilitli.', 'Burası yakında açılacak!',
    'Bugünlük bu kadar! Yarın görüşürüz.', 'Seni oyuna çağırayım mı? Bir büyüğüne sor.', 'Harika gidiyorsun!', 'Bravo!',
    'Bir de hediyen var, kutuya dokun.', 'Sade hâlim de çok güzel!', 'Ne güzel!', 'Çok güzel! İstersen alalım.', 'Yaşasın!',
    'Sıradaki bu! Yeni bir ada bitir ya da üç yıldız al, senin olsun.', 'Burada kim saklanıyor acaba?',
    'Gölgesine bak, ne olduğunu bulabilir misin?', 'Biraz daha oyna, o da gelecek!', 'Hadi bulmacayı çözelim!',
  ];
  yield* ovguler;
  // Seyrek çıkan ipuçları: örneklemeye bırakılmaz
  for (var i = 1; i <= 9; i++) {
    for (final b in const ['onluk', 'yüzlük', 'binlik']) {
      yield '10000 sayısına $i $b ekle.';
      yield '10000 sayısından $i $b çıkar.';
    }
  }
  for (var z = 60; z < 780; z += 5) {
    if (z != 750) yield saatSozu(z);
  }
  for (final t in KarakterTuru.values) {
    yield 'Ben ${t.ad}.';
  }
  for (final k in const ['Atkı', 'Kâşif şapkası', 'Kondüktör şapkası', 'Aşçı şapkası', 'Astronot giysisi', 'Taç']) {
    yield '$k bana çok yakıştı!';
    yield '$k artık senin.';
  }
  for (final c in cikartmaBilgileri.values) {
    yield c.soz;
    yield 'Yeni çıkartma: ${c.ad}';
  }
  yield '5 yıldız daha topla, senin olsun.';
  for (var i = 1; i <= 12; i++) {
    yield '$i yıldız kazandın.';
  }
  const durak = ['adasını', 'durağını', 'gezegenini', 'binasını'];
  for (final d in dunyalar) {
    yield '${d.sinif}. sınıf. ${d.ad}';
    yield '${d.sinif}. sınıf';
    for (final a in d.adalar) {
      yield 'Şimdi ${a.ad} oynayalım.';
      yield 'Önce ${a.ad} ${durak[d.sinif - 1]} bitir!';
      yield 'Yeni ada açıldı: ${a.ad}.';
    }
  }
}

/// Üretici binlerce kez çalıştırılır; yönlendirmeli ipuçları da gezilir
Iterable<String> sorular(int tur, Random r) sync* {
  final u = SoruUretici(r);
  for (final a in dunyalar.expand((d) => d.adalar)) {
    for (var s = 0; s <= enYuksekSeviye; s++) {
      for (var i = 0; i < tur; i++) {
        final q = u.uret(a, s);
        yield q.okunus;
        yield q.ipucuOkunus ?? q.ipucu;
        if (q.dogruSoz case final m?) yield m;
        if (q.oyun == OyunTuru.pizza && q.topla) {
          for (var k = 0; k <= q.b; k++) {
            yield q.dilimIpucu(k);
          }
        }
        if (q.oyun == OyunTuru.dukkan) {
          final konan = <int>[];
          for (var k = 0; k < 12; k++) {
            konan.add(q.secenekler[r.nextInt(q.secenekler.length)]);
            yield q.paraIpucu(konan, enCok: 12);
            if (konan.fold(0, (t, p) => t + p) > q.a) konan.removeLast();
          }
        }
      }
    }
  }
}

Iterable<String> bulmacalar(int tur, Random r) sync* {
  for (final k in Kalip.listeCoz(File('assets/bildirimler.json').readAsStringSync()).where((k) => k.hedef == Hedef.bulmaca)) {
    for (var s = k.islem == 'x' ? 2 : 1; s <= 4; s++) {
      for (var i = 0; i < tur; i++) {
        final (a, b) = bulmacaSayilari(k.islem!, s, r);
        yield bulmacaSoylenisi(k.metin.replaceAll('{a}', '$a').replaceAll('{b}', '$b'), a, b, k.islem!);
        yield switch (k.islem) { '+' => '$a sayısından başla, $b tane daha say.', '-' => '$a sayısından geriye $b tane say.', _ => '$b sayısını $a kez topla.' };
        yield 'Bravo! Cevap ${switch (k.islem) { '+' => a + b, '-' => a - b, _ => a * b }}.';
      }
    }
  }
}

/// Dokundukça sayılan sayılar ve roketteki ara toplamlar
Iterable<String> sayilar() sync* {
  for (var i = 1; i <= 100; i++) {
    yield '$i';
  }
  // Sıralama merdivenine konan sayı okunur: 9999'a kadar her sayı bu parçalardan kurulur
  for (var i = 101; i < 10000; i += 7) {
    yield '$i';
  }
  for (var i = 100; i < 10000; i += 100) {
    yield '$i';
  }
  for (var x = 2; x <= 10; x++) {
    for (var y = 2; y <= 49; y++) {
      for (var i = 1; i <= x; i++) {
        yield '${i * y}';
        if (y > 10) yield '${x * (y ~/ 10 * 10)}';
      }
      if (y % 10 == 0) yield '${x * (y ~/ 10)} onluk';
    }
  }
}

/// Oyunun söylediği her şey; [tur] büyüdükçe rastgele sorular daha çok çeşitlenir
Iterable<String> butunSozler(int tur, int tohum) {
  final r = Random(tohum);
  return [sabitler(), sorular(tur, r), bulmacalar(tur, r), sayilar()].expand((x) => x);
}

void main() {
  test('cümle listesi', () {
    final kalip = <String, Set<String>>{};
    for (final m in butunSozler(1500, 5)) {
      for (final c in cumleler(m)) {
        (kalip[c.replaceAll(RegExp(r'\d+'), '#')] ??= {}).add(c);
      }
    }
    final parca = <String>{};
    for (final e in kalip.entries) {
      if (e.value.length <= enCokTam && !bolunenler.contains(e.key)) {
        parca.addAll(e.value.map(tamCumle));
        continue;
      }
      for (final p in e.value.expand(sayidanBol)) {
        p.sayi == null || (bitisikler.contains(e.key) && _kucukler.any((k) => p.bitisik == '$k${p.bitisik.substring(p.sayi!.length - 2)}')) ? parca.add(p.bitisik) : parca.addAll([p.sayi!, p.ek!]);
      }
    }
    for (var n = 1; n <= 99; n++) {
      parca.addAll([sayiOku(n), suren(sayiOku(n))]);
    }
    for (var n = 1; n <= 9; n++) {
      parca.addAll([for (final k in [n * 100, n * 1000, 10000]) ...[sayiOku(k), suren(sayiOku(k))]]);
    }
    final sirali = kalip.entries.toList()..sort((a, b) => b.value.length - a.value.length);
    for (final e in sirali.take(60)) {
      // ignore: avoid_print
      print('${e.value.length}\t${e.key}');
    }
    // ignore: avoid_print
    print('kalıp ${kalip.length}, toplam parça ${parca.length}, harf ${parca.fold(0, (t, p) => t + p.length)}');
    File('../ses-uretim/cumleler.txt').writeAsStringSync('${(parca.toList()..sort()).join('\n')}\n', encoding: utf8);
  });
}
