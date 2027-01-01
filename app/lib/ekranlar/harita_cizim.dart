// Harita ve profil ekranlarının çizim takımı: SVG yolu okuyucu, kısa çizim yardımcıları, ortak küçük parçalar.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/tema.dart';
import '../karakterler/kopek_renk.dart';

final _yollar = <String, Path>{};

/// SVG yol verisini (onaylı tasarımdaki `d="..."`) bir kez çözer, sonra bellekten verir
Path yol(String d) => _yollar[d] ??= _coz(d);

final _parca = RegExp(r'[a-zA-Z]|-?(?:\d+\.?\d*|\.\d+)');

Path _coz(String d) {
  final p = Path(), s = _parca.allMatches(d).map((m) => m[0]!).toList();
  var i = 0, k = '';
  double x = 0, y = 0, bx = 0, by = 0, kx = 0, ky = 0;
  double n() => double.parse(s[i++]);
  while (i < s.length) {
    if (RegExp('[a-zA-Z]').hasMatch(s[i])) k = s[i++];
    final g = k == k.toLowerCase(), ox = g ? x : 0.0, oy = g ? y : 0.0;
    switch (k.toUpperCase()) {
      case 'M':
        x = bx = ox + n();
        y = by = oy + n();
        p.moveTo(x, y);
        k = g ? 'l' : 'L';
      case 'L':
        x = ox + n();
        y = oy + n();
        p.lineTo(x, y);
      case 'H':
        p.lineTo(x = ox + n(), y);
      case 'V':
        p.lineTo(x, y = oy + n());
      case 'C' || 'S':
        final double ax, ay;
        if (k.toUpperCase() == 'C') {
          ax = ox + n();
          ay = oy + n();
        } else {
          ax = 2 * x - kx;
          ay = 2 * y - ky;
        }
        kx = ox + n();
        ky = oy + n();
        x = ox + n();
        y = oy + n();
        p.cubicTo(ax, ay, kx, ky, x, y);
        continue;
      case 'Q' || 'T':
        if (k.toUpperCase() == 'Q') {
          kx = ox + n();
          ky = oy + n();
        } else {
          kx = 2 * x - kx;
          ky = 2 * y - ky;
        }
        x = ox + n();
        y = oy + n();
        p.quadraticBezierTo(kx, ky, x, y);
        continue;
      case 'A':
        final rx = n(), ry = n(), a = n(), b = n() != 0, yon = n() != 0;
        x = ox + n();
        y = oy + n();
        p.arcToPoint(Offset(x, y), radius: Radius.elliptical(rx, ry), rotation: a, largeArc: b, clockwise: yon);
      case 'Z':
        p.close();
        x = bx;
        y = by;
    }
    kx = x;
    ky = y;
  }
  return p;
}

final _dolu = Paint();
final _hat = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Paint boya(Color r) => _dolu..color = r;
Paint kalem(Color r, double k) => _hat
  ..color = r
  ..strokeWidth = k;

extension CizimKisa on Canvas {
  void y(String d, Color r) => drawPath(yol(d), boya(r));
  void hat(String d, Color r, double k) => drawPath(yol(d), kalem(r, k));
  void cizgi(double x1, double y1, double x2, double y2, Color r, double k) => drawLine(Offset(x1, y1), Offset(x2, y2), kalem(r, k));
  void da(double x, double y, double r, Color renk) => drawCircle(Offset(x, y), r, boya(renk));
  void ov(double x, double y, double rx, double ry, Color renk) => drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2), boya(renk));
  void kutu(double x, double y, double w, double h, double r, Color renk) => drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), boya(renk));
  void yildiz(double x, double y, double r, [Color renk = Renk.gunes]) {
    save();
    translate(x, y);
    scale(r / 10);
    drawPath(yol(_yildizYolu), boya(renk));
    drawPath(yol(_yildizYolu), kalem(renk, 2.2));
    if (renk == Renk.gunes) {
      rotate(-.66);
      ov(-.5, -3.1, 2, 1.1, const Color(0xBFFFFFFF));
    }
    restore();
  }

  /// Dönüşümlü grup: önce taşı, sonra döndür, sonra ölçekle
  void grup(void Function() ciz, {double x = 0, double y = 0, double a = 0, double sx = 1, double? sy}) {
    save();
    translate(x, y);
    if (a != 0) rotate(a);
    if (sx != 1 || sy != null) scale(sx, sy ?? sx);
    ciz();
    restore();
  }

  /// (0,[dip]) noktası yerde kalacak biçimde ezilip uzama. k>0: basık
  void esnek(double k, void Function() ciz, {double dip = 0}) {
    save();
    translate(0, dip);
    scale(1 + k, 1 - k);
    translate(0, -dip);
    ciz();
    restore();
  }
}

