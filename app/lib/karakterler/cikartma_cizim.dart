// On sekiz çıkartmanın çizimi ve oyuncak hareketleri. Hepsi 100x100 birimlik karede çizilir.
//
// Her çizim bir [Kalem] üzerinden yapılır: aynı parçalar önce kalın beyaz (kesim kenarı), sonra renkli
// geçilir. Böylece parça hareket edince kenarı da onunla gider, silüet de aynı çizimden çıkar.

import 'dart:math';
import 'dart:ui';

import '../cekirdek/tema.dart';

/// Küçük SVG yol okuyucu (M L H V Q C S A Z ve küçük harfleri). Sonuç saklanır: sabit metinler her karede yeniden okunmaz.
Path yol(String d, [double x = 0, double y = 0, double s = 1]) => _yollar.putIfAbsent((d, x, y, s), () => _oku(d, x, y, s));
final _yollar = <(String, double, double, double), Path>{};
final _parca = RegExp(r'[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)');

Path _oku(String d, double x, double y, double s) {
  final p = Path(), l = [for (final m in _parca.allMatches(d)) m[0]!];
  var i = 0, k = 'M', cx = 0.0, cy = 0.0, bx = 0.0, by = 0.0, sx = 0.0, sy = 0.0;
  double al() => double.parse(l[i++]);
  double px(double v) => x + v * s;
  double py(double v) => y + v * s;
  while (i < l.length) {
    if (RegExp('[A-Za-z]').hasMatch(l[i])) k = l[i++];
    final g = k == k.toLowerCase(), ox = g ? cx : 0.0, oy = g ? cy : 0.0;
    switch (k.toUpperCase()) {
      case 'M':
        cx = bx = ox + al();
        cy = by = oy + al();
        p.moveTo(px(cx), py(cy));
        k = g ? 'l' : 'L';
      case 'L':
        cx = ox + al();
        cy = oy + al();
        p.lineTo(px(cx), py(cy));
      case 'H':
        cx = ox + al();
        p.lineTo(px(cx), py(cy));
      case 'V':
        cy = oy + al();
        p.lineTo(px(cx), py(cy));
      case 'Q':
        final a = ox + al(), b = oy + al();
        cx = ox + al();
        cy = oy + al();
        p.quadraticBezierTo(px(a), py(b), px(cx), py(cy));
      case 'C' || 'S':
        final c_ = k.toUpperCase() == 'C', a = c_ ? ox + al() : 2 * cx - sx, b = c_ ? oy + al() : 2 * cy - sy;
        sx = ox + al();
        sy = oy + al();
        cx = ox + al();
        cy = oy + al();
        p.cubicTo(px(a), py(b), px(sx), py(sy), px(cx), py(cy));
      case 'A':
        final r = al(), r2 = al(), don = al(), buyuk = al() > 0, saat = al() > 0;
        cx = ox + al();
        cy = oy + al();
        p.arcToPoint(Offset(px(cx), py(cy)), radius: Radius.elliptical(r * s, r2 * s), rotation: don, largeArc: buyuk, clockwise: saat);
      case 'Z':
        p.close();
        cx = bx;
        cy = by;
      default:
        throw FormatException('Bilinmeyen yol komutu: $k', d);
    }
  }
  return p;
}

enum Kip { kenar, renk, siluet }

/// Kesim kenarının kalınlığı (her yanda)
const _kenar = 4.6;

class Kalem {
  Kalem(this.c, this.kip, {this.tek = const Color(0xFFFFFFFF), this.ak = 0});
  final Canvas c;
  final Kip kip;

  /// Kenar ve silüet geçişlerinin rengi
  final Color tek;

  /// Renkleri beyaza yaklaştırır (parlama bandı için)
  final double ak;

  final _dolu = Paint();
  final _ince = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round;

  Color _r(Color r) => kip == Kip.renk ? (ak == 0 ? r : Color.lerp(r, const Color(0xFFFFFFFF), ak)!) : tek;

  void doldur(Path p, Color r) {
    c.drawPath(p, _dolu..color = _r(r));
    if (kip == Kip.kenar) {
      c.drawPath(
          p,
          _ince
            ..color = tek
            ..strokeWidth = _kenar * 2
            ..strokeCap = StrokeCap.round);
    }
  }

  void cizgi(Path p, Color r, double en, {StrokeCap uc = StrokeCap.round}) => c.drawPath(
      p,
      _ince
        ..color = _r(r)
        ..strokeWidth = kip == Kip.kenar ? en + _kenar * 2 : en
        ..strokeCap = kip == Kip.kenar ? StrokeCap.round : uc);

  void hat(double x1, double y1, double x2, double y2, Color r, double en) => cizgi(
      Path()
        ..moveTo(x1, y1)
        ..lineTo(x2, y2),
      r,
      en);

  void daire(double x, double y, double r, Color renk) => c.drawCircle(Offset(x, y), kip == Kip.kenar ? r + _kenar : r, _dolu..color = _r(renk));

  void oval(double x, double y, double rx, double ry, Color renk) {
    final e = kip == Kip.kenar ? _kenar : 0;
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: (rx + e) * 2, height: (ry + e) * 2), _dolu..color = _r(renk));
  }

  void kutu(double x, double y, double w, double h, double r, Color renk) {
    final e = kip == Kip.kenar ? _kenar : 0.0;
    c.drawRRect(RRect.fromLTRBR(x - e, y - e, x + w + e, y + h + e, Radius.circular(r + e)), _dolu..color = _r(renk));
  }

  /// İç ayrıntı ya da serbest parçacık: kesim kenarına ve silüete girmez
  void ic(void Function() f) {
    if (kip == Kip.renk) f();
  }

  void kay(double x, double y, void Function() f) {
    c
      ..save()
      ..translate(x, y);
    f();
    c.restore();
  }

  void don(double aci, double x, double y, void Function() f) {
    c
      ..save()
      ..translate(x, y)
      ..rotate(aci)
      ..translate(-x, -y);
    f();
    c.restore();
  }

  void olcek(double sx, double sy, double x, double y, void Function() f) {
    c
      ..save()
      ..translate(x, y)
      ..scale(sx, sy)
      ..translate(-x, -y);
    f();
    c.restore();
  }
}

// --- Hareket yardımcıları. t: oyuncak hareketi (0 ve 1'de dinlenme hâli), u: boştaki döngü (0 ile 1 aynı)

/// Yumuşak 0→1
double yum(double t, double a, double b) {
  final v = ((t - a) / (b - a)).clamp(0.0, 1.0);
  return v * v * (3 - 2 * v);
}

/// a-b arasında yükselir, c-d arasında iner
double zarf(double t, double a, double b, double c, double d) => yum(t, a, b) * (1 - yum(t, c, d));

/// a-b arasında tek tümsek
double tumsek(double t, double a, double b) => t <= a || t >= b ? 0 : sin(pi * (t - a) / (b - a));

/// a'dan başlayıp b'de sönen yaylanma
double yay(double t, double a, double b, int tur) {
  if (t <= a || t >= b) return 0;
  final v = (t - a) / (b - a);
  return sin(2 * pi * tur * v) * (1 - v) * (1 - v);
}

double _s(double u, int n, [double faz = 0]) => sin(2 * pi * (n * u + faz));

const _beyaz = Color(0xFFFFFFFF);
const _altinKoyu = Color(0xFFE8A400);
const _kahve = Color(0xFF7A4420);
const _pembe = Color(0xFFFFB8A8);
const _mavi = Color(0xFF2A9FE8);
const _maviKoyu = Color(0xFF1579B8);
Color _bu(double a) => Color.fromRGBO(255, 255, 255, a);

