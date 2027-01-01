import 'dart:math';
import 'dart:ui' show PictureRecorder;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:matematik/karakterler/karakter_cizim.dart';
import 'package:matematik/karakterler/karakter_kukla.dart';
import 'package:matematik/karakterler/karakter_poz.dart';

import 'araclar/goruntu.dart';

const _zemin = [Color(0xFF7FDCEB), Color(0xFFFF9C8B), Color(0xFFA99BF0), Color(0xFFFFE9A8)];

Widget _pafta(int sutun, List<Widget> h, {double en = 150, double boy = 190}) => Material(
      color: Colors.white,
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Wrap(children: [
          for (var i = 0; i < h.length; i++) Container(width: en, height: boy, color: _zemin[(i ~/ sutun) % 4], alignment: Alignment.bottomCenter, padding: const EdgeInsets.only(bottom: 12), child: h[i]),
        ]),
      ),
    );

void main() {
  // ---- görsel paftalar
  for (final r in Ruh.values) {
    testWidgets('pafta ruh ${r.name}', (t) async {
      final d = (await t.runAsync(testDurumu))!;
      await kur(t, _pafta(4, [for (final k in KarakterTuru.values) Karakter(tur: k, ruh: r, boyut: 190)], en: 230, boy: 280), durum: d, boyut: const Size(920, 280));
      for (var i = 0; i < 6; i++) {
        await t.pump(Duration(milliseconds: const [30, 130, 140, 190, 330, 900][i]));
        await goruntuAl(t, 'ruh_${r.name}_$i');
      }
      expect(t.takeException(), isNull);
      await kapat(t);
    });
  }
  for (final (ad, yer) in [('sev', const Offset(.5, .2)), ('kikir', const Offset(.5, .88)), ('hapsu', const Offset(.5, .59)), ('cak', const Offset(.2, 1)), ('kuyruk', const Offset(.9, .9))]) {
    testWidgets('pafta tepki $ad', (t) async {
      final d = (await t.runAsync(testDurumu))!;
      await kur(t, _pafta(4, [for (final k in KarakterTuru.values) Karakter(tur: k, boyut: 190)], en: 230, boy: 280), durum: d, boyut: const Size(920, 280));
      for (var i = 0; i < 4; i++) {
        final k = t.getRect(find.byType(Karakter).at(i));
        await t.tapAt(k.topLeft + Offset(k.width * yer.dx, k.width * yer.dy));
      }
      for (var i = 0; i < 5; i++) {
        await t.pump(Duration(milliseconds: const [120, 150, 280, 330, 300][i]));
        await goruntuAl(t, 'tepki_${ad}_$i');
      }
      expect(t.takeException(), isNull);
      await kapat(t);
    });
  }
  testWidgets('pafta takla', (t) async {
    final d = (await t.runAsync(testDurumu))!;
    await kur(t, _pafta(4, [for (final k in KarakterTuru.values) Karakter(tur: k, boyut: 190)], en: 230, boy: 280), durum: d, boyut: const Size(920, 280));
    for (var i = 0; i < 20; i++) {
      final k = t.getRect(find.byType(Karakter).at(i % 4));
      await t.tapAt(k.topLeft + Offset(k.width * .5, k.width * .88));
      await t.pump(const Duration(milliseconds: 20));
    }
    for (var i = 0; i < 5; i++) {
      await t.pump(Duration(milliseconds: const [200, 150, 200, 500, 500][i]));
      await goruntuAl(t, 'tepki_takla_$i');
    }
    expect(t.takeException(), isNull);
    await kapat(t);
  });
  testWidgets('pafta küçük boylar', (t) async {
    final d = (await t.runAsync(testDurumu))!;
    await kur(
        t,
        Material(
          color: const Color(0xFFFFE9A8),
          child: Wrap(spacing: 14, runSpacing: 14, children: [
            for (final b in [38.0, 48.0, 64.0, 84.0])
              for (final k in KarakterTuru.values)
                for (final (r, g) in [(Ruh.bosta, Kiyafet.yok), (Ruh.mutlu, Kiyafet.atki), (Ruh.uykulu, Kiyafet.kasif)]) Karakter(tur: k, boyut: b, ruh: r, kiyafet: g, dokunulur: false),
          ]),
        ),
        durum: d,
        boyut: const Size(640, 640));
    await t.pump(const Duration(milliseconds: 250));
    await goruntuAl(t, 'kucuk');
    await kapat(t);
  });
  testWidgets('pafta kıyafet', (t) async {
    final d = (await t.runAsync(testDurumu))!;
    await kur(t, _pafta(7, [for (final k in KarakterTuru.values) for (final g in Kiyafet.values) Karakter(tur: k, kiyafet: g, boyut: 130, ruh: g == Kiyafet.kral ? Ruh.mutlu : Ruh.bosta)]), durum: d, boyut: const Size(1050, 760));
    await t.pump(const Duration(milliseconds: 150));
    await goruntuAl(t, 'kiyafet_1');
    expect(t.takeException(), isNull);
    await kapat(t);
  });

  for (final n in Tepki.values.where((n) => n.kendiliginden)) {
    testWidgets('pafta numara ${n.name}', (t) async {
      final d = (await t.runAsync(testDurumu))!;
      final k = [for (final x in KarakterTuru.values) Kukla(x, Kiyafet.yok, Ruh.bosta)..tepkiVer(n)];
      await kur(t, _pafta(4, [for (final x in k) CustomPaint(size: const Size(190, 218), painter: KarakterCizer(x))], en: 230, boy: 280), durum: d, boyut: const Size(920, 280));
      for (var i = 0; i < 4; i++) {
        for (final x in k) {
          x.ilerle(.45);
        }
        await t.pump();
        await goruntuAl(t, 'numara_${n.name}_$i');
      }
      await kapat(t);
    });
  }

  testWidgets('gözler ekranın her yerindeki parmağı izler, bırakınca geri döner', (t) async {
    final d = (await t.runAsync(testDurumu))!;
    await kur(t, const Material(color: Color(0xFF7FDCEB), child: Center(child: Karakter(boyut: 320))), durum: d);
    for (final (ad, yer) in [('sol_ust', const Offset(20, 60)), ('sag_alt', const Offset(370, 800))]) {
      final p = await t.startGesture(yer);
      await t.pump(const Duration(milliseconds: 500));
      final k = _kukla(t);
      expect(k.p[K.bakX].sign, yer.dx < 195 ? -1 : 1);
      expect(k.p[K.bakY].sign, yer.dy < 400 ? -1 : 1);
      expect(k.p[K.donX].abs(), greaterThan(.3));
      await goruntuAl(t, 'bakis_$ad');
      await p.up();
    }
    await kapat(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('dokunulan bölgeye göre tepki verir, onDokun her dokunuşta çağrılır', (t) async {
    final d = (await t.runAsync(testDurumu))!;
    var n = 0;
    await kur(t, Material(child: Center(child: Karakter(boyut: 200, onDokun: () => n++))), durum: d);
    final sol = t.getTopLeft(find.byType(Karakter));
    for (final (yer, beklenen) in [
      (const Offset(100, 40), Tepki.sev),
      (const Offset(100, 176), Tepki.kikir),
      (const Offset(100, 118), Tepki.hapsu),
      (const Offset(76, 210), Tepki.cakSol),
      (const Offset(126, 210), Tepki.cakSag),
      (const Offset(184, 170), Tepki.kuyruk),
    ]) {
      await t.tapAt(sol + yer);
      await t.pump(const Duration(milliseconds: 60));
      expect(_kukla(t).tepki, beklenen);
      await t.pump(const Duration(seconds: 1));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 380)));
    }
    expect(n, 6);
    await t.pump(const Duration(seconds: 1));
    await kapat(t);
  });

  testWidgets('art arda hızlı dokunuş takla attırır ve bölünmez', (t) async {
    final d = (await t.runAsync(testDurumu))!;
    var n = 0;
    await kur(t, Material(child: Center(child: Karakter(boyut: 200, onDokun: () => n++))), durum: d);
    for (var i = 0; i < 12; i++) {
      await t.tap(find.byType(Karakter));
      await t.pump(const Duration(milliseconds: 30));
    }
    expect(n, 12);
    expect(_kukla(t).tepki, Tepki.taklaAt);
    await t.pump(const Duration(milliseconds: 1100));
    await t.pump(const Duration(milliseconds: 1100));
    await t.pump(const Duration(milliseconds: 1100));
    expect(_kukla(t).tepki, isNot(Tepki.taklaAt));
    expect(t.takeException(), isNull);
    await kapat(t);
  });

  testWidgets('basılı tutunca sevilmeye devam eder, bırakınca biter', (t) async {
    final d = (await t.runAsync(testDurumu))!;
    await kur(t, const Material(child: Center(child: Karakter(tur: KarakterTuru.kopek, boyut: 200))), durum: d);
    final p = await t.startGesture(t.getCenter(find.byType(Karakter)));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 600));
    }
    expect(_kukla(t).tepki, Tepki.sev);
    expect(_kukla(t).p[K.kisik], greaterThan(.8));
    await p.up();
    await t.pump(const Duration(milliseconds: 700));
    expect(_kukla(t).tepki, isNull);
    await kapat(t);
  });

  testWidgets('ruh hâli değişirken duruş sıçramaz', (t) async {
    final k = Kukla(KarakterTuru.kedi, Kiyafet.yok, Ruh.bosta);
    final r = Random(4);
    for (var i = 0; i < 2400; i++) {
      if (i % 40 == 0) k.ruh = Ruh.values[r.nextInt(6)];
      final once = Poz.fromList(k.p);
      k.ilerle(1 / 60);
      for (final c in [K.elLx, K.elLy, K.elRx, K.elRy, K.x, K.y]) {
        expect((k.p[c] - once[c]).abs(), lessThan(14), reason: 'kanal $c kare $i');
      }
      expect((k.p[K.basAci] - once[K.basAci]).abs(), lessThan(.12));
      expect(k.p.every((v) => v.isFinite), isTrue);
    }
    k.dispose();
  });

  testWidgets('hareket az: boşta hareket yok, dokunma ve ruh değişimi kısa geçişle sürer', (t) async {
    final d = (await t.runAsync(testDurumu))!;
    var n = 0;
    Future<void> ciz(Ruh r) => kur(t, Material(child: _pafta(4, [for (final k in KarakterTuru.values) Karakter(tur: k, ruh: r, boyut: 190, onDokun: () => n++)], en: 230, boy: 280)), durum: d, boyut: const Size(920, 280), hareketAz: true);
    for (final r in Ruh.values) {
      await ciz(r);
      await goruntuAl(t, 'duragan_${r.name}');
      expect(t.binding.transientCallbackCount, 0, reason: '$r durağan olmalı');
    }
    await ciz(Ruh.bosta);
    for (var i = 0; i < 4; i++) {
      await t.tapAt(t.getTopLeft(find.byType(Karakter).at(i)) + Offset(95, const [30.0, 168.0, 112.0, 30.0][i]));
    }
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(n, 4);
    await goruntuAl(t, 'duragan_dokunus');
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    expect(_kukla(t).tepki, isNull);
    expect(t.binding.transientCallbackCount, 0);
    await kapat(t);
  });

  testWidgets('dokunulmaz karakter düğme değildir, dokunuşu altındakine bırakır', (t) async {
    final d = (await t.runAsync(testDurumu))!;
    final h = t.ensureSemantics();
    var n = 0;
    await kur(
        t,
        Material(
          child: Column(children: [
            GestureDetector(onTap: () => n++, behavior: HitTestBehavior.opaque, child: const Karakter(boyut: 100, dokunulur: false)),
            const Karakter(tur: KarakterTuru.tavsan, boyut: 100),
          ]),
        ),
        durum: d);
    await t.tap(find.byType(Karakter).first);
    expect(n, 1);
    expect(find.bySemanticsLabel(RegExp('Mırnav')), findsNothing);
    expect(t.getSemantics(find.bySemanticsLabel(RegExp('Pamuk'))), matchesSemantics(isButton: true, hasTapAction: true, label: 'Pamuk, sevmek için dokun'));
    h.dispose();
    await kapat(t);
  });

  testWidgets('boyut sözleşmesi, tür ve kıyafet değişimi, dokunuşta ekrandan çıkma', (t) async {
    final d = (await t.runAsync(testDurumu))!;
    final v = ValueNotifier(0);
    await kur(
        t,
        Material(
          child: Center(
            child: ValueListenableBuilder(
              valueListenable: v,
              builder: (_, i, _) => i > 20 ? const SizedBox() : Karakter(tur: KarakterTuru.values[i % 4], ruh: Ruh.values[i % 6], kiyafet: Kiyafet.values[i % 7], boyut: 38 + i * 12, onDokun: () => v.value++),
            ),
          ),
        ),
        durum: d);
    for (var i = 0; i <= 20; i++) {
      expect(t.getSize(find.byType(Karakter)).width, closeTo(38 + i * 12, .01));
      expect(t.getSize(find.byType(Karakter)).height, closeTo((38 + i * 12) * 1.15, .01));
      await t.tap(find.byType(Karakter));
      await t.pump(const Duration(milliseconds: 90));
    }
    expect(find.byType(Karakter), findsNothing);
    await t.tapAt(const Offset(50, 50));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    await kapat(t);
  });

  for (final (ad, boyut) in [('se', iphoneSe), ('telefon', telefon), ('tablet', tablet)]) {
    testWidgets('kalabalık sahne $ad', (t) async {
      final d = (await t.runAsync(testDurumu))!;
      final b = boyut.width / 2.4;
      await kur(
          t,
          Material(
            color: const Color(0xFFFFE9A8),
            child: Center(
              child: Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 24, children: [
                for (var i = 0; i < 6; i++) Karakter(tur: KarakterTuru.values[i % 4], ruh: Ruh.values[i], kiyafet: Kiyafet.values[i + 1], boyut: b),
              ]),
            ),
          ),
          durum: d,
          boyut: boyut);
      await t.pump(const Duration(milliseconds: 380));
      await goruntuAl(t, 'sahne_$ad');
      expect(t.takeException(), isNull);
      await kapat(t);
    });
  }

  test('çizim ve canlandırma ucuz', () {
    final k = [for (var i = 0; i < 12; i++) Kukla(KarakterTuru.values[i % 4], Kiyafet.values[i % 7], Ruh.values[i % 6])];
    final s = Stopwatch()..start();
    for (var f = 0; f < 200; f++) {
      for (final x in k) {
        x.ilerle(1 / 60);
        final r = PictureRecorder();
        KarakterCizer(x).paint(Canvas(r), const Size(120, 138));
        r.endRecording().dispose();
      }
    }
    final kare = s.elapsedMicroseconds / 200 / 1000;
    // ignore: avoid_print
    print('12 karakter, kare başına ${kare.toStringAsFixed(2)} ms');
    expect(kare, lessThan(40));
  });
}

Kukla _kukla(WidgetTester t) => (t.widget<CustomPaint>(find.descendant(of: find.byType(Karakter).first, matching: find.byType(CustomPaint))).painter! as KarakterCizer).k;