const _yildizYolu = 'M0-10L3.06-4.21 9.51-3.09 4.95 1.61 5.88 8.09 0 5.2-5.88 8.09-4.95 1.61-9.51-3.09-3.06-4.21z';

// --- Hareket eğrileri. y: dokunmadan beri geçen saniye, dokunulmadıysa negatif

/// Sönümlü sallanma (1 -> 0)
double sal(double y, {double hiz = 13, double son = 3.2}) => y < 0 ? 0 : exp(-son * y) * sin(hiz * y);

/// 0 -> 1 -> 0 tepe
double tepe(double y, double sure) => y < 0 || y > sure ? 0 : sin(pi * y / sure);

/// 0..1 ilerleme (dokunulmadıysa 0)
double oran(double y, double sure) => y < 0 ? 0 : (y / sure).clamp(0.0, 1.0);

double yumusak(double v) => Curves.easeInOutCubic.transform(v.clamp(0.0, 1.0));

/// Art arda sönen zıplama yüksekliği (yukarı negatif)
double zipla(double y, double h) {
  if (y < 0 || y > 1.05) return 0;
  if (y < .55) return -h * sin(pi * y / .55);
  if (y < .87) return -h * .35 * sin(pi * (y - .55) / .32);
  return -h * .1 * sin(pi * (y - .87) / .18);
}

/// Göz kırpma: çoğunlukla 1, her [ara] saniyede bir kısa süre 0'a iner
double kirp(double t, {double ara = 3.4, double faz = 0}) {
  final v = (t + faz) % ara;
  return v < .16 ? (1 - sin(pi * v / .16)).clamp(.08, 1) : 1;
}

// --- Ortak parçalar

void goz(Canvas c, double x, double y, double r, double acik, {Color renk = Renk.murekkep}) {
  c.ov(x, y, r, r * 1.25 * acik, renk);
  if (acik > .6) c.da(x + r * .35, y - r * .45, r * .38, Colors.white);
}

void bulut(Canvas c, {Color alt = const Color(0xFFD8EEF8)}) {
  c
    ..y('M-32 20q-16-2-10-18 6-12 20-8 6-18 26-14 16 2 18 16 18-4 22 10 2 14-14 14z', Colors.white)
    ..y('M-41 10q36 10 86 2-2 8-14 8h-64q-7-2-8-10z', alt);
}

void agac(Canvas c, double sallanti, {Color on = Renk.yaprak, Color arka = Renk.yaprakKoyu, bool elma = false}) {
  c
    ..kutu(-5, -22, 10, 26, 4, const Color(0xFFA8612F))
    ..grup(
      () {
        c
          ..da(0, -22, 26, on)
          ..y('M10-46a26 26 0 0 1-22 47 30 30 0 0 0 22-47z', arka);
        if (elma) {
          c
            ..grup(() => elmaCiz(c), x: -10, y: -24, sx: .34, a: sallanti)
            ..grup(() => elmaCiz(c), x: 11, y: -14, sx: .34, a: sallanti * 1.6);
        }
      },
      y: -20,
      a: sallanti,
    );
}

void elmaCiz(Canvas c) => c
  ..y('M0-12q6-8 15-5 12 5 8 20-4 16-14 17-5 1-9-1-4 2-9 1-10-1-14-17-4-15 8-20 9-3 15 5z', Renk.nar)
  ..y('M15-17q12 5 8 20-4 16-14 17-4 0-6-1 18-12 12-36z', Renk.narKoyu)
  ..hat('M0-12q-1-8 4-13', const Color(0xFF7A4420), 3.5)
  ..y('M4-20q6-10 17-7-5 10-17 7z', const Color(0xFF9BE07A))
  ..ov(-12, -5, 4, 6, const Color(0x80FFFFFF));

