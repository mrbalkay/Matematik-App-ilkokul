// Mağaza görselleri: uygulamanın gerçek ekranlarını oynatıp çizer, renkli zemine Türkçe başlıkla yerleştirir.
// Sahne, soru ve kayıtlar uygulamanın kendisinindir; yalnızca herkese açık (kilitsiz) adalar gösterilir.
//
//   flutter test test/araclar/magaza_goruntu.dart && python3 arac/magaza_png.py
//
// Çıktı önce build/magaza/ altına yazılır; magaza_png.py saydamlığı kaldırıp app/magaza/ altına koyar.

import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matematik/cekirdek/durum.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/cekirdek/sorular.dart';
import 'package:matematik/cekirdek/tema.dart';
import 'package:matematik/ekranlar/dolap.dart';
import 'package:matematik/ekranlar/ebeveyn.dart';
import 'package:matematik/ekranlar/ebeveyn_kapi.dart';
import 'package:matematik/ekranlar/harita.dart';
import 'package:matematik/ekranlar/sure_doldu.dart';
import 'package:matematik/karakterler/cikartma_cizim.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:matematik/oyunlar/oyun_ekrani.dart';
import 'package:matematik/uygulama.dart';
import 'package:provider/provider.dart';

import 'goruntu.dart';

/// [klasor] app/magaza/ altındaki yer; [boyut] dosyanın piksel boyu; [mantik] uygulamanın gördüğü ekran genişliği
class Hedef {
  const Hedef(this.klasor, this.boyut, this.mantik, {this.baslikli = true});
  final String klasor;
  final Size boyut;
  final double mantik;

  /// Google tablet görsellerinde uygulama dışı yazı istemiyor
  final bool baslikli;

  /// Başlık şeridi ve kart aralığı
  double get ust => baslikli ? boyut.height * .158 : 0;
  double get alt => baslikli ? boyut.height * .018 : 0;
  double get kartBoy => boyut.height - ust - alt;
  double get kartEn => baslikli ? min(boyut.width * .86, kartBoy * boyut.width / boyut.height) : boyut.width;
  double get oran => kartEn / mantik;
  Size get ekran => Size(mantik, kartBoy / oran);
}

const hedefler = [
  Hedef('ekran/APP_IPHONE_67', Size(1320, 2868), 440),
  Hedef('ekran/APP_IPAD_PRO_3GEN_129', Size(2064, 2752), 1032),
  Hedef('play/telefon', Size(1080, 1920), 430),
  Hedef('play/tablet', Size(1440, 2560), 800, baslikli: false),
];

class Kare {
  const Kare(this.ad, this.baslik, this.zemin, this.tur, this.kiyafet, this.hazirla, {this.koyuYazi = false, this.tabletBaslik});
  final String ad, baslik;

  /// Tablette başka ekran gösteriliyorsa onun başlığı
  final String? tabletBaslik;
  final Color zemin;

  /// Açık zeminde koyu yazı
  final bool koyuYazi;

  /// Kartın üstünde duran karakter
  final KarakterTuru tur;
  final Kiyafet kiyafet;
  final Future<void> Function(WidgetTester, Hedef) hazirla;
}

final _ekran = GlobalKey(), _tuval = GlobalKey();

Finder k(String s) => find.byKey(ValueKey(s));

Future<void> akit(WidgetTester t, int ms) async {
  for (var i = 0; i < ms; i += 40) {
    await t.pump(const Duration(milliseconds: 40));
  }
}

Future<Durum> _durum(WidgetTester t, int sinif, {int yildiz = 45, KarakterTuru tur = KarakterTuru.kedi}) async {
  final d = (await t.runAsync(testDurumu))!;
  d.profilEkle('Ela', sinif, tur)!.yildiz = yildiz;
  return d;
}

Future<void> _ac(WidgetTester t, Hedef h, Durum d, Widget ekran) async {
  t.view
    ..physicalSize = h.ekran * 2
    ..devicePixelRatio = 2
    // Durum çubuğu boşluğu: kartın yuvarlak köşesi düğmelere değmesin
    ..padding = FakeViewPadding(top: (h.baslikli ? 10 : 24) * 2, bottom: 8 * 2);
  await t.pumpWidget(RepaintBoundary(key: _ekran, child: ChangeNotifierProvider.value(value: d, child: Uygulama(ilkEkran: ekran))));
  await akit(t, 1400);
}

Future<void> _oyun(WidgetTester t, Hedef h, String ada, int tohum, {KarakterTuru tur = KarakterTuru.kedi}) async {
  final a = adaBul(ada), d = await _durum(t, a.sinif, tur: tur);
  expect(d.acikMi(a), isTrue, reason: 'mağazada yalnızca açık adalar gösterilir');
  await _ac(t, h, d, OyunEkrani(ada: a, uretici: SoruUretici(Random(tohum))));
}

