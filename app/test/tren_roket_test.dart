// Tren ve roket sahneleri: doğru/yanlış yol, hızlı dokunuş, sürükleme, hareketi azalt, üç ekran boyu.

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/cekirdek/sorular.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:matematik/oyunlar/oyun_ekrani.dart';
import 'package:matematik/oyunlar/roket.dart';
import 'package:matematik/oyunlar/tren.dart';

import 'araclar/goruntu.dart';

class _Sabit extends SoruUretici {
  _Sabit(this.soru);
  final Soru soru;
  @override
  Soru uret(Ada ada, int seviye, {Set<String> oncekiler = const {}}) => soru;
}

Finder k(String s) => find.byKey(ValueKey(s));

Soru tren(List<int> dizi, int bos, List<int> sec) {
  final f = dizi[1] - dizi[0];
  return Soru(oyun: OyunTuru.tren, konu: Konu.oruntu, yazi: 'Boş vagona hangi sayı gelir?', okunus: '', ipucu: 'Sayılar her vagonda ${f.abs()} ${f < 0 ? 'azalıyor' : 'artıyor'}.', cevap: dizi[bos], a: bos, b: f, dizi: dizi, secenekler: sec);
}

Future<void> oyunKur(WidgetTester t, Soru s, {Size boyut = telefon, bool az = false}) async {
  final d = (await t.runAsync(testDurumu))!;
  d.profilEkle('Ela', 3, KarakterTuru.kedi);
  await kur(t, OyunEkrani(ada: adaBul(s.oyun == OyunTuru.tren ? '2-oruntu' : (s.bolme ? '3-bolme' : '3-carpma')), uretici: _Sabit(s)), durum: d, boyut: boyut, hareketAz: az);
}

Soru carp(int a, int b) => Soru(oyun: OyunTuru.roket, konu: Konu.carpma, yazi: '$a × $b', okunus: '', ipucu: '$a sıra var. $b’er $b’er say: $b, ${2 * b}, …', cevap: a * b, a: a, b: b, secenekler: [a * b - b, a * b, a * b + a]);
Soru bol(int x, int y) => Soru(oyun: OyunTuru.roket, konu: Konu.bolme, yazi: '${x * y} ÷ $x', okunus: '', ipucu: '$x ile hangi sayıyı çarparsan ${x * y} olur?', cevap: y, a: x * y, b: x, secenekler: [y + 1, y, y + 2]);