typedef CikartmaCizimi = void Function(Kalem k, double t, double u);

class CikartmaBilgisi {
  const CikartmaBilgisi(this.ad, this.soz, this.ms, this.ciz);
  final String ad;

  /// Oynatılınca karakterin söylediği
  final String soz;
  final int ms;
  final CikartmaCizimi ciz;
}

const cikartmaBilgileri = <String, CikartmaBilgisi>{
  'elma': CikartmaBilgisi('Kırmızı elma', 'Hart! Isırdıkça yeniden büyüyor.', 2000, _elma),
  'balon': CikartmaBilgisi('Uçan balon', 'Süzül balon, sonra yine gel!', 2600, _balon),
  'lokomotif': CikartmaBilgisi('Lokomotif', 'Çuf çuf! Herkes binsin.', 2200, _lokomotif),
  'roket': CikartmaBilgisi('Roket', 'Üç, iki, bir… Kalkış!', 2600, _roket),
  'pizza': CikartmaBilgisi('Pizza dilimi', 'Sucuklar zıplıyor!', 1900, _pizza),
  'simit': CikartmaBilgisi('Çıtır simit', 'Yuvarlan simit, yuvarlan!', 2000, _simit),
  'muz': CikartmaBilgisi('Muz', 'Kabuklarıyla uçan bir muz!', 1900, _muz),
  'gokkusagi': CikartmaBilgisi('Gökkuşağı', 'Renkler tek tek geliyor.', 2000, _gokkusagi),
  'kelebek': CikartmaBilgisi('Kelebek', 'Pır pır pır!', 2400, _kelebek),
  'gunes': CikartmaBilgisi('Güneş', 'Gözlüğünü taktı, çok havalı!', 2400, _gunes),
  'dondurma': CikartmaBilgisi('Dondurma', 'Eyvah, eriyor! Çabuk ye!', 2400, _dondurma),
  'kaplumbaga': CikartmaBilgisi('Kaplumbağa', 'Nereye gitti? Ce-e!', 2400, _kaplumbaga),
  'gezegen': CikartmaBilgisi('Halkalı gezegen', 'Uydusu fır fır dönüyor.', 2200, _gezegen),
  'cilek': CikartmaBilgisi('Çilek', 'Çilek şapkasını çıkardı, merhaba!', 1900, _cilek),
  'yelkenli': CikartmaBilgisi('Yelkenli', 'Rüzgâr çıktı, sıkı tutun!', 2400, _yelkenli),
  'robot': CikartmaBilgisi('Robot', 'Bip bop! Dans vakti.', 2400, _robot),
  'balik': CikartmaBilgisi('Balık', 'Hop! Takla attı.', 1900, _balik),
  'kupa': CikartmaBilgisi('Altın kupa', 'Şampiyon sensin!', 2100, _kupa),
};

/// [boyut] karesine çizer. [soyma] 0..1: çıkartma köşesinden açılarak yapışır (1: tamamen yapışık).
/// [parlama] 0..1: üzerinden geçen ışık bandı.
void cikartmaCiz(Canvas c, double boyut, String id, {double t = 0, double u = 0, bool kazanildi = true, double soyma = 1, double parlama = 0}) {
  final ciz = (cikartmaBilgileri[id] ?? cikartmaBilgileri['elma']!).ciz;
  c
    ..save()
    ..scale(boyut / 100);
  if (!kazanildi) {
    ciz(Kalem(c, Kip.kenar), 0, 0);
    ciz(Kalem(c, Kip.siluet, tek: const Color(0xFFC3CEDF)), 0, 0);
    c.restore();
    return;
  }
  void hepsi() {
    c
      ..save()
      ..translate(.8, 2.4);
    ciz(Kalem(c, Kip.kenar, tek: const Color(0xFFBFCBDD)), t, u);
    c.restore();
    ciz(Kalem(c, Kip.kenar), t, u);
    ciz(Kalem(c, Kip.renk), t, u);
  }

  if (soyma >= 1) {
    hepsi();
  } else if (soyma > 0) {
    // Katlanma çizgisi sol alttan sağ üste ilerler; kalkık kısım ters yüzüyle görünür
    c
      ..save()
      ..translate(50, 50)
      ..rotate(-pi / 4);
    final x = -62 + 124 * soyma;
    c
      ..clipRect(Rect.fromLTRB(-90, -90, x, 90))
      ..save()
      ..rotate(pi / 4)
      ..translate(-50, -50);
    hepsi();
    c
      ..restore()
      ..translate(2 * x, 0)
      ..scale(-1, 1)
      ..clipRect(Rect.fromLTRB(x, -90, 90, 90))
      ..rotate(pi / 4)
      ..translate(-50, -50);
    ciz(Kalem(c, Kip.kenar, tek: const Color(0xFFDDE6F1)), t, u);
    c.restore();
  }
  if (parlama > 0 && parlama < 1) {
    final x = -30 + 160 * parlama;
    for (final (a, b) in const [(0.0, 15.0), (20.0, 25.0)]) {
      c
        ..save()
        ..clipPath(Path()
          ..addPolygon([Offset(x + a, -10), Offset(x + b, -10), Offset(x + b - 34, 112), Offset(x + a - 34, 112)], true));
      ciz(Kalem(c, Kip.renk, ak: .6), t, u);
      c.restore();
    }
  }
  c.restore();
}

// --- Çizimler

void _elma(Kalem k, double t, double u) {
  final govde = yol('M0-12q6-8 15-5 12 5 8 20-4 16-14 17-5 1-9-1-4 2-9 1-10-1-14-17-4-15 8-20 9-3 15 5z', 50, 54, 1.55);
  final golge = yol('M15-17q12 5 8 20-4 16-14 17-4 0-6-1 18-12 12-36z', 50, 54, 1.55);
  // Isırıklar belirir; büyürken sağa doğru kayıp kaybolurlar
  final a = t > .1 && t < .8, b = t > .32 && t < .8, kac = 46 * yum(t, .6, .8);
  Path isir(Path p, double e) {
    if (!a) return p;
    final d = Path();
    void disle(double x, double y, double r) => d.addOval(Rect.fromCircle(center: Offset(x + kac, y), radius: r - e));
    disle(87, 43, 14);
    disle(87, 61, 13);
    disle(96, 52, 16);
    if (b) {
      disle(75, 41, 12);
      disle(73, 56, 13);
      disle(84, 52, 16);
    }
    return Path.combine(PathOperation.difference, p, d);
  }

  final ez = tumsek(t, .04, .2) + tumsek(t, .27, .43) - 1.1 * tumsek(t, .66, .86) + .6 * tumsek(t, .86, 1);
  k.don(.05 * _s(u, 4) + .12 * yay(t, .05, .6, 3), 50, 90, () {
    k.olcek(1 + .09 * ez, 1 - .12 * ez, 50, 90, () {
      k.cizgi(yol('M0-12q-1-8 4-13', 50, 54, 1.55), _kahve, 5);
      k.don(.12 * _s(u, 4, .15) + .5 * yay(t, 0, 1, 4), 56, 24, () {
        k.doldur(yol('M4-20q6-10 17-7-5 10-17 7z', 50, 54, 1.55), const Color(0xFF7ED063));
        k.ic(() => k.cizgi(yol('M6-20q6-4 12-5', 50, 54, 1.55), Renk.yaprak, 1.8));
      });
      k.doldur(isir(govde, 3.2), const Color(0xFFFFF0C2));
      k.ic(() {
        k.doldur(isir(govde, 0), Renk.nar);
        k.doldur(isir(golge, 0), Renk.narKoyu);
        k.don(.2, 31, 46, () => k.oval(31, 46, 5, 8, _bu(.5)));
        // Kırıntılar
        for (var i = 0; i < 6; i++) {
          final v = ((t - (i < 3 ? .1 : .33)) / .3);
          if (v > 0 && v < 1) k.daire(80 + (i % 3) * 6 * v + 6 * v, 50 - 16 * v + 44 * v * v + (i % 3) * 5, 2.4 * (1 - v), const Color(0xFFFFE9A8));
        }
      });
    });
  });
}