final kareler = [
  Kare('1-harita', 'Her sınıfa\nayrı bir dünya', const Color(0xFF0E7F96), KarakterTuru.kopek, Kiyafet.kasif, (t, h) async {
    await _ac(t, h, await _durum(t, 1), const HaritaEkrani());
    await akit(t, 1200);
  }),
  Kare('2-carpma', 'Çarp, doldur,\nroketi uçur', Renk.gece, KarakterTuru.kedi, Kiyafet.astronot, (t, h) async {
    await _oyun(t, h, '3-carpma', 4);
    await akit(t, 800);
  }),
  Kare('3-tren', 'Sayı trenini\ntamamla', const Color(0xFFC93A27), KarakterTuru.tavsan, Kiyafet.konduktor, (t, h) async {
    await _oyun(t, h, '2-oruntu', 3, tur: KarakterTuru.tavsan);
    await akit(t, 1600);
  }),
  Kare('4-balon', 'Topla ve doğru\nbalonu patlat', const Color(0xFF1B6FB5), KarakterTuru.penguen, Kiyafet.atki, (t, h) async {
    await _oyun(t, h, '4-toplama', 2, tur: KarakterTuru.penguen);
    await akit(t, 1600);
  }),
  Kare('5-dolap', 'Yıldızlarla\nonları giydir', Renk.gunes, KarakterTuru.kopek, Kiyafet.asci, (t, h) async {
    await _ac(t, h, await _durum(t, 1, yildiz: 65), const DolapEkrani());
    await t.tap(k('aski_kasif'));
    await akit(t, 640);
  }, koyuYazi: true),
  Kare('6-ebeveyn', 'Gelişimi görün,\nsüreyi ayarlayın', Renk.yaprakKoyu, KarakterTuru.kedi, Kiyafet.yok, (t, h) async {
    final d = await _durum(t, 1), p = d.profil!;
    // Tablette panel bir bakışta sığar ve satışa çıkmamış bölümleri de gösterir: orada süre sınırının sonucu var
    if (h.mantik >= 600) {
      d
        ..sureSiniriAyarla(20)
        ..sureEkle(20 * 60);
      await _ac(t, h, d, const SureDolduEkrani());
      return akit(t, 1200);
    }
    const gun = [12, 18, 10, 20, 0, 16, 15];
    for (var i = 0; i < 7; i++) {
      if (gun[i] > 0) p.saniyeler[d.gunAnahtari(DateTime(2027, 1, 5 - 6 + i))] = gun[i] * 60;
    }
    p.konular.addAll({
      '1-sayma': KonuIstatistik(dogru: 19, toplam: 20),
      '2-oruntu': KonuIstatistik(dogru: 15, toplam: 20),
      '3-carpma': KonuIstatistik(dogru: 5, toplam: 12),
    });
    d.sureSiniriAyarla(20);
    await _ac(t, h, d, const EbeveynEkrani());
    t.widget<EbeveynKapisi>(find.byType(EbeveynKapisi)).onGecti();
    await akit(t, 2600);
  }, tabletBaslik: 'Süre dolunca\nuyku vakti'),
];

Future<ui.Image> _cek(WidgetTester t, GlobalKey anahtar, double oran) async =>
    (await t.runAsync(() => (anahtar.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: oran)))!;

Future<void> _yaz(WidgetTester t, ui.Image g, String ad) => t.runAsync(() async {
      final b = await g.toByteData(format: ui.ImageByteFormat.png);
      File('build/magaza/$ad.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(b!.buffer.asUint8List());
    });

/// Son resmin tuvali: [boyut] piksel, ölçek 1
Future<void> _ciz(WidgetTester t, Size boyut, Widget icerik) async {
  t.view
    ..physicalSize = boyut
    ..devicePixelRatio = 1
    ..padding = FakeViewPadding.zero;
  await t.pumpWidget(RepaintBoundary(
    key: _tuval,
    child: MaterialApp(debugShowCheckedModeBanner: false, theme: uygulamaTemasi(), home: Material(child: icerik)),
  ));
  await akit(t, 900);
}

class _Afis extends StatelessWidget {
  const _Afis(this.h, this.kare, this.resim);
  final Hedef h;
  final Kare kare;
  final ui.Image resim;

  @override
  Widget build(BuildContext context) {
    final w = h.boyut.width, kenar = (w - h.kartEn) / 2, kose = w * .05, kb = h.ust * (w / h.boyut.height < .6 ? .78 : .86);
    return ColoredBox(
      color: kare.zemin,
      child: Stack(children: [
        Positioned.fill(child: CustomPaint(painter: _Isinlar(Offset(w - kenar - kb * .5, h.ust * .6)))),
        Positioned(
          left: kenar,
          top: h.ust * .1,
          width: h.kartEn - kb * 1.12,
          height: h.ust * .8,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(h.mantik >= 600 ? kare.tabletBaslik ?? kare.baslik : kare.baslik, style: yazi(h.ust * .3, renk: kare.koyuYazi ? Renk.murekkep : Colors.white, satir: 1.08)),
          ),
        ),
        // Ayakları kartın üst kenarına basar
        Positioned(right: kenar, top: h.ust - kb * 1.13, child: Karakter(tur: kare.tur, kiyafet: kare.kiyafet, ruh: Ruh.mutlu, boyut: kb)),
        Positioned(
          left: kenar,
          top: h.ust,
          width: h.kartEn,
          height: h.kartBoy,
          child: ClipRRect(borderRadius: BorderRadius.circular(kose), child: RawImage(image: resim, fit: BoxFit.fill, filterQuality: FilterQuality.high)),
        ),
      ]),
    );
  }
}

