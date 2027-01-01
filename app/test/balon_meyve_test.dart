import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/cekirdek/sorular.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:matematik/oyunlar/sahne.dart';
import 'package:matematik/oyunlar/sahne_kur.dart';
import 'package:material_ui/material_ui.dart';

import 'araclar/goruntu.dart';

/// Sahneyi oyun çatısındaki ölçülerle, çatısız kurar; ipucunu çatı gibi ilk yanlıştan sonra açar
class _Cati extends StatefulWidget {
  const _Cati(this.soru, this.yanitlar);
  final Soru soru;
  final List<bool> yanitlar;

  @override
  State<_Cati> createState() => _CatiState();
}

class _CatiState extends State<_Cati> {
  bool ipucu = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
        final kisa = k.maxHeight < 700, balon = widget.soru.oyun == OyunTuru.balon;
        return Material(
          color: zemin(widget.soru.oyun),
          child: Column(children: [
            SizedBox(height: kisa ? (balon ? 116 : 95) : (balon ? 142 : 104), child: Center(child: Text(widget.soru.yazi, style: const TextStyle(fontFamily: 'Baloo2', fontSize: 30, fontWeight: FontWeight.w800)))),
            Expanded(
              child: ClipRect(
                child: sahneKur(
                  key: const ValueKey('s'),
                  soru: widget.soru,
                  ipucu: ipucu,
                  tur: KarakterTuru.kedi,
                  kiyafet: Kiyafet.yok,
                  onYanit: (d) {
                    widget.yanitlar.add(d);
                    if (!d) setState(() => ipucu = true);
                  },
                ),
              ),
            ),
            Container(height: kisa ? 84 : 104, color: Colors.white),
          ]),
        );
      });
}

const boyutlar = [('se', iphoneSe), ('telefon', telefon), ('tablet', tablet)];

Soru islem(int a, int b, List<int> s, {bool eksi = false}) =>
    Soru(oyun: OyunTuru.balon, konu: eksi ? Konu.cikarma : Konu.toplama, a: a, b: b, cevap: eksi ? a - b : a + b, secenekler: s, yazi: '$a ${eksi ? '−' : '+'} $b', okunus: '', ipucu: '');

