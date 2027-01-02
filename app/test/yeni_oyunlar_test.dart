// Tahterevalli, şekil bahçesi ve saat kulesi: her düzeyde yanlış ve doğru yol, üç ekran boyu, hareketi azalt.

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/cekirdek/sorular.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:matematik/oyunlar/oyun_ekrani.dart';
import 'package:matematik/oyunlar/sahne_kur.dart';

import 'araclar/goruntu.dart';

class _Sabit extends SoruUretici {
  _Sabit(this.soru);
  final Soru soru;
  @override
  Soru uret(Ada ada, int seviye, {Set<String> oncekiler = const {}}) => soru;
}

const _boylar = [('se', iphoneSe), ('tel', telefon), ('tab', tablet), ('yatay', Size(844, 390))];
const _yeni = [OyunTuru.tahterevalli, OyunTuru.sekil, OyunTuru.saat];

Finder _k(String s) => find.byKey(ValueKey(s));

Future<void> _gec(WidgetTester t, int ms) async {
  for (var i = 0; i < ms; i += 50) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _kol(WidgetTester t, double oran, double bas, double son) async {
  final k = t.getRect(_k('kadran')), r = k.width / 2.24;
  Offset uc(double a) => k.center + Offset(sin(a), -cos(a)) * r * oran;
  final g = await t.startGesture(uc(bas));
  for (var i = 1; i <= 8; i++) {
    await g.moveTo(uc(bas + (son - bas) * i / 8));
    await t.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await _gec(t, 500);
}

/// Önce bir yanlış, sonra doğru yanıt verir
Future<void> _oyna(WidgetTester t, Soru q, {bool yanlis = true}) async {
  Future<void> bas(String s, [int ms = 250]) async {
    await t.tap(_k(s));
    await _gec(t, ms);
  }

  if (q.oyun == OyunTuru.saat && q.topla) {
    if (yanlis) await bas('tamam');
    final h = q.cevap ~/ 60, m = q.cevap % 60, h0 = saatDuzelt(h * 60 + 60 * (3 + q.a % 5)) ~/ 60;
    // Kurulan saat başlangıçta tamdır
    if (m > 0) await _kol(t, .58, 0, m / 60 * 2 * pi);
    await _kol(t, .4, (h0 + m / 60) * pi / 6, (h + m / 60) * pi / 6);
    return bas('tamam');
  }
  if (!q.topla && q.oyun != OyunTuru.tahterevalli) {
    final d = q.secenekler.indexOf(q.cevap);
    if (yanlis) await bas('secenek_${(d + 1) % 3}');
    return bas('secenek_$d');
  }
  if (q.oyun == OyunTuru.sekil) {
    if (yanlis) await bas('sekil_${q.dizi.indexWhere((x) => x != q.a)}');
    for (final (i, x) in q.dizi.indexed) {
      if (x == q.a) await bas('sekil_$i');
    }
    return;
  }
  final artan = q.b == KiyasGorevi.artan.index || q.b == KiyasGorevi.kucuk.index;
  final sira = [for (var i = 0; i < q.dizi.length; i++) i]..sort((a, b) => (q.dizi[a] - q.dizi[b]) * (artan ? 1 : -1));
  if (yanlis) await bas('sayi_${sira.last}');
  for (final i in q.topla ? sira : [sira.first]) {
    await bas('sayi_$i', 700);
  }
}

Future<List<bool>> _sahne(WidgetTester t, Soru q, {bool az = false, Size boyut = const Size(375, 440)}) async {
  final d = (await t.runAsync(testDurumu))!, yanit = <bool>[];
  var ipucu = false;
  await kur(
    t,
    StatefulBuilder(
      key: UniqueKey(),
      builder: (_, set) => sahneKur(
        key: const ValueKey('sahne'),
        soru: q,
        ipucu: ipucu,
        tur: KarakterTuru.kopek,
        kiyafet: Kiyafet.yok,
        onYanit: (v) => set(() {
          yanit.add(v);
          if (!v) ipucu = true;
        }),
      ),
    ),
    durum: d,
    boyut: boyut,
    hareketAz: az,
  );
  return yanit;
}

void main() {
  final adalar = [for (final d in dunyalar) for (final a in d.adalar) if (_yeni.contains(a.oyun)) a];

  for (final a in adalar) {
    testWidgets('${a.id}: yanlıştan sonra doğru yapılır, bitince dokunuş sayılmaz', (t) async {
      for (var s = 0; s < 5; s++) {
        for (var tohum = 0; tohum < 4; tohum++) {
          final q = SoruUretici(Random(tohum * 7 + s)).uret(a, s);
          final yanit = await _sahne(t, q, az: tohum == 3);
          await _oyna(t, q);
          expect(yanit, [false, true], reason: '${q.yazi} ${q.dizi} a=${q.a} cevap=${q.cevap} s$s t$tohum');
          for (final x in ['secenek_0', 'sayi_0', 'sekil_0', 'tamam']) {
            if (_k(x).evaluate().isNotEmpty) await t.tap(_k(x), warnIfMissed: false);
          }
          await _gec(t, 200);
          expect(yanit.length, 2, reason: 'bittikten sonra yanıt verilmez');
          expect(t.takeException(), isNull);
        }
      }
      await kapat(t);
    });
  }

  testWidgets('kenarlar dokundukça sayılır; aynı kenar iki kez sayılmaz', (t) async {
    final q = Soru(oyun: OyunTuru.sekil, konu: Konu.sekil, yazi: 'Kaç kenarı var?', okunus: '', ipucu: '', a: Sekil.altigen.index, b: SekilGorevi.kenar.index, cevap: 6, secenekler: const [5, 6, 7]);
    await _sahne(t, q);
    for (final i in [3, 0, 3]) {
      await t.tap(_k('say_$i'));
      await _gec(t, 200);
    }
    expect(find.descendant(of: _k('say_3'), matching: find.text('1')), findsOneWidget);
    expect(find.descendant(of: _k('say_0'), matching: find.text('2')), findsOneWidget);
    await kapat(t);
  });

  // Görünümler: düzen taşmaz, build/goruntu altında gözle denetlenir
  for (final (ad, boyut) in _boylar) {
    for (final a in adalar) {
      testWidgets('görünüm ${a.id} $ad', (t) async {
        for (final s in const [1, 4]) {
          final gorulen = <String>{};
          for (var tohum = 0; tohum < 30; tohum++) {
            final q = SoruUretici(Random(tohum)).uret(a, s);
            // Her görev türünden bir örnek
            if (!gorulen.add('${q.topla} ${a.oyun == OyunTuru.saat ? q.dizi.isEmpty : q.b}')) continue;
            final d = (await t.runAsync(testDurumu))!..profilEkle('Ela', a.sinif, KarakterTuru.kedi);
            await kur(t, OyunEkrani(key: UniqueKey(), ada: a, uretici: _Sabit(q)), durum: d, boyut: boyut);
            await _gec(t, 1200);
            final y = 'yeni_${a.id}_s${s}_${ad}_${gorulen.length}';
            await goruntuAl(t, '${y}a');
            await _oyna(t, q);
            await goruntuAl(t, '${y}b');
            expect(t.takeException(), isNull, reason: y);
            await kapat(t);
          }
        }
      });
    }
  }
}