/// Küçük kedi başı (Mırnav'ın akrabaları); merkez yüzün ortası, genişlik ~28
void kediBasi(Canvas c, double t, {double egim = 0}) => c.grup(
  () {
    c
      ..y('M-64-18L-62-74q2-8 10-4l34 24zM64-18l-2-56q-2-8-10-4l-34 24z', Renk.turuncu)
      ..y('M0-62c48 0 74 26 74 62 0 38-32 58-74 58s-74-20-74-58c0-36 26-62 74-62z', Colors.white)
      ..y('M46-50c18 12 28 29 28 50 0 38-32 58-74 58-10 0-20-1-28-3 62-2 92-46 74-105z', Renk.golge)
      ..y('M-18-61q-4 24-28 30-12 2-19-1 12-24 47-29zM18-61q4 24 28 30 12 2 19-1-12-24-47-29z', Renk.turuncu);
    final g = kirp(t, faz: 1.3);
    c
      ..ov(-32, 0, 15, 18 * g, const Color(0xFF2A9FE8))
      ..ov(32, 0, 15, 18 * g, const Color(0xFFF0A21C))
      ..ov(-31, 1, 8, 13 * g, Renk.murekkep)
      ..ov(31, 1, 8, 13 * g, Renk.murekkep)
      ..y('M-7 17h14q2 1 0 3l-7 7-7-7q-2-2 0-3z', Renk.nar)
      ..hat('M-16 29q8 10 16 0 8 10 16 0', Renk.murekkep, 5);
  },
  sx: .19,
  a: egim,
);

/// Küçük köpek başı (Karabaş'ın akrabaları); merkez yüzün ortası, genişlik ~30
void kopekBasi(Canvas c, double t, {double egim = 0, double agiz = 0, double kulak = 0}) => c.grup(() {
  const k = KopekRenk.kurk, kk = KopekRenk.kulak;
  final s = .1 * sin(t * 2.1) + kulak, g = kirp(t, faz: .7);
  c
    ..ov(0, 0, 14, 13, k)
    ..y('M6-11.7q8 3 8 11.7 0 13-14 13-3 0-5-.5 14-5 11-24.200z', KopekRenk.golge)
    ..y('M0-2.5c4 0 8.5 4 8.5 8.5 0 4.300-4 6.200-8.500 6.200s-8.500-1.900-8.500-6.200c0-4.500 4.500-8.500 8.500-8.500z', KopekRenk.maske);
  if (agiz > .05) c.ov(0, 9.5, 3.6, 3.4 * agiz, const Color(0xFF8E2130));
  c
    ..ov(0, 2.8, 3, 2.2, KopekRenk.burun)
    ..ov(-6, -2, 2.9, 3.300 * g, KopekRenk.goz)
    ..ov(6, -2, 2.9, 3.300 * g, KopekRenk.goz)
    ..ov(-6, -2, 1.9, 2.5 * g, Renk.murekkep)
    ..ov(6, -2, 1.9, 2.5 * g, Renk.murekkep)
    ..da(-5.3, -3, .8, Colors.white)
    ..da(6.7, -3, .8, Colors.white)
    ..grup(() => c.y('M0-2q-7-1-8 8-1 9 4 10 5 0 6-10z', kk), x: -11, y: -7, a: .15 + s)
    ..grup(() => c.y('M0-2q7-1 8 8 1 9-4 10-5 0-6-10z', kk), x: 11, y: -7, a: -.15 - s);
}, a: egim);

void disli(Canvas c, double r, double aci, Color renk, Color gobek) {
  c.grup(
    () {
      for (var i = 0; i < 4; i++) {
        c.grup(() => c.kutu(-8, -46, 16, 92, 4, renk), a: i * pi / 4);
      }
      c
        ..da(0, 0, 33, renk)
        ..da(0, 0, 14, gobek);
    },
    sx: r / 46,
    a: aci,
  );
}