void _balon(Kalem k, double t, double u) {
  final cik = zarf(t, .12, .48, .56, .9), ez = tumsek(t, 0, .14) + .8 * tumsek(t, .86, 1);
  final x = 9 * sin(t * 4 * pi) * cik, sal = .07 * _s(u, 4) + .16 * sin(t * 4 * pi + 1) * cik;
  k.kay(x, -58 * cik + _s(u, 4, .2) * 1.4, () {
    k.olcek(1 - .2 * cik + .06 * ez, 1 - .2 * cik - .09 * ez, 50, 72, () {
      final e = 4 + 5 * _s(u, 8) + 9 * sin(t * 10 * pi) * cik;
      k.cizgi(
          Path()
            ..moveTo(50, 74)
            ..cubicTo(50 - e, 80, 50 + e, 87, 50 - e * .5, 94),
          Renk.murekkep,
          2.4);
      k.don(sal, 50, 74, () {
        k.doldur(yol('M52 146l10-14 10 14z', 19.6, 5, .49), _maviKoyu);
        k.doldur(yol('M62 4c34 0 54 26 54 58 0 38-30 76-54 76-24 0-54-38-54-76C8 30 28 4 62 4z', 19.6, 5, .49), _mavi);
        k.ic(() {
          k.doldur(yol('M92 13c16 11 24 29 24 49 0 38-30 76-54 76-7 0-14-3-21-8 46-10 68-66 51-117z', 19.6, 5, .49), _maviKoyu);
          k.cizgi(yol('M26 52q4-22 22-30', 19.6, 5, .49), _bu(.75), 4);
        });
      });
    });
  });
}

void _teker(Kalem k, double x, double y, double r, double aci) {
  k.daire(x, y, r, Renk.murekkep);
  k.ic(() {
    for (var i = 0; i < 2; i++) {
      final a = aci + i * pi / 2, d = Offset(cos(a), sin(a)) * (r * .66);
      k.hat(x - d.dx, y - d.dy, x + d.dx, y + d.dy, const Color(0xFF7C8BB8), r * .2);
    }
    k.daire(x, y, r * .36, Renk.gunes);
  });
}

void _lokomotif(Kalem k, double t, double u) {
  final x = -5 * tumsek(t, 0, .2) + 13 * zarf(t, .16, .45, .6, .95), is_ = zarf(t, .08, .2, .75, .95);
  final zip = is_ * sin(t * 22 * pi).abs() * 2.2, aci = (x * .09) + t * 0;
  k.ic(() {
    // Bacadan çıkan dumanlar
    for (var i = 0; i < 5; i++) {
      final v = (u * 6 + i / 5) % 1, g = (.55 + .8 * is_) * sin(pi * min(1, v * 1.15)).abs();
      if (i.isEven || is_ > .1) k.daire(69 + x - v * (8 + 26 * is_) + 3 * sin(v * 9 + i), 20 - v * (15 + 12 * is_), 6.4 * g, const Color(0xFFD3E2F0));
    }
  });
  k.kay(x, 0, () {
    k.kay(0, -zip + .5 * _s(u, 12), () {
      k.don(.03 * is_ * sin(t * 22 * pi), 50, 80, () {
        k.doldur(yol('M64 46l-4-17h19l-4 17z'), Renk.murekkep);
        k.kutu(58, 25, 23, 6, 3, Renk.murekkep);
        k.kutu(38, 43, 50, 29, 12, Renk.nar);
        k.ic(() => k.doldur(yol('M40 60h48q0 12-12 12H40z'), Renk.narKoyu));
        k.kutu(15, 24, 31, 48, 5, Renk.nar);
        k.ic(() => k.kutu(15, 60, 31, 12, 3, Renk.narKoyu));
        k.kutu(10, 18, 41, 9, 4.5, Renk.murekkep);
        k.ic(() {
          k.kutu(22, 33, 17, 16, 4, const Color(0xFFBFF0FF));
          k.doldur(yol('M24 47l9-12h4l-9 12z'), _bu(.7));
          k.kutu(53, 43, 5, 29, 0, Renk.gunes);
          k.daire(82, 54, 5, const Color(0xFFFFE9A8));
        });
      });
    });
    k.kutu(12, 70, 78, 8, 4, Renk.murekkep);
    k.doldur(yol('M86 72l9 13H82z'), Renk.gunes);
    _teker(k, 30, 78, 11.5, aci * 3);
    _teker(k, 56, 81, 8.5, aci * 4);
    _teker(k, 75, 81, 8.5, aci * 4);
  });
}

void _roket(Kalem k, double t, double u) {
  final gaz = zarf(t, .06, .2, .86, .96), git = zarf(t, .2, .48, .56, .88), tit = zarf(t, .05, .12, .2, .26);
  final ez = tumsek(t, .02, .22) + 1.1 * tumsek(t, .86, 1);
  const x = 32.5, y = 6.0, s = .29;
  k.don(.3 + .03 * _s(u, 4), 50, 55, () {
    k.kay(sin(t * 90) * 1.5 * tit, -60 * git, () {
      k.olcek((1 - .62 * git) * (1 + .1 * ez), (1 - .62 * git) * (1 - .13 * ez), 50, 80, () {
        final a = .55 + .12 * _s(u, 24) + gaz * (.7 + .18 * sin(t * 120));
        k.olcek(1, a, 50, y + 268 * s, () {
          k.doldur(yol('M24 262q16 80 36 94 20-14 36-94z', x, y, s), Renk.turuncu);
          k.ic(() => k.doldur(yol('M40 262q10 48 20 58 10-10 20-58z', x, y, s), Renk.gunes));
        });
        k.doldur(yol('M18 170L-14 236l4 30 42-26zM102 170l32 66-4 30-42-26z', x, y, s), Renk.nar);
        k.ic(() => k.doldur(yol('M102 170l32 66-4 30-42-26z', x, y, s), Renk.narKoyu));
        k.doldur(yol('M60 0q52 60 46 180-2 54-14 88H28q-12-34-14-88Q8 60 60 0z', x, y, s), const Color(0xFFF1F6FB));
        k.ic(() {
          k.doldur(yol('M60 0q52 60 46 180-2 54-14 88H66q30-120-6-268z', x, y, s), const Color(0xFFCBDAEA));
          k.doldur(yol('M60 0q24 28 36 70-36-14-72 0Q36 28 60 0z', x, y, s), Renk.nar);
          k.daire(x + 60 * s, y + 116 * s, 30 * s, Renk.murekkep);
          k.daire(x + 60 * s, y + 116 * s, 21 * s, Renk.denizAcik);
          k.cizgi(yol('M49 112q3-9 11-10', x, y, s), _beyaz, 1.8);
          k.doldur(yol('M17 212h86l-5 26H22z', x, y, s), Renk.nar);
        });
      });
    });
  });
}

