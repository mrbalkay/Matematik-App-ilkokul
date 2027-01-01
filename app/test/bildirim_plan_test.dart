import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/bildirim_plan.dart';
import 'package:matematik/karakterler/karakter.dart';

final kaliplar = Kalip.listeCoz(File('assets/bildirimler.json').readAsStringSync());

HatirlatmaAyari ayar(int n) => HatirlatmaAyari(haftaIci: varsayilanSaatler(n, haftaSonu: false), haftaSonu: varsayilanSaatler(n, haftaSonu: true));

/// 5 Ocak 2027 Salı
DateTime an(int gun, [int saat = 8, int dakika = 0]) => DateTime.utc(2027, 1, gun, saat, dakika);

void denetle(List<PlanliBildirim> p, DateTime simdi) {
  expect(p.length, lessThanOrEqualTo(enCokBekleyen));
  expect({for (final b in p) b.id}.length, p.length);
  for (final b in p) {
    final d = b.zaman.hour * 60 + b.zaman.minute;
    expect(d, greaterThanOrEqualTo(9 * 60), reason: '09.00 öncesi: ${b.zaman}');
    expect(d, lessThan(20 * 60), reason: '20.00 sonrası: ${b.zaman}');
    if (!haftaSonuMu(b.zaman)) expect(d, greaterThanOrEqualTo(15 * 60 + 30), reason: 'okul saati: ${b.zaman}');
    expect(b.zaman.difference(simdi).inMinutes, greaterThanOrEqualTo(enYakinDakika));
    expect(b.zaman.difference(simdi).inDays, lessThan(planGunu));
    expect('${b.baslik} ${b.metin}', isNot(contains(RegExp(r'[{}]|null'))));
    expect(b.id, lessThan(1 << 31));
  }
}