/// Karakterin arkasından yayılan hafif ışınlar
class _Isinlar extends CustomPainter {
  const _Isinlar(this.orta);
  final Offset orta;

  @override
  void paint(Canvas c, Size b) {
    final p = Paint()..color = Colors.white.withValues(alpha: .09), r = b.longestSide * 1.5;
    for (var i = 0; i < 14; i++) {
      final a = i * pi / 7 + .1;
      c.drawPath(
          Path()
            ..moveTo(orta.dx, orta.dy)
            ..lineTo(orta.dx + cos(a) * r, orta.dy + sin(a) * r)
            ..lineTo(orta.dx + cos(a + pi / 14) * r, orta.dy + sin(a + pi / 14) * r)
            ..close(),
          p);
    }
  }

  @override
  bool shouldRepaint(_Isinlar o) => o.orta != orta;
}

class _Cikartma extends CustomPainter {
  const _Cikartma(this.id);
  final String id;

  @override
  void paint(Canvas c, Size b) => cikartmaCiz(c, b.shortestSide, id);

  @override
  bool shouldRepaint(_Cikartma o) => o.id != id;
}

/// Google Play öne çıkan görseli. Kenarlar bazı yerlerde kırpılır: yazı ve karakterler ortadadır.
class _OneCikan extends StatelessWidget {
  const _OneCikan();

  @override
  Widget build(BuildContext context) {
    Widget cik(String id, double x, double y, double boy, double egim) =>
        Positioned(left: x, top: y, width: boy, height: boy, child: Transform.rotate(angle: egim, child: CustomPaint(painter: _Cikartma(id))));
    Widget kar(KarakterTuru tur, Kiyafet kiyafet, double x, double boy, Ruh ruh) =>
        Positioned(left: x, bottom: 26, child: Karakter(tur: tur, kiyafet: kiyafet, ruh: ruh, boyut: boy));
    return ColoredBox(
      color: Renk.denizAcik,
      child: Stack(children: [
        const Positioned.fill(child: CustomPaint(painter: _Isinlar(Offset(512, 330)))),
        Positioned(left: -120, right: -120, bottom: -260, height: 400, child: const DecoratedBox(decoration: ShapeDecoration(color: Renk.yaprak, shape: OvalBorder()))),
        cik('balon', 62, 60, 120, -.16),
        cik('elma', 92, 226, 92, .12),
        cik('roket', 842, 58, 124, .16),
        cik('lokomotif', 838, 224, 104, -.08),
        kar(KarakterTuru.tavsan, Kiyafet.konduktor, 196, 148, Ruh.mutlu),
        kar(KarakterTuru.penguen, Kiyafet.atki, 678, 148, Ruh.mutlu),
        kar(KarakterTuru.kopek, Kiyafet.kasif, 532, 178, Ruh.mutlu),
        kar(KarakterTuru.kedi, Kiyafet.astronot, 334, 206, Ruh.mutlu),
        Positioned(
          left: 190,
          right: 190,
          top: 44,
          child: Column(children: [
            FittedBox(child: Text('Matematik Macerası', style: yazi(76, satir: 1))),
            const SizedBox(height: 8),
            Text('Say, topla, çarp, keşfet', style: yazi(34, kalinlik: FontWeight.w700, satir: 1)),
          ]),
        ),
      ]),
    );
  }
}

void main() {
  for (final h in hedefler) {
    for (final kare in kareler) {
      testWidgets('${h.klasor} ${kare.ad}', (t) async {
        addTearDown(t.view.reset);
        await t.runAsync(yaziYukle);
        await kare.hazirla(t, h);
        expect(t.takeException(), isNull);
        final g = await _cek(t, _ekran, h.oran);
        if (h.baslikli) {
          await kapat(t);
          await _ciz(t, h.boyut, _Afis(h, kare, g));
          await _yaz(t, await _cek(t, _tuval, 1), '${h.klasor}/${kare.ad}');
        } else {
          await _yaz(t, g, '${h.klasor}/${kare.ad}');
        }
        expect(t.takeException(), isNull);
        await kapat(t);
      });
    }
  }

  testWidgets('play öne çıkan görsel', (t) async {
    addTearDown(t.view.reset);
    await t.runAsync(yaziYukle);
    await _ciz(t, const Size(1024, 500), const _OneCikan());
    await _yaz(t, await _cek(t, _tuval, 1), 'play/one-cikan');
    await kapat(t);
  });
}