void _pizza(Kalem k, double t, double u) {
  double zip(int i) => tumsek(t, .1 + i * .16, .44 + i * .16);
  final ez = tumsek(t, 0, .12) + [for (var i = 0; i < 3; i++) .7 * tumsek(t, .4 + i * .16, .54 + i * .16)].reduce((a, b) => a + b);
  k.don(.04 * _s(u, 4) + .07 * yay(t, 0, 1, 3), 50, 90, () {
    k.olcek(1 + .06 * ez, 1 - .08 * ez, 50, 92, () {
      final d = 1.5 * _s(u, 4) + 7 * tumsek(t, .15, .95);
      k.cizgi(Path()..moveTo(31, 56)..lineTo(31, 62 + d), const Color(0xFFFFD45E), 6);
      k.cizgi(Path()..moveTo(68, 58)..lineTo(68, 66 + d * .7), const Color(0xFFFFD45E), 6);
      k.doldur(yol('M17 35q33-17 66 0L53 90q-3 4-6 0z'), const Color(0xFFFFD45E));
      k.ic(() => k.doldur(yol('M83 35L53 90q-3 4-5 1 22-28 24-61 6 2 11 5z'), const Color(0xFFF2B93B)));
      k.doldur(yol('M12 26q38-22 76 0 4 4 1 9-3 5-8 3-31-15-62 0-5 2-8-3-3-5 1-9z'), const Color(0xFFD98B3A));
      k.ic(() => k.cizgi(yol('M18 27q32-16 62-1'), const Color(0xFFF2AE5F), 3.6));
      k.ic(() {
        k.doldur(yol('M62 64q6-3 9 3-6 3-9-3zM30 47q5-3 8 2-5 3-8-2z'), Renk.yaprak);
        k.doldur(yol('M46 39q5-3 8 2-5 3-8-2z'), Renk.yaprak);
      });
    });
    const yer = [(38.0, 49.0, 7.2), (62.0, 47.0, 7.6), (50.0, 68.0, 6.6)];
    for (var i = 0; i < 3; i++) {
      final (x, y, r) = yer[i];
      final h = zip(i);
      void sucuk() => k.don(h * 5, x, y - 34 * h, () {
            k.daire(x, y - 34 * h, r, Renk.nar);
            k.ic(() {
              k.daire(x - r * .3, y - 34 * h - r * .25, r * .22, Renk.narKoyu);
              k.daire(x + r * .35, y - 34 * h + r * .1, r * .2, Renk.narKoyu);
              k.daire(x - r * .1, y - 34 * h + r * .45, r * .18, Renk.narKoyu);
            });
          });
      h > 0 ? sucuk() : k.ic(sucuk);
    }
  });
}

void _simit(Kalem k, double t, double u) {
  final x = -12 * tumsek(t, 0, .24) + 30 * tumsek(t, .2, .74) - 7 * tumsek(t, .72, .9), zip = 10 * tumsek(t, .3, .6);
  k.kay(x, -zip, () {
    k.don(.06 * _s(u, 4) + x / 24 + 2 * pi * yum(t, .2, .9), 50, 50, () {
      final halka = yol('M50 22A28 28 0 1 1 49.9 22z');
      k.cizgi(halka, const Color(0xFFB5651D), 19);
      k.ic(() {
        k.cizgi(yol('M28 33A28 28 0 0 1 78 48'), const Color(0xFFD98B3A), 12);
        k.cizgi(yol('M25 62A28 28 0 0 0 44 77'), const Color(0xFFD98B3A), 8);
        for (var i = 0; i < 19; i++) {
          final a = i * .33, x = 50 + 28 * cos(a) + (i % 3 - 1) * 4.6, y = 50 + 28 * sin(a) + (i % 2) * 5 - 2.5;
          k.don(i * .7, x, y, () => k.oval(x, y, 2.7, 1.6, const Color(0xFFFFF0C2)));
        }
      });
    });
  });
  k.ic(() {
    for (var i = 0; i < 6; i++) {
      final v = (t - .5) / .35;
      if (v > 0 && v < 1) k.oval(50 + (i - 2.5) * 16 * v, 40 - 40 * v + 74 * v * v, 2.6 * (1 - v), 1.8 * (1 - v), const Color(0xFFD98B3A));
    }
  });
}

void _muz(Kalem k, double t, double u) {
  final h = zarf(t, .12, .34, .66, .9), ez = tumsek(t, 0, .14) + tumsek(t, .88, 1), kanat = h * sin(t * 26 * pi);
  final ac = .08 * _s(u, 4) + .5 * kanat - .25 * tumsek(t, 0, .14);
  k.kay(0, -14 * h - 3 * kanat.abs(), () {
    k.don(.05 * _s(u, 4, .3) + .1 * sin(t * 4 * pi) * h, 50, 92, () {
      k.olcek(1 + .09 * ez, 1 - .12 * ez, 50, 92, () {
        k.doldur(yol('M39 56C36 34 40 14 49 9q3-2 6 0c9 7 11 27 7 47z'), const Color(0xFFFFF3CF));
        k.ic(() {
          k.doldur(yol('M55 9c9 7 11 27 7 47h-9c6-16 7-33 2-47z'), const Color(0xFFEBD9A4));
          k.cizgi(yol('M46 20q-3 8-3 17'), _beyaz, 2.6);
        });
        void yan(Color r, Color r2) => k.don(ac, 42, 54, () {
              k.doldur(yol('M43 47C30 38 13 48 9 66c-1 6 5 8 8 3 6-9 14-9 25-5z'), r);
              k.ic(() => k.doldur(yol('M43 54C30 49 17 55 10 69c2 3 5 2 7 0 6-9 14-9 25-5z'), r2));
            });
        yan(Renk.gunes, _altinKoyu);
        k.olcek(-1, 1, 50.5, 0, () => yan(const Color(0xFFF7B733), const Color(0xFFD99A00)));
        k.doldur(yol('M37 51q13-5 27 0 2 26-9 39-4 4-9 0Q35 77 37 51z'), Renk.gunes);
        k.ic(() => k.doldur(yol('M56 49q5 0 8 2 2 26-9 39-3 3-6 2 10-18 7-43z'), _altinKoyu));
        k.kutu(46, 88, 9, 6, 2.5, _kahve);
      });
    });
  });
}

Path _bulut(double x, double y) => Path()
  ..addOval(Rect.fromCircle(center: Offset(x - 8, y + 1), radius: 7))
  ..addOval(Rect.fromCircle(center: Offset(x + 1, y - 4), radius: 9.5))
  ..addOval(Rect.fromCircle(center: Offset(x + 10, y + 1), radius: 7))
  ..addRRect(RRect.fromLTRBR(x - 15, y - 1, x + 17, y + 8, const Radius.circular(4.5)));
final _solBulut = _bulut(18, 76), _sagBulut = _bulut(81, 76);