/// [kontur]: koyu zeminde seçilsin diye çevresine beyaz çizgi
void kilit(Canvas c, {double titreme = 0, double acilma = 0, bool kontur = false}) => c.grup(() {
  if (kontur) {
    c
      ..grup(() => c.hat('M-7-3v-6a7 7 0 0 1 14 0v6', Colors.white, 8.5), y: -5 * acilma, a: -.5 * acilma)
      ..kutu(-13.3, -6.3, 26.6, 21.6, 7.3, Colors.white);
  }
  c
    ..grup(() => c.hat('M-7-3v-6a7 7 0 0 1 14 0v6', Renk.murekkep, 4), y: -5 * acilma, a: -.5 * acilma)
    ..kutu(-11, -4, 22, 17, 5, Renk.murekkep)
    ..da(0, 4, 3, Renk.gunes);
}, a: titreme);

/// Roket: taban (0,0), boy ~100
void roketCiz(Canvas c, double t, {double alev = .4}) => c.grup(
  () {
    final a = alev + .12 * sin(t * 23);
    c
      ..grup(() => c.y('M28 0q18 74 32 84 14-10 32-84z', Renk.gunes), y: 266, sy: a, sx: 1)
      ..y('M18 180L-8 236l4 24 34-22zM102 180l26 56-4 24-34-22z', Renk.nar)
      ..y('M60 0q52 60 46 180-2 54-14 88H28q-12-34-14-88Q8 60 60 0z', Colors.white)
      ..y('M60 0q52 60 46 180-2 54-14 88H66q30-120-6-268z', Renk.golge)
      ..y('M60 0q22 26 33 62-33-12-66 0Q38 26 60 0z', Renk.nar)
      ..da(60, 112, 27, Renk.murekkep)
      ..da(60, 112, 20, Renk.denizAcik);
  },
  x: -22.5,
  y: -100,
  sx: .375,
);

void tekerlek(Canvas c, double x, double y, double r, double aci) {
  c
    ..da(x, y, r, Renk.murekkep)
    ..da(x, y, r * .42, Renk.gunes)
    ..grup(() => c.cizgi(-r * .72, 0, r * .72, 0, const Color(0x66FFFFFF), r * .16), x: x, y: y, a: aci);
}

/// Lokomotif: sağa bakar, x -28..28, tekerlek altı y=0
void lokomotif(Canvas c, double aci) => c
  ..y('M9-50l-3-16h16l-3 16z', Renk.murekkep)
  ..kutu(-26, -52, 27, 46, 5, Renk.nar)
  ..kutu(-29, -57, 33, 8, 4, Renk.murekkep)
  ..kutu(-20, -44, 15, 15, 4, const Color(0xFFBFF0FF))
  ..kutu(-4, -32, 32, 26, 8, Renk.nar)
  ..y('M-26-14h54v3q0 5-7 5h-42q-5 0-5-5z', Renk.narKoyu)
  ..da(27, -20, 3.5, Renk.gunes)
  ..let((_) {
    tekerlek(c, -15, -7, 8, aci);
    tekerlek(c, 6, -6, 6, aci * 1.3);
    tekerlek(c, 20, -6, 6, aci * 1.3);
  });

void vagon(Canvas c, double aci, Color on, Color alt) {
  c
    ..kutu(-24, -38, 48, 32, 7, on)
    ..y('M-24-14h48v2q0 6-6 6h-36q-6 0-6-6z', alt);
  tekerlek(c, -13, -6, 6, aci);
  tekerlek(c, 13, -6, 6, aci);
}

extension Uygula<T> on T {
  void let(void Function(T) f) => f(this);
}

/// Metni bir kez ölçüp saklayan yazı çizici
final _yazilar = <String, TextPainter>{};
void yaziCiz(Canvas c, String s, double boy, Color renk, Offset orta) {
  final tp = _yazilar['$s|$boy|${renk.toARGB32()}'] ??= TextPainter(
    text: TextSpan(
      text: s,
      style: yazi(boy, renk: renk, satir: 1),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, orta - Offset(tp.width / 2, tp.height / 2));
}