Future<void> akis(WidgetTester t, int ms) async {
  for (var i = 0; i < ms; i += 50) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Finder secenek(int i) => find.byKey(ValueKey('secenek_$i'));

void main() {
  Future<List<bool>> baslat(WidgetTester t, Soru q, Size b, {bool az = false}) async {
    final d = (await t.runAsync(testDurumu))!, y = <bool>[];
    await kur(t, _Cati(q, y), durum: d, boyut: b, hareketAz: az);
    return y;
  }

  group('balon', () {
    for (final (ad, b) in boyutlar) {
      testWidgets('yanlış, ipucu, doğru: $ad', (t) async {
        final y = await baslat(t, islem(5, 3, [7, 8, 6, 9]), b);
        await akis(t, 2400);
        await goruntuAl(t, 'balon_1_$ad');
        await t.tap(secenek(0));
        await akis(t, 700);
        await goruntuAl(t, 'balon_2_sonme_$ad');
        expect(y, [false]);
        await akis(t, 3000);
        await goruntuAl(t, 'balon_3_ipucu_$ad');
        await t.tap(secenek(0));
        await t.pump();
        expect(y, [false], reason: 'denenen balon yeniden seçilemez');
        await t.tap(secenek(1));
        expect(y, [false, true]);
        await akis(t, 450);
        await goruntuAl(t, 'balon_4_patlama_$ad');
        await t.tap(secenek(2), warnIfMissed: false);
        await akis(t, 650);
        await goruntuAl(t, 'balon_5_kutlama_$ad');
        expect(y, [false, true]);
        expect(t.takeException(), isNull);
        await kapat(t);
      });

      for (final (kod, q) in [
        ('buyuk', islem(6480, 3520, [9990, 10000, 9980, 10010])),
        ('yuz', islem(647, 205, [442, 452, 432, 462], eksi: true)),
        ('onluk', islem(19, 14, [5, 4, 6, 3], eksi: true)),
        ('dogru10', islem(20, 10, [10, 9, 11, 12], eksi: true)),
        ('iki', islem(34, 25, [59, 69, 49, 58])),
        ('bozma', islem(93, 29, [64, 74, 54, 76], eksi: true)),
        ('kucuk', islem(27, 8, [35, 45, 34, 36])),
      ]) {
        testWidgets('ipucu $kod $ad', (t) async {
          final y = await baslat(t, q, b);
          final yanlis = q.secenekler.indexWhere((x) => x != q.cevap), dogru = q.secenekler.indexOf(q.cevap);
          await akis(t, 1200);
          await t.tap(secenek(yanlis));
          await akis(t, 4300);
          await goruntuAl(t, 'balon_ipucu_${kod}_$ad');
          await t.tap(secenek(dogru));
          await akis(t, 1500);
          expect(y, [false, true]);
          expect(t.takeException(), isNull);
          await kapat(t);
        });
      }
    }

    testWidgets('hızlı dokunuş, rüzgâr ve arka plan', (t) async {
      final y = await baslat(t, islem(5, 3, [7, 8, 6, 9]), telefon);
      await akis(t, 1000);
      final m = t.getRect(find.byKey(const ValueKey('s')));
      await t.dragFrom(m.topLeft + Offset(20, m.height * .3), Offset(m.width - 40, 60), touchSlopY: 0);
      await akis(t, 200);
      expect(y, isEmpty, reason: 'sürükleme seçim değildir');
      for (final o in [Offset(m.right - 38, m.top + 45), Offset(m.left + 20, m.top + 59), Offset(m.width * .09, m.bottom - 110), Offset(m.width / 2, m.bottom - 100), Offset(m.width * .5, m.top + m.height * .32)]) {
        await t.tapAt(o);
      }
      await akis(t, 1300);
      await goruntuAl(t, 'balon_6_arkaplan');
      final yerler = [for (var i = 0; i < 4; i++) t.getCenter(secenek(i))];
      for (final o in yerler) {
        await t.tapAt(o);
        await t.tapAt(o);
      }
      await akis(t, 100);
      final g = await t.startGesture(m.center);
      await akis(t, 400);
      await g.moveBy(const Offset(60, 20));
      await g.up();
      expect(y, [false, true]);
      await akis(t, 300);
      await kapat(t); // kutlamanın ortasında çıkış
      expect(t.takeException(), isNull);
    });

    testWidgets('hareketi azalt: durur ve oynanır', (t) async {
      final y = await baslat(t, islem(5, 3, [7, 8, 6, 9]), iphoneSe, az: true);
      await akis(t, 4000);
      expect(t.binding.hasScheduledFrame, isFalse, reason: 'boştayken kare istenmez');
      await t.tap(secenek(2));
      await akis(t, 1500);
      await goruntuAl(t, 'balon_7_az');
      await t.tap(secenek(1));
      await akis(t, 900);
      await goruntuAl(t, 'balon_8_az_kutlama');
      expect(y, [false, true]);
      expect(t.takeException(), isNull);
      await kapat(t);
    });
  });

  Soru meyve(int a, {int? b, List<int>? s}) => Soru(oyun: OyunTuru.meyve, konu: Konu.sayma, a: a, b: b ?? a, cevap: a, topla: b != null, secenekler: s ?? const [], yazi: b != null ? 'Sepete $a elma koy' : 'Ağaçta kaç elma var?', okunus: '', ipucu: '');
  Finder elma(int i) => find.byKey(ValueKey('elma_$i'));
  final sepet = find.byKey(const ValueKey('sepet')), tamam = find.byKey(const ValueKey('tamam'));

  group('meyve sayma', () {
    for (final (ad, b) in boyutlar) {
      for (final n in [1, 2, 7, 10, 13, 18]) {
        testWidgets('$n elma: $ad', (t) async {
          final y = await baslat(t, meyve(n, s: [n + 1, n, n + 2]), b);
          await akis(t, 1500);
          final yer = [for (var i = 0; i < n; i++) t.getCenter(elma(i))];
          for (var i = 0; i < n; i++) {
            for (var j = 0; j < i; j++) {
              expect((yer[i] - yer[j]).distance, greaterThanOrEqualTo(40), reason: 'elmalar üst üste: $i $j');
            }
          }
          await goruntuAl(t, 'meyve_1_${n}_$ad');
          for (var i = 0; i < min(n, 5); i++) {
            await t.tap(elma(i));
            await t.tap(elma(i));
          }
          await akis(t, 500);
          expect(find.bySemanticsLabel('Elma, ${min(n, 5)}. olarak sayıldı'), findsOneWidget, reason: 'iki dokunuş bir sayılır');
          await goruntuAl(t, 'meyve_2_${n}_$ad');
          await t.tap(secenek(0));
          await akis(t, 5200);
          await goruntuAl(t, 'meyve_3_ipucu_${n}_$ad');
          await t.tap(secenek(0));
          await t.pump();
          await t.tap(secenek(1));
          expect(y, [false, true]);
          await akis(t, 700);
          await goruntuAl(t, 'meyve_4_kutlama_${n}_$ad');
          await t.tap(secenek(2));
          await akis(t, 1000);
          expect(y, [false, true]);
          expect(t.takeException(), isNull);
          expect([for (var i = 0; i < n; i++) elma(i).evaluate().length], everyElement(1), reason: 'kutlamada ağaç yanıtla aynı kalır');
          await kapat(t);
        });
      }
    }
  });

  group('meyve toplama', () {
    for (final (ad, b) in boyutlar) {
      for (final (n, m) in [(2, 4), (6, 9), (18, 20)]) {
        testWidgets('sepete $n / $m: $ad', (t) async {
          final y = await baslat(t, meyve(n, b: m), b);
          await akis(t, 1500);
          await goruntuAl(t, 'sepet_1_${m}_$ad');
          await t.tap(tamam);
          await t.pump();
          expect(y, isEmpty, reason: 'boş sepet yanıt sayılmaz');
          await t.tap(elma(0));
          await akis(t, 300);
          await goruntuAl(t, 'sepet_2_dusus_${m}_$ad');
          await akis(t, 700);
          await t.tap(tamam);
          expect(y, [false]);
          await akis(t, 900);
          // Kalanlar hızla; biri sürüklenerek
          await t.dragFrom(t.getCenter(elma(1)), t.getCenter(sepet) - t.getCenter(elma(1)), touchSlopX: 0, touchSlopY: 0);
          for (var i = 2; i <= n; i++) {
            await t.tap(elma(i));
            await t.pump(const Duration(milliseconds: 40));
          }
          await akis(t, 1300);
          await goruntuAl(t, 'sepet_3_fazla_${m}_$ad');
          await t.tap(sepet);
          expect(y, [false, false], reason: 'bir fazla');
          await akis(t, 300);
          await t.tap(elma(n)); // en üstteki geri döner
          await akis(t, 900);
          expect(find.bySemanticsLabel('Sepet, içinde $n elma var. Bitirmek için dokun'), findsOneWidget);
          await t.tap(tamam);
          expect(y, [false, false, true]);
          await akis(t, 650);
          await goruntuAl(t, 'sepet_4_kutlama_${m}_$ad');
          await t.tap(tamam);
          await akis(t, 900);
          expect(y, [false, false, true]);
          expect(t.takeException(), isNull);
          await kapat(t);
        });
      }
    }

    testWidgets('sürükleyip dışarı bırakma, çok parmak ve kutlamada sürükleme', (t) async {
      final y = await baslat(t, meyve(2, b: 5), telefon);
      await akis(t, 1200);
      await t.dragFrom(t.getCenter(elma(0)), const Offset(0, 90), touchSlopX: 0, touchSlopY: 0);
      await akis(t, 700);
      expect(find.bySemanticsLabel('Sepet, içinde 0 elma var. Bitirmek için dokun'), findsOneWidget);
      final g1 = await t.startGesture(t.getCenter(elma(1))), g2 = await t.startGesture(t.getCenter(elma(2))), g3 = await t.startGesture(t.getCenter(elma(2)) + const Offset(3, 3));
      await g1.moveTo(t.getCenter(sepet));
      await g2.moveTo(const Offset(200, 420));
      await g3.up();
      await akis(t, 200);
      await g1.up();
      await t.tap(elma(3));
      await akis(t, 900);
      await t.tap(tamam); // g2 hâlâ elde
      expect(y, [true]);
      await g2.moveTo(const Offset(100, 300));
      await akis(t, 300);
      await g2.up();
      await akis(t, 200);
      await kapat(t);
      expect(t.takeException(), isNull);
    });

    testWidgets('canlılara dokunma ve ağaç sallama', (t) async {
      final y = await baslat(t, meyve(6, b: 9), telefon);
      await akis(t, 2500);
      for (final e in ['Yuvadaki kuş', 'Kirpi']) {
        await t.tap(find.bySemanticsLabel(e));
      }
      await t.tapAt(const Offset(40, 230));
      await akis(t, 450);
      await goruntuAl(t, 'sepet_5_canlilar');
      expect(y, isEmpty);
      await akis(t, 900);
      expect(t.takeException(), isNull);
      await kapat(t);
    });
  });

  testWidgets('meyve hareketi azalt: durur ve oynanır', (t) async {
    final y = await baslat(t, meyve(3, b: 6), iphoneSe, az: true);
    await akis(t, 5000);
    expect(t.binding.hasScheduledFrame, isFalse);
    for (var i = 0; i < 3; i++) {
      await t.tap(elma(i));
    }
    await akis(t, 2500);
    await goruntuAl(t, 'sepet_6_az');
    await t.tap(tamam);
    await akis(t, 1200);
    expect(y, [true]);
    await kapat(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('üretilen bütün basamaklar hatasız kurulur', (t) async {
    final u = SoruUretici(Random(4));
    for (final a in ['1-toplama', '1-sayma'].map(adaBul)) {
      for (var s = 0; s <= enYuksekSeviye; s++) {
        final q = u.uret(a, s), y = await baslat(t, q, iphoneSe);
        await akis(t, 600);
        if (!q.topla) {
          await t.tap(secenek(q.secenekler.indexWhere((x) => x != q.cevap)));
          await akis(t, 2500);
          await t.tap(secenek(q.secenekler.indexOf(q.cevap)));
          expect(y, [false, true]);
        }
        await akis(t, 600);
        expect(t.takeException(), isNull);
        await kapat(t);
      }
    }
  });
}