void _gokkusagi(Kalem k, double t, double u) {
  const renk = [Renk.nar, Renk.turuncu, Renk.gunes, Renk.yaprak, _mavi, Renk.gece];
  void kemer(int i, double r, double en) {
    final son = t == 0 ? 1.0 : 1 - yum(t, i * .03, .16 + i * .03) + yum(t, .26 + i * .07, .5 + i * .07);
    if (son <= 0) return;
    // Yerleşince hafif taşar
    final b = 1 + .05 * tumsek(t, .48 + i * .07, .66 + i * .07);
    k.cizgi(Path()..addArc(Rect.fromCircle(center: const Offset(50, 74), radius: r * b), pi, pi * son), renk[i], en, uc: StrokeCap.butt);
  }

  k.kay(0, -2 + .8 * _s(u, 4), () {
    for (var i = 0; i < 6; i++) {
      kemer(i, 41 - i * 5.6, 6.2);
    }
  });
  final z1 = 5 * tumsek(t, .1, .3) + 1.2 * _s(u, 4), z2 = 7 * tumsek(t, .45, .68) + 1.2 * _s(u, 4, .4);
  for (final (p, z) in [(_solBulut, z1), (_sagBulut, z2)]) {
    k.kay(0, -z, () {
      k.doldur(p, const Color(0xFFE9F4FB));
      k.ic(() {
        final x = identical(p, _solBulut) ? 18.0 : 81.0;
        k.kutu(x - 14, 79, 30, 5, 2.5, const Color(0xFFBFDCEC));
      });
    });
  }
}

void _kelebek(Kalem k, double t, double u) {
  final uc = zarf(t, .06, .25, .75, .95), a = 2 * pi * yum(t, .1, .9);
  final kn = .9 + .1 * _s(u, 12) - uc * (.34 + .34 * sin(t * 40 * pi));
  k.kay(20 * sin(a * 2) * uc, -14 * uc - 12 * sin(a) * uc + _s(u, 4), () {
    k.don(.16 + .05 * _s(u, 4, .2) + .3 * sin(a * 2 + 1.4) * uc, 50, 52, () {
      void kanat(bool sag) => k.olcek(sag ? -kn : kn, 1, 50, 50, () {
            k.doldur(yol('M48 54C30 50 15 62 20 76c6 15 26 6 29-16z'), sag ? const Color(0xFFD96F17) : Renk.turuncu);
            k.doldur(yol('M49 50C42 22 14 10 9 28 4 46 24 58 49 56z'), sag ? Renk.gece : const Color(0xFF7867E0));
            k.ic(() {
              k.oval(24, 34, 7, 8, Renk.gunes);
              k.oval(38, 44, 3.6, 4.4, sag ? const Color(0xFF8F80EC) : const Color(0xFFB5AAF6));
              k.oval(30, 69, 4.4, 5, const Color(0xFFFFE9A8));
            });
          });
      kanat(false);
      kanat(true);
      k.cizgi(yol('M49 34q-2-14-11-17M51 34q2-14 11-17'), Renk.murekkep, 2.6);
      k.ic(() {
        k.daire(38, 17, 2.8, Renk.nar);
        k.daire(62, 17, 2.8, Renk.nar);
      });
      k.kutu(45.5, 34, 9, 42, 4.5, Renk.murekkep);
      k.daire(50, 35, 6.6, Renk.murekkep);
      k.ic(() {
        k.daire(47.6, 34, 1.5, _beyaz);
        k.daire(52.4, 34, 1.5, _beyaz);
      });
    });
  });
}

void _yuz(Kalem k, double x, double y, double s, {double kirp = 0, bool gulus = true}) {
  for (final i in [-1, 1]) {
    k.oval(x + i * 8 * s, y, 2.7 * s, max(.5, 3.6 * (1 - kirp)) * s, Renk.murekkep);
    if (kirp < .5) k.daire(x + i * 8 * s + .8 * s, y - 1.3 * s, 1 * s, _beyaz);
    k.oval(x + i * 13.5 * s, y + 5.4 * s, 3.2 * s, 2.1 * s, const Color(0xFFFF9C8B));
  }
  if (gulus) k.cizgi(yol('M-5 0q5 6 10 0', x, y + 5 * s, s), Renk.murekkep, 2.2 * s);
}

/// Seyrek göz kırpma: döngüde iki kez
double _kirp(double u) => max(tumsek(u, .2, .215), tumsek(u, .7, .715));

void _gunes(Kalem k, double t, double u) {
  final g = yum(t, .12, .34) * (1 - yum(t, .74, .9)), uz = zarf(t, .1, .3, .7, .95);
  final ez = tumsek(t, 0, .14) - .5 * tumsek(t, .32, .5) + .5 * tumsek(t, .9, 1);
  k.don(2 * pi * u / 5 + 2 * pi / 10 * 4 * yum(t, .05, .95), 50, 50, () {
    for (var i = 0; i < 10; i++) {
      final a = i * pi / 5, r = 37 + (i.isEven ? 2 : 0) + 1.4 * _s(u, 8, i / 2) + 5 * uz * (i.isEven ? 1 : .4);
      k.hat(50 + 29 * cos(a), 50 + 29 * sin(a), 50 + r * cos(a), 50 + r * sin(a), i.isEven ? Renk.turuncu : Renk.gunes, 8);
    }
  });
  k.olcek(1 + .07 * ez, 1 - .07 * ez, 50, 74, () {
    k.daire(50, 50, 25, Renk.gunes);
    k.ic(() {
      k.doldur(yol('M62 28a25 25 0 0 1-26 42 25 25 0 0 0 14 5 25 25 0 0 0 12-47z'), const Color(0xFFF7B000));
      _yuz(k, 50, 48, 1, kirp: _kirp(u), gulus: g == 0);
      if (g > 0) k.cizgi(yol('M43 57q8 7 15-1'), Renk.murekkep, 2.6);
    });
    if (g > 0 || t > 0 && t < .9) {
      k.ic(() => k.kay(0, -62 * (1 - g), () {
            if (g < .02) return;
            k.cizgi(yol('M25 42l50 0'), Renk.murekkep, 3.4);
            k.doldur(yol('M31 41h17q1 14-8 14-9 0-9-14zM52 41h17q0 14-9 14-9 0-8-14z'), Renk.murekkep);
            k.doldur(yol('M34 43h5l-4 7q-1-3-1-7zM55 43h5l-4 7q-1-3-1-7z'), _bu(.55));
          }));
    }
  });
}