void main() {
  test('yerleşik metinler: en az 30, geçerli, baskısız', () {
    final ham = File('assets/bildirimler.json').readAsStringSync();
    expect(kaliplar.length, greaterThanOrEqualTo(60));
    expect('"kod"'.allMatches(ham).length, kaliplar.length, reason: 'hepsi doğrulamadan geçer');
    expect({for (final k in kaliplar) k.kod}.length, kaliplar.length);
    expect({for (final k in kaliplar) k.metin}.length, kaliplar.length);
    for (final k in kaliplar) {
      final t = '${k.baslik} ${k.metin}'.toLowerCase();
      for (final s in ['özle', 'nerede kaldın', 'üzgün', 'üzül', 'ağla', 'kaçırma', 'son şans', 'hemen', 'acele', 'unuttun', 'satın', 'pro ', "'"]) {
        expect(t, isNot(contains(s)), reason: '${k.kod}: $s');
      }
      expect(k.baslik.length, lessThanOrEqualTo(40));
      expect(k.metin.length, lessThanOrEqualTo(110));
      // Sunucunun kalıp kodu deseni
      expect(k.kod, matches(RegExp(r'^[a-z0-9]{1,20}([_-][a-z0-9]{1,16}){0,4}$')));
    }
    for (final t in KarakterTuru.values) {
      expect(kaliplar.where((k) => k.karakter == t).length, greaterThan(8));
    }
  });

  test('varsayılan saatler kurallara uyar', () {
    for (final hs in [false, true]) {
      for (var n = 1; n <= enCokGunluk; n++) {
        final l = varsayilanSaatler(n, haftaSonu: hs);
        expect(l.length, n);
        expect(saatleriDogrula(l, n, haftaSonu: hs), same(l));
        expect(l.every((d) => d % saatAdimi == 0), isTrue);
      }
    }
    expect(saatleriDogrula([8 * 60], 1, haftaSonu: false), varsayilanSaatler(1, haftaSonu: false), reason: 'okul saati kabul edilmez');
    expect(saatleriDogrula([21 * 60], 1, haftaSonu: true), varsayilanSaatler(1, haftaSonu: true));
    expect(saatleriDogrula([960, 970], 2, haftaSonu: false), varsayilanSaatler(2, haftaSonu: false));
  });

  test('saat sınırları komşulara ve sessiz saatlere çarpar', () {
    final l = [945, 1020, 1095, 1155];
    expect(saatSiniri(l, 0, haftaSonu: false), (ilk: 930, son: 975));
    expect(saatSiniri(l, 1, haftaSonu: false), (ilk: 990, son: 1050));
    expect(saatSiniri(l, 3, haftaSonu: false), (ilk: 1140, son: 1170));
  });

  test('her sıklıkta, sınıfta ve saatte iki haftalık plan kurallıdır', () {
    for (var n = 1; n <= 4; n++) {
      for (var sinif = 1; sinif <= 4; sinif++) {
        for (final saat in [0, 9, 15, 16, 19, 23]) {
          final simdi = an(5 + sinif, saat, 20), p = planla(simdi: simdi, ayar: ayar(n), kaliplar: kaliplar, baglam: Baglam(sinif: sinif, ada: 'Toplama', kalan: 1));
          denetle(p, simdi);
          expect(p.length, greaterThanOrEqualTo(n * 13), reason: '$n kez, $sinif. sınıf, $saat');
          expect({for (final b in p) b.metin}.length, p.length, reason: 'yineleme yok');
        }
      }
    }
  });

  test('doksan gün boyunca her gün açılan uygulamada aynı metin iki hafta içinde yinelenmez', () {
    for (final (n, sinif) in [(3, 1), (4, 1), (4, 3)]) {
      var gecmis = <PlanliBildirim>[];
      final gonderilen = <PlanliBildirim>[];
      var yer = 0;
      for (var g = 0; g < 90; g++) {
        final simdi = an(1).add(Duration(days: g));
        final p = planla(simdi: simdi, ayar: ayar(n), kaliplar: kaliplar, baglam: Baglam(sinif: sinif), gecmis: gecmis);
        denetle(p, simdi);
        gecmis = gecmisiGuncelle(gecmis, p, simdi);
        gonderilen.addAll(p.where((b) => b.gun == gunYazi(simdi)));
        yer += n;
        expect(gecmis.length, lessThan(130), reason: 'geçmiş büyümez');
      }
      for (var i = 0; i < gonderilen.length; i++) {
        for (var j = i + 1; j < gonderilen.length; j++) {
          final fark = gonderilen[j].zaman.difference(gonderilen[i].zaman).inDays;
          if (fark < 13) expect(gonderilen[i].metin, isNot(gonderilen[j].metin));
        }
      }
      // Metin yetmediğinde susulur, ama bu seyrek olmalı
      expect(gonderilen.length / yer, greaterThan(.9), reason: '$n kez, $sinif. sınıf: ${gonderilen.length}/$yer');
      final bulmacasiz = {for (final b in gonderilen) b.gun}.difference({for (final b in gonderilen) if (b.hedef == Hedef.bulmaca) b.gun});
      expect(bulmacasiz.length, lessThan(5), reason: 'hemen her gün bir bulmaca');
    }
  });

  test('yeniden planlanınca aynı kalır; saati değişen yenilenir, ötekiler korunur', () {
    final simdi = an(5), b = const Baglam(sinif: 2);
    final p = planla(simdi: simdi, ayar: ayar(3), kaliplar: kaliplar, baglam: b);
    expect(planla(simdi: simdi, ayar: ayar(3), kaliplar: kaliplar, baglam: b, gecmis: p), p);
    final sonra = an(5, 16);
    final ikinci = planla(simdi: sonra, ayar: ayar(3), kaliplar: kaliplar, baglam: b, gecmis: p);
    expect(ikinci.where((x) => p.contains(x)).length, greaterThan(36));
    final a = HatirlatmaAyari(haftaIci: [945, 1050, 1125], haftaSonu: varsayilanSaatler(3, haftaSonu: true));
    final d = planla(simdi: simdi, ayar: a, kaliplar: kaliplar, baglam: b, gecmis: p);
    expect(d.where((x) => x.zaman.hour == 17 && x.zaman.minute == 30), isNotEmpty);
    expect(d.where((x) => x.sira == 0), p.where((x) => x.sira == 0));
  });

  test('bugün: oynandıysa hiç, kardeş oynamadıysa yalnızca son; yarın etkilenmez', () {
    final simdi = an(5, 9);
    List<PlanliBildirim> bugun(int n) => planla(simdi: simdi, ayar: ayar(3), kaliplar: kaliplar, baglam: const Baglam(), bugunEnCok: n).where((b) => b.gun == '2027-01-05').toList();
    expect(bugun(4).length, 3);
    expect(bugun(1).single.zaman, an(5, 18, 45));
    expect(bugun(0), isEmpty);
    expect(planla(simdi: simdi, ayar: ayar(3), kaliplar: kaliplar, baglam: const Baglam(), bugunEnCok: 0).length, 39);
  });

  test('uygulamadan yeni çıkan çocuk bir saat çağrılmaz', () {
    final p = planla(simdi: an(5, 16, 30), ayar: ayar(3), kaliplar: kaliplar, baglam: const Baglam());
    expect(p.first.zaman, an(5, 18, 45), reason: '17.15 çok yakın');
  });

  test('koşullu metinler: ada, çıkartma, çarpma, hafta sonu', () {
    final k = {for (final x in kaliplar) x.kod: x};
    expect(k['ada_sirada']!.uygun(const Baglam()), isFalse);
    expect(k['ada_sirada']!.uygun(const Baglam(ada: 'Toplama')), isTrue);
    expect(k['cikartma_az']!.uygun(const Baglam()), isFalse);
    expect(k['cikartma_az']!.uygun(const Baglam(kalan: 2)), isTrue);
    expect(k['bulmaca_sepet']!.uygun(const Baglam()), isFalse, reason: '1. sınıfta çarpma yok');
    for (var g = 1; g < 28; g++) {
      for (final b in planla(simdi: an(g), ayar: ayar(4), kaliplar: kaliplar, baglam: const Baglam())) {
        if (b.kod.startsWith('hs_')) expect(haftaSonuMu(b.zaman), isTrue);
        if (b.kod == 'okul_sonrasi') expect(haftaSonuMu(b.zaman), isFalse);
      }
    }
  });

  test('takma ad yalnızca ebeveyn açtıysa metne girer', () {
    String hepsi(String? ad) => planla(simdi: an(5), ayar: ayar(3), kaliplar: kaliplar, baglam: Baglam(takmaAd: ad)).map((b) => '${b.baslik} ${b.metin}').join();
    expect(hepsi(null), isNot(contains('Ela')));
    expect(hepsi('Ela'), contains('Merhaba Ela! '));
  });

  test('bulmaca sayıları sınıfa uygun, cevap artı ve tam', () {
    final r = Random(1);
    for (var s = 1; s <= 4; s++) {
      final ust = [10, 20, 50, 100][s - 1];
      for (var i = 0; i < 3000; i++) {
        final (a, b) = bulmacaSayilari('+', s, r);
        expect(a >= 2 && b >= 2 && a + b <= ust, isTrue, reason: '$a+$b, $s');
        final (c, d) = bulmacaSayilari('-', s, r);
        expect(c - d >= 1 && d >= 2 && c <= ust, isTrue, reason: '$c-$d, $s');
        if (s > 1) {
          final (e, f) = bulmacaSayilari('x', s, r);
          expect(e >= 2 && f >= 2 && e <= 9 && f <= 9, isTrue);
        }
      }
    }
    for (final b in planla(simdi: an(5), ayar: ayar(4), kaliplar: kaliplar, baglam: const Baglam(sinif: 3))) {
      if (b.hedef != Hedef.bulmaca) continue;
      expect(b.metin, allOf(contains('${b.a}'), contains('${b.b}')));
      expect(b.cevap, greaterThan(0));
      expect(PlanliBildirim.coz(b.yuk), b);
    }
  });

  test('sunucu metinleri: doğrulanır, aynı kod yerleşiğin yerini alır', () {
    Map<String, Object> m(String kod, String metin, [String dilim = 'herhangi', String baslik = 'Başlık']) => {'kod': kod, 'baslik': baslik, 'metin': metin, 'dilim': dilim};
    final l = Kalip.birlestir(kaliplar, [
      m('yeni_bir', 'Yeni metin'),
      m('bulmaca_balik', '{a} balık, {b} balık daha. Kaç eder?'),
      m('bulmaca_kemik', 'Sayısız metin'),
      m('baglanti', 'Bak: https://ornek.com'),
      m('BUYUK', 'x'),
      m('bos', '  '),
      m('uzun', 'x' * 181),
      m('dilimsiz', 'x', 'gece'),
      m('yabanci', 'Merhaba {ad}'),
      m('islemsiz', '{a} ve {b}'),
      m('yarim', 'Açık { ayraç'),
      'bozuk',
      null,
    ]);
    final k = {for (final x in l) x.kod: x};
    expect(l.length, kaliplar.length + 1);
    expect(k['yeni_bir']!.hedef, Hedef.harita);
    expect((k['bulmaca_balik']!.islem, k['bulmaca_balik']!.hedef), ('+', Hedef.bulmaca));
    expect(k['bulmaca_kemik']!.hedef, Hedef.harita, reason: 'sayısı olmayan metin bulmaca açmaz');
    expect(Kalip.birlestir(kaliplar, 'bozuk').length, kaliplar.length);
    final yalniz = Kalip.birlestir(kaliplar, [for (final x in kaliplar.take(40)) m(x.kod, x.metin)]);
    expect(yalniz.length, 40, reason: 'sunucunun listesi yeterliyse panelde kapatılan metin geri gelmez');
  });

  test('bozuk yük yok sayılır', () {
    for (final y in ['', '{}', 'x', '[]', '{"z":"2027-01-05T10:00:00Z","s":0,"k":"a","bs":"b","m":"c","h":"bulmaca","kr":"kedi"}']) {
      expect(PlanliBildirim.coz(y), isNull);
    }
  });
}
