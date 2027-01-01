import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/cekirdek/sorular.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:matematik/oyunlar/oyun_ekrani.dart';
import 'package:matematik/oyunlar/sahne_kur.dart';

import 'araclar/goruntu.dart';

const boyutlar = {'se': iphoneSe, 'telefon': telefon, 'tablet': tablet};

/// Oyunun tam çerçevesinde hep aynı soruyu soran üretici
class SabitUretici extends SoruUretici {
  SabitUretici(this.soru) : super(Random(1));
  final Soru soru;
  @override
  Soru uret(Ada ada, int seviye, {Set<String> oncekiler = const {}}) => soru;
}

Soru pizzaSoru(int a, int b, {bool topla = false, int cesit = 0, List<int>? sec}) => Soru(
      oyun: OyunTuru.pizza,
      konu: Konu.kesir,
      a: a,
      b: b,
      dizi: [cesit],
      cevap: a,
      topla: topla,
      yazi: topla ? 'Tabağa pizzanın $a/$b kadarını koy' : 'Pizzanın ne kadarı kaldı?',
      okunus: '',
      ipucu: topla ? 'Pizza $b eşit dilim. $a dilim taşı, sonra tabağa dokun.' : 'Alttaki sayı bütün dilimler: $b. Üste kalan dilimleri yaz.',
      secenekler: topla ? const [] : sec ?? [a == 1 ? 2 : a - 1, a, a + 1],
    );

Soru dukkanSoru(int fiyat, List<int> paralar, {int urun = 0}) => Soru(
      oyun: OyunTuru.dukkan,
      konu: Konu.para,
      a: fiyat,
      b: urun,
      cevap: fiyat,
      topla: true,
      yazi: 'Tam $fiyat lira öde',
      okunus: '',
      ipucu: 'Önce ${paralar.where((p) => p <= fiyat).last} lira koy, sonra kalanı tamamla.',
      secenekler: paralar,
    );

/// Gerçek oyun çerçevesinde kurar
Future<void> cerceve(WidgetTester t, Soru soru, {Size boyut = telefon, bool az = false}) async {
  final d = (await t.runAsync(testDurumu))!;
  final ada = adaBul(soru.oyun == OyunTuru.pizza ? '3-kesir' : '3-para');
  d.profilEkle('Ela', 3, KarakterTuru.kedi);
  await kur(t, OyunEkrani(ada: ada, uretici: SabitUretici(soru)), durum: d, boyut: boyut, hareketAz: az);
  await bekle(t, 1200);
}

/// Yalnızca sahneyi kurar, yanıtları [yanit] listesine yazar
Future<void> yalin(WidgetTester t, Soru soru, List<bool> yanit, {Size boyut = const Size(375, 440), bool az = false}) async {
  final d = (await t.runAsync(testDurumu))!;
  await kur(
    t,
    StatefulBuilder(
      builder: (_, yenile) => Scaffold(
        body: sahneKur(key: const ValueKey('s'), soru: soru, onYanit: (v) => yenile(() => yanit.add(v)), ipucu: yanit.contains(false), tur: KarakterTuru.kedi, kiyafet: Kiyafet.yok),
      ),
    ),
    durum: d,
    boyut: boyut,
    hareketAz: az,
  );
  await bekle(t, 1000);
}