void _dondurma(Kalem k, double t, double u) {
  final m = yum(t, .08, .6) * (1 - yum(t, .66, .8)), g = tumsek(t, .68, .86) - .5 * tumsek(t, .86, 1);
  const pembe = Color(0xFFFF8FA3), pembeKoyu = Color(0xFFE2687F), vanilya = Color(0xFFFFE9A8), vanilyaKoyu = Color(0xFFF2C866);
  k.don(.05 * _s(u, 4) + .08 * yay(t, .7, 1, 2), 50, 94, () {
    k.doldur(yol('M32 54h36L53 92q-3 4-6 0z'), const Color(0xFFE29A45));
    k.ic(() {
      k.doldur(yol('M68 54L53 92q-2 3-4 2 9-18 10-40z'), const Color(0xFFC57A2A));
      k.cizgi(yol('M39 56l17 26M50 56l10 15M61 56L44 82M50 56L39 70'), const Color(0xFFB5651D), 1.6);
    });
    final damla = m * 20;
    for (final (x, a) in const [(36.0, .8), (47.0, 1.15), (62.0, .95)]) {
      k.cizgi(Path()..moveTo(x, 54)..lineTo(x, 57 + damla * a + 1.2 * _s(u, 4, a)), vanilya, 7);
    }
    k.olcek(1 + .1 * m - .05 * g, 1 - .34 * m + .1 * g, 50, 58, () {
      k.daire(50, 45, 18.5, vanilya);
      k.ic(() => k.doldur(yol('M58 28a18.500 18.500 0 0 1-18 32 18.500 18.500 0 0 0 18-32z'), vanilyaKoyu));
      k.kay(4 * m, 0, () {
        k.don(.3 * m, 50, 38, () {
          k.daire(50, 26, 14.5, pembe);
          k.cizgi(Path()..moveTo(41, 34)..lineTo(41, 38 + 5 * m), pembe, 6);
          k.cizgi(Path()..moveTo(56, 35)..lineTo(56, 41 + 7 * m), pembe, 6);
          k.ic(() {
            k.doldur(yol('M57 13a14.500 14.500 0 0 1-15 25 14.500 14.500 0 0 0 15-25z'), pembeKoyu);
            k.don(.5, 42, 20, () => k.oval(42, 20, 2.6, 4.4, _bu(.65)));
            for (final (x, y, r) in const [(50.0, 20.0, Renk.deniz), (46.0, 29.0, Renk.gunes), (56.0, 27.0, Renk.yaprak)]) {
              k.hat(x - 1.4, y - 1, x + 1.4, y + 1, r, 2.2);
            }
          });
        });
      });
    });
    // Kiraz
    k.kay(10 * m, 21 * m - 9 * max(0, g), () {
      k.don(.9 * m + .1 * _s(u, 4, .2), 50, 14, () {
        k.cizgi(yol('M50 11q1-5 6-6'), _kahve, 2.2);
        k.daire(50, 13, 5, Renk.nar);
        k.ic(() => k.daire(48.4, 11.4, 1.4, _bu(.8)));
      });
    });
  });
}

void _kaplumbaga(Kalem k, double t, double u) {
  // Kabuğa girer, sallanır, önce bir bakar, sonra çıkar
  final ic = yum(t, .05, .18) * (1 - .55 * yum(t, .55, .63)) * (1 - yum(t, .76, .9)), ayak = yum(t, .05, .16) * (1 - yum(t, .8, .93));
  final sal = .16 * yay(t, .2, .6, 3), y = 9 * ayak;
  const ten = Color(0xFF8ED06B), tenKoyu = Color(0xFF6DB54C);
  k.don(sal, 48, 80, () {
    k.kay(0, y, () {
      k.don(.12 * _s(u, 8) * (1 - ayak), 20, 62, () => k.doldur(yol('M24 58q-10 0-14 8 8 3 16 0z', 8 * ayak), ten));
      // Baş
      k.kay(-26 * ic, 6 * ic + .8 * _s(u, 4) * (1 - ic), () {
        k.olcek(1 - .25 * ic, 1 - .25 * ic, 82, 52, () {
          k.cizgi(yol('M66 62q12 2 15-10'), tenKoyu, 11);
          k.oval(83, 46, 11.5, 11, ten);
          k.ic(() {
            final b = max(_kirp(u), tumsek(t, .66, .72));
            k.oval(86, 44, 2.8, max(.5, 3.8 * (1 - b)), Renk.murekkep);
            if (b < .5) k.daire(87, 42.6, 1.1, _beyaz);
            k.oval(80, 50, 2.8, 1.9, const Color(0xFFFF9C8B));
            k.cizgi(yol('M84 51q4 2 7-1'), Renk.murekkep, 1.9);
          });
        });
      });
      for (final (x, r, f) in const [(32.0, ten, 0.0), (63.0, tenKoyu, .5)]) {
        k.kutu(x - 7, 66 - 12 * ayak + .5 * _s(u, 4, f), 14, 16, 6, r);
      }
      k.olcek(1 + .015 * _s(u, 4), 1 - .02 * _s(u, 4) - .06 * tumsek(t, .12, .24), 48, 70, () {
        k.doldur(yol('M17 64C16 38 32 24 48 24s32 14 31 40z'), Renk.yaprak);
        k.ic(() {
          k.doldur(yol('M60 27c12 6 20 18 19 37H56c10-10 12-24 4-37z'), Renk.yaprakKoyu);
          k.doldur(yol('M41 34h14l7 11-7 11H41l-7-11z'), const Color(0xFFB9E38C));
          k.doldur(yol('M26 41l6 4-5 9-8 1q1-8 7-14zM70 41l-6 4 5 9 8 1q-1-8-7-14z'), const Color(0xFF8FD176));
        });
        k.kutu(13, 59, 70, 10, 5, const Color(0xFFFFE2A0));
        k.ic(() => k.kutu(13, 64.5, 70, 4.5, 2.2, const Color(0xFFE0B35E)));
      });
    });
  });
}

void _gezegen(Kalem k, double t, double u) {
  final don = yum(t, .05, .95), zip = tumsek(t, .1, .5) + .4 * tumsek(t, .52, .76), ez = tumsek(t, 0, .12) + .8 * tumsek(t, .46, .58);
  final a = 2 * pi * (u * 2 + 2 * don) + .6, egim = -.28 + .06 * _s(u, 4) + .35 * yay(t, .05, 1, 3);
  k.kay(0, -9 * zip, () {
    k.don(egim, 50, 52, () {
      void ay() => k.kay(50 + 39 * cos(a), 52 + 17 * sin(a), () {
            final r = 5.6 + 1.4 * sin(a);
            k.daire(0, 0, r, const Color(0xFFBFF0FF));
            k.ic(() => k.daire(r * .25, r * .2, r * .3, Renk.denizAcik));
          });
      void yarim(double bas) {
        k.cizgi(Path()..addArc(const Rect.fromLTRB(9, 41, 91, 63), bas, pi), bas == 0 ? Renk.gunes : _altinKoyu, 6, uc: StrokeCap.butt);
      }

      yarim(pi);
      if (sin(a) < 0) ay();
      k.olcek(1 + .08 * ez, 1 - .1 * ez, 50, 76, () {
        k.daire(50, 52, 25, Renk.turuncu);
        k.ic(() {
          k.c
            ..save()
            ..clipPath(Path()..addOval(Rect.fromCircle(center: const Offset(50, 52), radius: 25)));
          final x = ((u * 2 + don * 2) % 1) * 64;
          for (final o in [x - 64, x]) {
            k.kutu(20 + o, 36, 26, 5.5, 2.7, const Color(0xFFFFB25E));
            k.kutu(46 + o, 46, 20, 4.5, 2.2, const Color(0xFFFFB25E));
            k.kutu(26 + o, 64, 24, 5, 2.5, const Color(0xFFFFB25E));
            k.daire(64 + o, 37, 3.6, const Color(0xFFD96F17));
          }
          k.doldur(yol('M62 26a26 26 0 0 1-30 47 34 34 0 0 0 18 6 30 30 0 0 0 30-30z'), const Color(0x59B5480A));
          k.c.restore();
          _yuz(k, 47, 47, .82, kirp: _kirp(u));
        });
      });
      // Önde kalan halka yarısı yüzün altından geçer
      k.ic(() => yarim(0));
      if (k.kip != Kip.renk) yarim(0);
      if (sin(a) >= 0) ay();
    });
  });
}