/// Kareleri gerçekçi aralıkla işletir
Future<void> gec(WidgetTester t, int ms) async {
  for (var i = 0; i < ms; i += 50) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Sahneyi çatı olmadan kurar; yanıtları [yanit] listesine yazar
Future<void> sahneYalin(WidgetTester t, Widget Function(ValueChanged<bool>, bool) yap, List<bool> yanit, {bool az = false, Size boyut = const Size(375, 440)}) async {
  final d = (await t.runAsync(testDurumu))!;
  var ipucu = false;
  await kur(t, StatefulBuilder(builder: (c, set) => yap((v) => set(() { yanit.add(v); if (!v) ipucu = true; }), ipucu)), durum: d, boyut: boyut, hareketAz: az);
}

const boylar = [('se', iphoneSe), ('tel', telefon), ('tab', tablet)];

void main() {
  final trenler = [
    ('kolay', tren([1, 2, 3, 4, 5], 4, [6, 5, 4])),
    ('geri', tren([700, 575, 450, 325, 200], 3, [325, 320, 326])),
    ('dortbasamak', tren([1000, 1125, 1250, 1375, 1500], 2, [1250, 1251, 1249])),
  ];
  for (final (ad, boyut) in boylar) {
    for (final (zor, s) in trenler) {
      testWidgets('tren görünüm $zor $ad', (t) async {
        final dogru = s.secenekler.indexOf(s.cevap), yanlis = (dogru + 1) % 3;
        await oyunKur(t, s, boyut: boyut);
        await goruntuAl(t, 'tren_${zor}_${ad}_1gelis');
        await gec(t, 2200);
        await goruntuAl(t, 'tren_${zor}_${ad}_2durgun');
        await t.tap(k('secenek_$yanlis'));
        await gec(t, 300);
        await goruntuAl(t, 'tren_${zor}_${ad}_3vinc');
        await gec(t, 600);
        await goruntuAl(t, 'tren_${zor}_${ad}_4yanlis');
        await gec(t, 2200);
        await goruntuAl(t, 'tren_${zor}_${ad}_5ipucu');
        await t.tap(k('secenek_$dogru'));
        await gec(t, 1500);
        await goruntuAl(t, 'tren_${zor}_${ad}_6kutlama');
        await gec(t, 800);
        await goruntuAl(t, 'tren_${zor}_${ad}_7kalkis');
        expect(t.takeException(), isNull);
        await gec(t, 1000);
        await kapat(t);
      });
    }
  }

  Widget trenSahnesi(Soru s, ValueChanged<bool> y, bool i) => TrenSahnesi(soru: s, onYanit: y, ipucu: i, tur: KarakterTuru.kopek, kiyafet: Kiyafet.yok);

  testWidgets('tren: sürükleyince takılır, yanlıştan sonra yeniden denenir', (t) async {
    final s = trenler[1].$2, yanit = <bool>[];
    await sahneYalin(t, (y, i) => trenSahnesi(s, y, i), yanit);
    await gec(t, 1500);
    final hedef = t.getCenter(k('vagon_2')) + const Offset(57, 0);
    Future<void> surukle(int i, Offset nereye) async {
      final g = await t.startGesture(t.getCenter(k('secenek_$i')));
      for (var j = 1; j <= 8; j++) {
        await g.moveTo(Offset.lerp(t.getCenter(k('secenek_$i')), nereye, j / 8)!);
        await t.pump(const Duration(milliseconds: 30));
      }
      await g.up();
      await gec(t, 1000);
    }

    // Boşluktan uzağa bırakmak yanıt sayılmaz
    await surukle(1, t.getCenter(k('secenek_1')) + const Offset(40, -50));
    expect(yanit, isEmpty);
    await surukle(1, hedef);
    expect(yanit, [false]);
    await surukle(0, hedef);
    expect(yanit, [false, true]);
    // Sonrası yok sayılır
    await t.tap(k('secenek_2'), warnIfMissed: false);
    await gec(t, 900);
    expect(yanit, [false, true]);
    expect(t.takeException(), isNull);
    await kapat(t);
  });

  testWidgets('tren: her yere hızlı dokunmak ve ortada çıkmak hata vermez', (t) async {
    final s = trenler[0].$2, yanit = <bool>[];
    await sahneYalin(t, (y, i) => trenSahnesi(s, y, i), yanit);
    final r = Random(2);
    for (var i = 0; i < 90; i++) {
      await t.tapAt(Offset(375 * r.nextDouble(), 440 * r.nextDouble()));
      await t.pump(Duration(milliseconds: r.nextInt(40)));
    }
    for (final a in ['lokomotif', 'kopek', 'koyun', 'inek', 'sinyal', 'degirmen', 'vagon_0', 'secenek_0', 'secenek_1', 'secenek_2']) {
      await t.tap(k(a), warnIfMissed: false);
    }
    await gec(t, 200);
    await kapat(t);
    expect(yanit.where((v) => v).length, lessThanOrEqualTo(1));
    expect(t.takeException(), isNull);
  });

  testWidgets('tren: hareket azaltılınca sahne durulur ve oynanır', (t) async {
    final s = trenler[0].$2, yanit = <bool>[];
    await sahneYalin(t, (y, i) => trenSahnesi(s, y, i), yanit, az: true);
    await gec(t, 1500);
    expect(t.binding.transientCallbackCount, 0, reason: 'sürekli hareket olmamalı');
    await goruntuAl(t, 'tren_az_1');
    await t.tap(k('secenek_0'));
    await gec(t, 2500);
    expect(yanit, [false]);
    await goruntuAl(t, 'tren_az_2');
    await t.tap(k('secenek_1'));
    await gec(t, 1500);
    expect(yanit, [false, true]);
    await goruntuAl(t, 'tren_az_3');
    await kapat(t);
  });

  testWidgets('tren: bütün basamaklar açılır', (t) async {
    final u = SoruUretici(Random(7)), yanit = <bool>[];
    for (final a in ['1-oruntu', '2-oruntu', '4-oruntu']) {
      for (var i = 0; i <= enYuksekSeviye; i++) {
        final s = u.uret(adaBul(a), i);
        yanit.clear();
        await sahneYalin(t, (y, ip) => KeyedSubtree(key: ValueKey('$a$i'), child: trenSahnesi(s, y, ip)), yanit);
        await gec(t, 300);
        // Tren daha gelirken bile yanıt verilebilir
        await t.tap(k('secenek_${s.secenekler.indexOf(s.cevap)}'));
        await gec(t, 900);
        expect(yanit, [true]);
        await kapat(t);
      }
    }
    expect(t.takeException(), isNull);
  });

  // ---- Roket ----

  final carpmalar = [('3x4', carp(3, 4)), ('10x10', carp(10, 10)), ('2x2', carp(2, 2)), ('9x49', carp(9, 49)), ('4x20', carp(4, 20))];
  final bolmeler = [('12b3', bol(3, 4)), ('40b10', bol(10, 4)), ('20b2', bol(2, 10)), ('180b9', bol(9, 20)), ('52b4', bol(4, 13))];
  for (final (ad, boyut) in boylar) {
    for (final (zor, s) in [...carpmalar, ...bolmeler]) {
      testWidgets('roket görünüm $zor $ad', (t) async {
        final on = 'roket_${zor}_$ad', yardimci = s.bolme ? 'yildiz_yigini' : 'sira_0';
        await oyunKur(t, s, boyut: boyut);
        await goruntuAl(t, '${on}_1durgun');
        await t.tap(k(yardimci));
        await gec(t, 400);
        await goruntuAl(t, '${on}_2ucus');
        await gec(t, 1500);
        await t.tap(k(s.bolme ? 'yildiz_yigini' : (s.b == 20 ? 'sira_0' : 'sira_1')), warnIfMissed: false);
        await gec(t, 1500);
        await t.tap(k('secenek_0'));
        await gec(t, 250);
        await goruntuAl(t, '${on}_3yanlis');
        await gec(t, 2300);
        await goruntuAl(t, '${on}_4ipucu');
        await t.tap(k('secenek_1'));
        await gec(t, 450);
        await goruntuAl(t, '${on}_5kutlama');
        await gec(t, 550);
        await goruntuAl(t, '${on}_6sayim');
        await gec(t, 1050);
        await goruntuAl(t, '${on}_7kalkis');
        expect(t.takeException(), isNull);
        await gec(t, 800);
        await kapat(t);
      });
    }
  }

  Widget roketSahnesi(Soru s, ValueChanged<bool> y, bool i) => RoketSahnesi(soru: s, onYanit: y, ipucu: i, tur: KarakterTuru.penguen, kiyafet: Kiyafet.yok);

  testWidgets('roket: yanlıştan sonra yeniden denenir, doğrudan sonra girdi yok', (t) async {
    for (final s in [carpmalar.first.$2, carpmalar[3].$2, bolmeler.first.$2, bolmeler[3].$2]) {
      final yanit = <bool>[];
      await sahneYalin(t, (y, i) => roketSahnesi(s, y, i), yanit);
      await t.tap(k('secenek_2'));
      await gec(t, 150);
      await t.tap(k('secenek_1'));
      await gec(t, 200);
      await t.tap(k('secenek_0'), warnIfMissed: false);
      await gec(t, 2600);
      expect(yanit, [false, true]);
      expect(t.takeException(), isNull);
      await kapat(t);
    }
  });

  testWidgets('roket: hızlı dokunma, sürükleme ve ortada çıkma hata vermez', (t) async {
    final r = Random(5);
    for (final s in [carpmalar[1].$2, carpmalar[3].$2, bolmeler[1].$2, bolmeler[4].$2]) {
      final yanit = <bool>[];
      await sahneYalin(t, (y, i) => roketSahnesi(s, y, i), yanit);
      for (var i = 0; i < 10; i++) {
        await t.tap(k(s.bolme ? 'yildiz_yigini' : 'sira_${i % (s.b > 10 ? 2 : s.a)}'), warnIfMissed: false);
        await t.pump(const Duration(milliseconds: 16));
      }
      await t.drag(k('gezegen'), const Offset(-60, 4));
      for (var i = 0; i < 60; i++) {
        await t.tapAt(Offset(375 * r.nextDouble(), 440 * r.nextDouble()));
        await t.pump(Duration(milliseconds: r.nextInt(40)));
      }
      await t.tap(k('secenek_1'), warnIfMissed: false);
      await gec(t, 1900);
      await kapat(t);
      expect(yanit.where((v) => v).length, 1);
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('roket: hareket azaltılınca sahne durulur ve oynanır', (t) async {
    for (final (ad, s) in [carpmalar.first, bolmeler.first]) {
      final yanit = <bool>[];
      await sahneYalin(t, (y, i) => roketSahnesi(s, y, i), yanit, az: true);
      await gec(t, 1500);
      expect(t.binding.transientCallbackCount, 0, reason: 'sürekli hareket olmamalı');
      await t.tap(k('secenek_0'));
      await gec(t, 3500);
      await goruntuAl(t, 'roket_az_${ad}_1');
      await t.tap(k('secenek_1'));
      await gec(t, 2400);
      await goruntuAl(t, 'roket_az_${ad}_2');
      expect(yanit, [false, true]);
      expect(t.takeException(), isNull);
      await kapat(t);
    }
  });

  testWidgets('roket: bütün basamaklar açılır', (t) async {
    final u = SoruUretici(Random(9)), yanit = <bool>[];
    for (final a in ['2-carpma', '3-carpma', '4-carpma', '3-bolme', '4-bolme']) {
      for (var i = 0; i <= enYuksekSeviye; i++) {
        final s = u.uret(adaBul(a), i);
        yanit.clear();
        await sahneYalin(t, (y, ip) => roketSahnesi(s, y, ip), yanit);
        await t.tap(k(s.bolme ? 'yildiz_yigini' : 'sira_0'));
        await gec(t, 300);
        await t.tap(k('secenek_${s.secenekler.indexOf(s.cevap)}'));
        await gec(t, 1900);
        expect(yanit, [true]);
        expect(t.takeException(), isNull);
        await kapat(t);
      }
    }
  });
}