Future<void> bekle(WidgetTester t, int ms) async {
  for (var i = 0; i < ms; i += 100) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Finder k(String s) => find.byKey(ValueKey(s));
Future<void> dokun(WidgetTester t, String s, [int ms = 100]) async {
  await t.tap(k(s));
  await bekle(t, ms);
}

void main() {
  group('pizza', () {
    for (final MapEntry(key: ad, value: boyut) in boyutlar.entries) {
      testWidgets('kalanı okuma $ad', (t) async {
        await cerceve(t, pizzaSoru(3, 4), boyut: boyut);
        await goruntuAl(t, 'pizza_oku_${ad}_1');
        await dokun(t, 'dilim_0', 200);
        await dokun(t, 'dilim_2', 200);
        final g = await t.startGesture(t.getCenter(k('dilim_1')));
        for (var i = 0; i < 6; i++) {
          await g.moveBy(const Offset(-14, 12));
          await t.pump(const Duration(milliseconds: 30));
        }
        await bekle(t, 100);
        await goruntuAl(t, 'pizza_oku_${ad}_2');
        await g.up();
        await dokun(t, 'secenek_0', 300);
        await goruntuAl(t, 'pizza_oku_${ad}_3');
        await bekle(t, 1400);
        await goruntuAl(t, 'pizza_oku_${ad}_4');
        await bekle(t, 2000);
        await goruntuAl(t, 'pizza_oku_${ad}_5');
        await dokun(t, 'secenek_1', 900);
        await goruntuAl(t, 'pizza_oku_${ad}_6');
        expect(t.takeException(), isNull);
        await kapat(t);
      });

      testWidgets('tabağa taşıma $ad', (t) async {
        await cerceve(t, pizzaSoru(5, 8, topla: true, cesit: 1), boyut: boyut);
        await goruntuAl(t, 'pizza_tasi_${ad}_1');
        await dokun(t, 'dilim_0', 700);
        await dokun(t, 'dilim_3', 200);
        final g = await t.startGesture(t.getCenter(k('dilim_6')));
        for (var i = 0; i < 6; i++) {
          await g.moveBy(Offset(-2, boyut.width * .022));
          await t.pump(const Duration(milliseconds: 30));
        }
        await bekle(t, 100);
        await goruntuAl(t, 'pizza_tasi_${ad}_2');
        await g.moveTo(t.getCenter(k('tabak')));
        await t.pump(const Duration(milliseconds: 60));
        await g.up();
        await bekle(t, 800);
        await dokun(t, 'tamam', 700);
        await goruntuAl(t, 'pizza_tasi_${ad}_3');
        await bekle(t, 3000);
        await goruntuAl(t, 'pizza_tasi_${ad}_4');
        await dokun(t, 'dilim_1', 300);
        await dokun(t, 'dilim_2', 900);
        await dokun(t, 'tamam', 900);
        await goruntuAl(t, 'pizza_tasi_${ad}_5');
        expect(t.takeException(), isNull);
        await kapat(t);
      });
    }

    for (final (a, b, c) in [(1, 2, 3), (2, 2, 2), (2, 3, 1), (4, 5, 2), (11, 12, 3)]) {
      testWidgets('uç değer $a/$b', (t) async {
        final y = <bool>[];
        await yalin(t, pizzaSoru(a, b, topla: true, cesit: c), y);
        for (var i = 0; i < a; i++) {
          await dokun(t, 'dilim_$i');
        }
        await bekle(t, 900);
        await goruntuAl(t, 'pizza_uc_${a}_$b');
        await dokun(t, 'tamam');
        expect(y, [true]);
        await dokun(t, 'tamam');
        expect(y, [true]);
        await bekle(t, 2000);
        await kapat(t);
        if (b > 2) {
          y.clear();
          await yalin(t, pizzaSoru(a, b, cesit: c, sec: [1, a, b]), y);
          await goruntuAl(t, 'pizza_uc_oku_${a}_$b');
          await dokun(t, 'secenek_0', 500);
          await dokun(t, 'secenek_1', 2000);
          await dokun(t, 'secenek_2');
          expect(y, [false, true]);
          await kapat(t);
        }
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('boş tabak deneme sayılmaz, dilim geri alınır, ipucunda tabak onaylar', (t) async {
      final y = <bool>[];
      await yalin(t, pizzaSoru(1, 4, topla: true), y);
      await dokun(t, 'tamam');
      expect(y, isEmpty);
      await dokun(t, 'dilim_0', 900);
      await dokun(t, 'dilim_1', 900);
      await dokun(t, 'tamam', 900);
      expect(y, [false]);
      await dokun(t, 'dilim_1', 1000);
      // Tabağın boş kenarı
      await t.tapAt(t.getCenter(k('tabak')) + Offset(-t.getSize(k('tabak')).width * .46, 0));
      await bekle(t, 200);
      expect(y, [false, true]);
      await bekle(t, 2000);
      expect(t.takeException(), isNull);
      await kapat(t);
    });

    testWidgets('ipucuna uyup dolu tabağa dokunmak yanıt sayılır', (t) async {
      final y = <bool>[];
      await yalin(t, pizzaSoru(2, 2, topla: true), y);
      await dokun(t, 'dilim_0', 900);
      await dokun(t, 'tamam', 900);
      await dokun(t, 'dilim_1', 900);
      // Bütün pizzada tabağın her yeri dilimdir
      await t.tapAt(t.getCenter(k('tabak')) + const Offset(20, 5));
      await bekle(t, 300);
      expect(y, [false, true]);
      await bekle(t, 2000);
      await kapat(t);
    });

    testWidgets('hareketi azalt: oynanır ve saat durur', (t) async {
      final y = <bool>[];
      await yalin(t, pizzaSoru(2, 3, topla: true), y, az: true);
      await bekle(t, 4000);
      expect(t.binding.hasScheduledFrame, isFalse);
      await dokun(t, 'dilim_0', 500);
      await dokun(t, 'tamam', 900);
      await goruntuAl(t, 'pizza_az');
      await dokun(t, 'dilim_2', 500);
      await dokun(t, 'tamam', 2000);
      expect(y, [false, true]);
      expect(t.takeException(), isNull);
      await kapat(t);
    });

    testWidgets('hızlı ve çok parmaklı dokunuş, yarıda çıkış', (t) async {
      final y = <bool>[];
      await yalin(t, pizzaSoru(7, 12, topla: true), y);
      final r = Random(3);
      final parmaklar = <TestGesture>[];
      for (var i = 0; i < 12; i++) {
        parmaklar.add(await t.startGesture(t.getCenter(k('dilim_$i')), pointer: 20 + i, kind: PointerDeviceKind.touch));
      }
      for (final p in parmaklar) {
        await p.moveBy(Offset(r.nextDouble() * 80 - 40, r.nextDouble() * 220));
      }
      await t.pump(const Duration(milliseconds: 50));
      for (final p in parmaklar) {
        r.nextInt(4) == 0 ? await p.cancel() : await p.up();
      }
      for (var i = 0; i < 60; i++) {
        await t.tapAt(Offset(r.nextDouble() * 375, r.nextDouble() * 440));
        await t.pump(Duration(milliseconds: r.nextInt(40)));
      }
      expect(t.takeException(), isNull);
      await kapat(t);
      expect(t.takeException(), isNull);
    });
  });

  group('dükkân', () {
    const hepsi = [1, 5, 10, 20, 50, 100];
    for (final MapEntry(key: ad, value: boyut) in boyutlar.entries) {
      for (final (a, paralar, urun) in [(7, [1, 5], 0), (187, hepsi, 2)]) {
        testWidgets('ödeme $a lira $ad', (t) async {
          final on = 'dukkan_${a}_$ad';
          await cerceve(t, dukkanSoru(a, paralar, urun: urun), boyut: boyut);
          await goruntuAl(t, '${on}_1');
          final tam = a == 7 ? [5, 1, 1] : [100, 50, 20, 10, 5, 1, 1];
          for (final p in tam.skip(1)) {
            await dokun(t, 'para_$p', 200);
          }
          // Birini sürükleyerek
          final g = await t.startGesture(t.getCenter(k('para_${tam.first}')));
          for (var i = 0; i < 5; i++) {
            await g.moveBy(const Offset(4, -18));
            await t.pump(const Duration(milliseconds: 30));
          }
          await t.tap(k('guvercin_0'));
          await t.tap(k('kedi'));
          await bekle(t, 300);
          await goruntuAl(t, '${on}_2');
          await g.cancel();
          await bekle(t, 900);
          await dokun(t, 'tamam', 300);
          await goruntuAl(t, '${on}_3');
          await bekle(t, 3100);
          await goruntuAl(t, '${on}_4');
          await t.drag(k('para_${tam.first}'), Offset(0, -boyut.height * .22));
          await bekle(t, 800);
          await dokun(t, 'tamam', 700);
          await goruntuAl(t, '${on}_5');
          await bekle(t, 900);
          await goruntuAl(t, '${on}_6');
          expect(t.takeException(), isNull);
          await kapat(t);
        });
      }
      testWidgets('yirmi para sığar, fazlası geri çevrilir $ad', (t) async {
        await cerceve(t, dukkanSoru(399, hepsi, urun: 4), boyut: boyut);
        for (var i = 0; i < 23; i++) {
          await dokun(t, 'para_${[100, 50, 20, 10, 5, 1][i % 6]}');
        }
        await bekle(t, 900);
        expect(k('konan_19'), findsOneWidget);
        expect(k('konan_20'), findsNothing);
        await goruntuAl(t, 'dukkan_dolu_$ad');
        expect(t.takeException(), isNull);
        await kapat(t);
      });
    }

    testWidgets('yanlış, geri alma, yeniden deneme, doğrudan sonra girdi yok', (t) async {
      final y = <bool>[];
      await yalin(t, dukkanSoru(6, [1, 5], urun: 1), y);
      await dokun(t, 'tamam');
      expect(y, isEmpty);
      await dokun(t, 'para_5', 800);
      await dokun(t, 'para_5', 800);
      await dokun(t, 'tamam', 500);
      expect(y, [false]);
      await dokun(t, 'konan_0', 900);
      expect(k('konan_1'), findsNothing);
      await dokun(t, 'para_1', 900);
      // Cüzdana sürükleyince geri döner
      await t.drag(k('konan_1'), t.getCenter(k('para_1')) - t.getCenter(k('konan_1')));
      await bekle(t, 900);
      expect(k('konan_1'), findsNothing);
      await dokun(t, 'para_1', 900);
      await dokun(t, 'tamam');
      await dokun(t, 'tamam');
      await dokun(t, 'para_1', 2000);
      expect(y, [false, true]);
      expect(t.takeException(), isNull);
      await kapat(t);
    });

    for (final (fiyat, paralar) in [(2, [1, 5]), (20, [1, 5, 10]), (99, [1, 5, 10, 20, 50]), (400, hepsi), (600, [...hepsi, 200])]) {
      testWidgets('fiyat $fiyat', (t) async {
        final y = <bool>[];
        await yalin(t, dukkanSoru(fiyat, paralar, urun: fiyat % 5 == 0 ? 3 : 4), y);
        var kalan = fiyat;
        for (final p in paralar.reversed) {
          for (; kalan >= p; kalan -= p) {
            await dokun(t, 'para_$p');
          }
        }
        await bekle(t, 900);
        await goruntuAl(t, 'dukkan_uc_$fiyat');
        await dokun(t, 'tamam', 1200);
        expect(y, [true]);
        await goruntuAl(t, 'dukkan_uc_${fiyat}_son');
        expect(t.takeException(), isNull);
        await kapat(t);
      });
    }

    testWidgets('hareketi azalt: oynanır ve saat durur', (t) async {
      final y = <bool>[];
      await yalin(t, dukkanSoru(11, [1, 5, 10]), y, az: true);
      await bekle(t, 2000);
      expect(t.binding.hasScheduledFrame, isFalse);
      await dokun(t, 'para_10', 400);
      await dokun(t, 'guvercin_0', 400);
      await dokun(t, 'tamam', 500);
      await goruntuAl(t, 'dukkan_az');
      await dokun(t, 'para_1', 400);
      await dokun(t, 'tamam', 2500);
      expect(y, [false, true]);
      expect(t.takeException(), isNull);
      await kapat(t);
    });

    testWidgets('hızlı ve çok parmaklı dokunuş, yarıda çıkış', (t) async {
      final y = <bool>[];
      await yalin(t, dukkanSoru(187, hepsi), y);
      final r = Random(5);
      for (var tur = 0; tur < 4; tur++) {
        final parmaklar = [for (final p in hepsi) await t.startGesture(t.getCenter(k('para_$p')), pointer: 50 + tur * 10 + hepsi.indexOf(p), kind: PointerDeviceKind.touch)];
        for (final p in parmaklar) {
          await p.moveBy(Offset(r.nextDouble() * 60 - 30, -r.nextDouble() * 220));
        }
        await t.pump(const Duration(milliseconds: 30));
        for (final p in parmaklar) {
          r.nextInt(4) == 0 ? await p.cancel() : await p.up();
        }
      }
      for (var i = 0; i < 80; i++) {
        await t.tapAt(Offset(r.nextDouble() * 375, r.nextDouble() * 440));
        await t.pump(Duration(milliseconds: r.nextInt(40)));
      }
      expect(t.takeException(), isNull);
      await kapat(t);
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('pizza: kart kesrin adını söyler, fazla dilimde geri al denir', (t) async {
    final y = <bool>[];
    for (final (a, b, ad) in [(3, 6, 'yarım'), (2, 8, 'çeyrek'), (6, 6, 'bütün'), (2, 6, '2 dilim')]) {
      await yalin(t, pizzaSoru(a == b ? a - 1 : a + 1, b, topla: true), y);
      for (var i = 0; i < a; i++) {
        await dokun(t, 'dilim_$i');
      }
      expect(find.text(ad), findsOneWidget, reason: '$a/$b');
      await kapat(t);
    }
    y.clear();
    await yalin(t, pizzaSoru(2, 6, topla: true), y);
    for (var i = 0; i < 4; i++) {
      await dokun(t, 'dilim_$i', 300);
    }
    await dokun(t, 'tamam', 900);
    expect(y, [false]);
    expect(find.bySemanticsLabel('Tabak, 4 dilim var. 2 dilimi geri al'), findsOneWidget);
    await goruntuAl(t, 'pizza_fazla');
    await dokun(t, 'dilim_0', 300);
    await dokun(t, 'dilim_1', 300);
    expect(find.bySemanticsLabel('Tabak, 2 dilim var'), findsOneWidget);
    await dokun(t, 'tamam', 2000);
    expect(y, [false, true]);
    await kapat(t);
  });
}