void _cilek(Kalem k, double t, double u) {
  final h = tumsek(t, .14, .62), ez = tumsek(t, 0, .18) * 1.1 + tumsek(t, .58, .76) - .6 * tumsek(t, .2, .42) - .4 * tumsek(t, .76, .92);
  k.don(.05 * _s(u, 4) + .1 * yay(t, .55, 1, 3), 50, 90, () {
    k.olcek(1 + .09 * ez, 1 - .11 * ez, 50, 90, () {
      k.doldur(yol('M50 91C33 86 13 62 18 43c4-13 20-15 32-9 12-6 28-4 32 9 5 19-15 43-32 48z'), Renk.nar);
      k.ic(() {
        k.doldur(yol('M68 32c7 1 12 5 14 11 5 19-15 43-32 48-3-1-6-2-9-5 24-9 35-32 27-54z'), Renk.narKoyu);
        const yer = [(29, 48), (42, 46), (57, 47), (71, 48), (35, 60), (50, 60), (65, 61), (43, 73), (57, 73), (50, 83)];
        for (var i = 0; i < yer.length; i++) {
          final (x, y) = yer[i];
          final b = 1 + .7 * tumsek(t, .1 + i * .05, .3 + i * .05);
          k.oval(x.toDouble(), y.toDouble(), 1.7 * b, 2.5 * b, const Color(0xFFFFD45E));
        }
        k.don(.35, 26, 42, () => k.oval(26, 41, 2.6, 4.6, _bu(.5)));
        _yuz(k, 50, 54, .74, kirp: _kirp(u));
      });
    });
    k.kay(0, -30 * h + 4 * ez, () {
      k.don(2 * pi * yum(t, .14, .62) + .06 * _s(u, 4, .2), 50, 30, () {
        k.cizgi(yol('M50 28q0-8 5-13'), Renk.yaprakKoyu, 5);
        k.doldur(yol('M50 25C40 20 30 22 23 30c7 1 11 3 13 11 6-1 10-3 14-8 4 5 8 7 14 8 2-8 6-10 13-11-7-8-17-10-27-5z'), Renk.yaprak);
        k.ic(() => k.doldur(yol('M50 25c10-5 20-3 27 5-7 1-11 3-13 11-6-1-10-3-14-8z'), Renk.yaprakKoyu));
      });
    });
  });
}

void _yelkenli(Kalem k, double t, double u) {
  final g = zarf(t, .08, .3, .62, .92);
  final yat = .05 * _s(u, 4) + .24 * g * (.7 + .3 * sin(t * 8 * pi)) - .1 * yay(t, .8, 1, 1), x = 11 * g - 5 * tumsek(t, 0, .16);
  double dalga(double x) => 84 + (2.2 + 1.6 * g) * sin(x * .22 - 2 * pi * (u * 8 + 3 * yum(t, 0, 1)));
  k.kay(x, 1.6 * _s(u, 4, .25) - 3 * g * sin(t * 8 * pi).abs(), () {
    k.don(yat, 50, 84, () {
      k.hat(50, 14, 50, 68, _kahve, 4);
      k.doldur(yol('M50 12h-15l5 4-5 5h15z'), Renk.nar);
      final s = 1 + .1 * g + .02 * _s(u, 4);
      k.olcek(s, 1, 53, 0, () {
        k.doldur(yol('M54 18C74 27 83 44 83 60q-15 3-29 0z'), Renk.gunes);
        k.ic(() => k.doldur(yol('M78 42q5 9 5 18-15 3-29 0v-6q16 2 24-12z'), _altinKoyu));
      });
      k.olcek(s, 1, 47, 0, () {
        k.doldur(yol('M46 27C34 35 25 46 21 59q13 3 25 1z'), const Color(0xFFFF9C8B));
        k.ic(() => k.doldur(yol('M24 51q-2 4-3 8 13 3 25 1v-5q-12 1-22-4z'), const Color(0xFFE77A6B)));
      });
      k.doldur(yol('M15 65q35 6 70 0-3 15-12 22H28Q18 81 15 65z'), const Color(0xFFA8612F));
      k.ic(() {
        k.doldur(yol('M85 65q-3 15-12 22H52q18-6 22-21z'), const Color(0xFF84481F));
        k.cizgi(yol('M17 69q33 6 66 0'), const Color(0xFFF2AE5F), 3);
        k.daire(38, 77, 2.6, const Color(0xFFFFE9A8));
        k.daire(50, 78, 2.6, const Color(0xFFFFE9A8));
        k.daire(62, 77, 2.6, const Color(0xFFFFE9A8));
      });
    });
  });
  final p = Path()..moveTo(9, dalga(9));
  for (var i = 12; i <= 91; i += 4) {
    p.lineTo(i.toDouble(), dalga(i.toDouble()));
  }
  p
    ..lineTo(87, 93)
    ..lineTo(13, 93)
    ..close();
  k.doldur(p, Renk.deniz);
  k.cizgi(p, Renk.deniz, 3);
  k.ic(() => k.cizgi(yol('M24 90h10M44 91h14M68 90h8'), _bu(.6), 2));
}

void _robot(Kalem k, double t, double u) {
  final d = zarf(t, .04, .14, .84, .98), r = sin(t * 12 * pi) * d, r2 = sin(t * 24 * pi) * d;
  const c = Color(0xFF62CFE2), ck = Renk.deniz;
  k.kay(4 * r, 0, () {
    k.kutu(35, 74, 11, 18 - 2 * max(0, r), 4, Renk.murekkep);
    k.kutu(54, 74, 11, 18 + 2 * min(0, r), 4, Renk.murekkep);
    k.kay(-3 * r, 2.4 * r2.abs() + .5 * _s(u, 4), () {
      void kol(double x, double aci, Color renk) => k.don(aci, x, 57, () {
            k.hat(x, 57, x, 72, renk, 7);
            k.daire(x, 75, 5.4, Renk.gunes);
          });
      kol(28, .35 + .06 * _s(u, 4) + d * 1.5 + 1.1 * r, c);
      kol(72, -.35 - .06 * _s(u, 4) - d * 1.5 + 1.1 * r, ck);
      k.don(.07 * r, 50, 78, () {
        k.kutu(31, 49, 38, 30, 8, c);
        k.ic(() {
          k.doldur(yol('M58 49h3q8 0 8 8v14q0 8-8 8h-6q6-14 3-30z'), ck);
          k.kutu(38, 55, 17, 12, 3, Renk.murekkep);
          k.cizgi(yol('M41 61h3l2-3 3 6 2-3h2'), const Color(0xFF7CF29A), 1.6);
          k.daire(41, 72.5, 2.2, Renk.nar);
          k.daire(48, 72.5, 2.2, Renk.gunes);
        });
        k.kutu(44, 44, 12, 7, 2, Renk.murekkep);
      });
    });
    k.don(-.16 * r + .03 * _s(u, 4, .2), 50, 46, () {
      k.kay(-2 * r, 1.6 * r2.abs() + .8 * _s(u, 4, .1), () {
        k.hat(50, 18, 50, 11, Renk.murekkep, 3);
        k.daire(50, 9.5, 4.6, sin(2 * pi * (u * 12 + t * 8)) > .2 ? const Color(0xFFFF8A73) : Renk.nar);
        k.kutu(23, 26, 6, 12, 3, Renk.gunes);
        k.kutu(71, 26, 6, 12, 3, Renk.gunes);
        k.kutu(27, 17, 46, 29, 10, c);
        k.ic(() {
          k.doldur(yol('M62 17h1q10 0 10 10v9q0 10-10 10h-5q8-13 4-29z'), ck);
          k.kutu(32, 22, 36, 19, 7, Renk.murekkep);
          final b = _kirp(u);
          for (final x in [42.0, 58.0]) {
            d > .5 ? k.cizgi(yol('M-4 2q4-6 8 0', x, 30), const Color(0xFF7CF29A), 2.6) : k.oval(x, 29.5, 3.2, max(.6, 4 * (1 - b)), const Color(0xFF7CF29A));
          }
          k.cizgi(yol('M46 36q4 3 8 0'), const Color(0xFF7CF29A), 2);
        });
      });
    });
  });
  k.ic(() {
    for (var i = 0; i < 2; i++) {
      final v = ((t * 3 + i * .5) % 1);
      if (d > .3) {
        k.kay(i == 0 ? 10 : 88, 34 - 22 * v, () {
          final a = Renk.gece.withValues(alpha: sin(pi * v));
          k.oval(0, 0, 3.4, 2.6, a);
          k.hat(3, 0, 3, -10, a, 1.8);
          k.hat(3, -10, 7, -8, a, 2.2);
        });
      }
    }
  });
}

void _balik(Kalem k, double t, double u) {
  final h = tumsek(t, .14, .72), ez = tumsek(t, 0, .18) + .8 * tumsek(t, .7, .86), hiz = zarf(t, .05, .2, .8, .95);
  k.kay(1.5 * _s(u, 4) + 8 * sin(2 * pi * yum(t, .14, .8)), -30 * h + 1.5 * _s(u, 4, .25), () {
    k.don(-2 * pi * yum(t, .18, .7) + .04 * _s(u, 4), 50, 52, () {
      k.olcek(1 - .08 * ez, 1 + .07 * ez, 50, 52, () {
        final kuy = 1 - .16 * (1 + _s(u, 12)) - .3 * hiz * (1 + sin(t * 30 * pi)) * .5;
        k.olcek(kuy, 1, 28, 52, () {
          k.doldur(yol('M32 52C22 46 14 34 9 33c-5 0 0 12 1 19-1 7-6 19-1 19 5-1 13-13 23-19z'), Renk.nar);
          k.ic(() => k.cizgi(yol('M26 52H14M24 48l-9-7M24 56l-9 7'), Renk.narKoyu, 2.2));
        });
        k.doldur(yol('M38 38C40 22 58 20 68 26c-4 4-3 9 0 14z'), Renk.nar);
        k.doldur(yol('M44 68q4 12 16 13-2-6 2-13z'), Renk.narKoyu);
        k.doldur(yol('M24 52C32 34 48 30 60 31c18 2 31 13 31 22S78 73 60 74c-14 1-29-5-36-22z'), Renk.turuncu);
        k.ic(() {
          k.doldur(yol('M26 57c8 13 22 18 34 17 18-1 31-12 31-21 0-2 0-3-1-5-5 12-31 24-64 9z'), const Color(0xFFD96F17));
          k.doldur(yol('M40 36q7-3 11-4 7 21-1 42-5-1-10-3 7-18 0-35z'), const Color(0xFFFFF3CF));
          k.doldur(yol('M62 31q5 1 8 2-3 5-3 9-6-4-5-11z'), const Color(0xFFFFB25E));
          k.daire(76, 48, 6, _beyaz);
          final b = _kirp(u);
          k.oval(77.2, 48.4, 3.5, max(.5, 4.2 * (1 - b)), Renk.murekkep);
          k.daire(78.4, 46.8, 1.2, _beyaz);
          k.cizgi(yol('M82 60q4 0 6-4'), const Color(0xFF8E2231), 2.2);
          k.oval(70, 58, 3.2, 2.1, const Color(0xFFFF9C8B));
        });
        k.ic(() => k.don(.35 * _s(u, 8) + .6 * hiz * sin(t * 30 * pi), 58, 58, () => k.doldur(yol('M57 54q-10 2-13 12 10 2 16-6z'), Renk.nar)));
      });
    });
  });
  k.ic(() {
    for (var i = 0; i < 3; i++) {
      final v = (u * 3 + i / 3) % 1;
      k.cizgi(Path()..addOval(Rect.fromCircle(center: Offset(90 + 3 * sin(v * 8 + i), 40 - 34 * v), radius: (1.6 + i * .8) * sin(pi * v) + .1)), _mavi, 1.5);
    }
  });
}

void _kupa(Kalem k, double t, double u) {
  final h = tumsek(t, .12, .46) + .35 * tumsek(t, .5, .68), ez = tumsek(t, 0, .14) + tumsek(t, .44, .56) + .5 * tumsek(t, .66, .76);
  k.ic(() {
    const renk = [Renk.nar, Renk.deniz, Renk.yaprak, Renk.gece, Color(0xFFFF9C8B)];
    for (var i = 0; i < 12; i++) {
      final v = (t - .22 - (i % 3) * .05) / .6;
      if (v <= 0 || v >= 1) continue;
      final a = -pi / 2 + (i - 5.5) * .17;
      k.don(v * 9 + i, 50 + cos(a) * 66 * v, 18 - h * 12 + sin(a) * 105 * v + 96 * v * v, () => k.kutu(48 + cos(a) * 66 * v, 15 - h * 12 + sin(a) * 105 * v + 96 * v * v, 4, 6, 1.4, renk[i % 5].withValues(alpha: 1 - v * v * v)));
    }
  });
  k.kay(0, -13 * h, () {
    k.don(.03 * _s(u, 4) + .1 * sin(t * 10 * pi) * zarf(t, .12, .2, .7, .9), 50, 90, () {
      k.olcek(1 + .08 * ez, 1 - .1 * ez, 50, 90, () {
        k.cizgi(yol('M29 25H17q-1 20 17 25'), _altinKoyu, 6);
        k.cizgi(yol('M71 25h12q1 20-17 25'), const Color(0xFFC98A00), 6);
        k.kutu(45, 56, 10, 20, 2, _altinKoyu);
        k.doldur(yol('M27 16h46q2 0 2 3-1 41-25 43Q26 60 25 19q0-3 2-3z'), Renk.gunes);
        k.ic(() {
          k.doldur(yol('M62 16h11q2 0 2 3-1 41-25 43-4 0-7-2 19-8 19-44z'), _altinKoyu);
          k.cizgi(yol('M32 23q0 14 6 23'), _bu(.75), 3.6);
        });
        k.kutu(23, 13, 54, 7, 3.5, const Color(0xFFFFDD6E));
        k.ic(() {
          final d = cos(2 * pi * 2 * yum(t, .1, .85) + .25 * _s(u, 4));
          k.olcek(d.abs() < .05 ? .05 : d, 1, 50, 38, () => k.doldur(yol('M50 26l3.500 7.700 8.400 1-6.200 5.700 1.700 8.300-7.400-4.200-7.400 4.200 1.700-8.300-6.200-5.700 8.400-1z'), _beyaz));
        });
        k.kutu(37, 72, 26, 7, 3, Renk.gece);
        k.kutu(30, 78, 40, 13, 4, Renk.gece);
        k.ic(() {
          k.doldur(yol('M58 78h8q4 0 4 4v5q0 4-4 4h-9q3-7 1-13z'), const Color(0xFF43339E));
          k.kutu(38, 82, 18, 5, 2.5, const Color(0xFFFFE9A8));
        });
      });
    });
  });
  k.ic(() {
    for (final (x, y, f) in const [(20.0, 12.0, 0.0), (84.0, 52.0, .5)]) {
      final b = max(0.0, _s(u, 5, f)) * 5;
      if (b > .3) k.doldur(Path()..moveTo(x, y - b)..quadraticBezierTo(x, y, x + b, y)..quadraticBezierTo(x, y, x, y + b)..quadraticBezierTo(x, y, x - b, y)..quadraticBezierTo(x, y, x, y - b), _pembe);
    }
  });
}
