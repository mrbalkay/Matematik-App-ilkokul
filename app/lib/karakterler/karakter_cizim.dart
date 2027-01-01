// Kuklanın çizimi. Onaylanan Mırnav çiziminin ölçüleri (uret.py, 200 x 230) korunur; dört tür aynı iskeleti kullanır.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/tema.dart';
import 'karakter.dart';
import 'karakter_kiyafet.dart';
import 'karakter_kukla.dart';
import 'karakter_poz.dart';
import 'kopek_renk.dart';

final _dolgu = Paint(), _cizgi = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Paint dolgu(Color c) => _dolgu..color = c;
Paint cizgi(Color c, double en, {StrokeCap uc = StrokeCap.round}) => _cizgi
  ..color = c
  ..strokeWidth = en
  ..strokeCap = uc;

const _murekkep = Renk.murekkep;

/// Düz renkli çizimlerin üstüne binen gölge düzlemi
const _golgeOrtu = Color(0x241C2B5A);

/// Bir türün renkleri ve hiç değişmeyen yolları
class _Gorunum {
  _Gorunum({
    required this.kurk,
    required this.kol,
    required this.kolSag,
    required this.ayak,
    required this.ayakSag,
    required this.solGoz,
    required this.sagGoz,
    required this.gozKapagi,
    required this.kas,
    required this.yuz,
    required this.govde,
    required this.bas,
    Path? golgeAlani,
    this.ortu = _golgeOrtu,
    this.gozY = 88,
    this.gozAra = 32,
    this.yanakY = 112,
    this.yanakAra = 54,
    this.sapkaDy = 0,
    this.sapkaOlcek = 1,
  })  : basGolge = golgeAlani == null ? _golge(bas, const Offset(-24, -5)) : Path.combine(PathOperation.intersect, bas, golgeAlani),
        govdeGolge = _golge(govde, const Offset(-28, -2));

  final Color kurk, kol, kolSag, ayak, ayakSag, solGoz, sagGoz, gozKapagi, kas;

  /// Gözün altındaki yüz rengi: gülünce alt kapak bu renkle kapanır
  final Color yuz;

  /// Gölge düzlemi: türün rengini kirletmeden koyultur
  final Color ortu;
  final Path govde, govdeGolge, bas, basGolge;
  final double gozY, gozAra, yanakY, yanakAra, sapkaDy, sapkaOlcek;

  static Path _golge(Path p, Offset kay) => Path.combine(PathOperation.difference, p, p.shift(kay));
}

final _gorunumler = <KarakterTuru, _Gorunum>{
  KarakterTuru.kedi: _Gorunum(
    kurk: Colors.white,
    kol: Colors.white,
    kolSag: const Color(0xFFE6EFF7),
    ayak: Colors.white,
    ayakSag: const Color(0xFFEDF4FA),
    solGoz: const Color(0xFF2A9FE8),
    sagGoz: const Color(0xFFF0A21C),
    gozKapagi: const Color(0xFFDCE7F2),
    kas: const Color(0xFFC96815),
    yuz: Colors.white,
    govde: Path()
      ..moveTo(52, 204)
      ..relativeQuadraticBezierTo(-6, -66, 48, -68)
      ..relativeQuadraticBezierTo(54, 2, 48, 68)
      ..relativeQuadraticBezierTo(-48, 8, -96, 0)
      ..close(),
    bas: Path()
      ..moveTo(100, 26)
      ..cubicTo(148, 26, 174, 52, 174, 88)
      ..cubicTo(174, 126, 142, 146, 100, 146)
      ..cubicTo(58, 146, 26, 126, 26, 88)
      ..cubicTo(26, 52, 52, 26, 100, 26)
      ..close(),
    // İç kenarı onaylanan çizimden; dış kenarı başın kendi kenarıdır
    golgeAlani: Path()
      ..moveTo(146, 38)
      ..lineTo(150, 20)
      ..lineTo(210, 20)
      ..lineTo(210, 170)
      ..lineTo(72, 170)
      ..lineTo(72, 143)
      ..relativeCubicTo(62, -2, 92, -46, 74, -105)
      ..close(),
  ),
  KarakterTuru.kopek: _Gorunum(
    kurk: KopekRenk.kurk,
    kol: KopekRenk.kurk,
    kolSag: KopekRenk.golge,
    ayak: KopekRenk.krem,
    ayakSag: const Color(0xFFF6E3C2),
    solGoz: KopekRenk.goz,
    sagGoz: KopekRenk.goz,
    gozKapagi: const Color(0xFFE3B36F),
    kas: const Color(0xFF6B4A3A),
    ortu: const Color(0x2E9A5510),
    yuz: KopekRenk.kurk,
    govde: Path()
      ..moveTo(48, 204)
      ..cubicTo(44, 158, 60, 134, 100, 134)
      ..cubicTo(140, 134, 156, 158, 152, 204)
      ..quadraticBezierTo(100, 212, 48, 204)
      ..close(),
    bas: Path()
      ..moveTo(100, 28)
      ..cubicTo(140, 28, 165, 48, 169, 82)
      ..cubicTo(174, 124, 142, 148, 100, 148)
      ..cubicTo(58, 148, 26, 124, 31, 82)
      ..cubicTo(35, 48, 60, 28, 100, 28)
      ..close(),
    gozY: 84,
    gozAra: 33,
    yanakY: 109,
    yanakAra: 52,
  ),
  KarakterTuru.tavsan: _Gorunum(
    kurk: const Color(0xFFFFEDEA),
    kol: const Color(0xFFFFEDEA),
    kolSag: const Color(0xFFF8DADF),
    ayak: const Color(0xFFFFF7F5),
    ayakSag: const Color(0xFFF7E1E3),
    solGoz: const Color(0xFF7C5BDB),
    sagGoz: const Color(0xFF7C5BDB),
    gozKapagi: const Color(0xFFF4CCD3),
    kas: const Color(0xFFC77F92),
    ortu: const Color(0x29C0487A),
    yuz: const Color(0xFFFFEDEA),
    govde: Path()
      ..moveTo(54, 204)
      ..cubicTo(46, 166, 64, 138, 100, 138)
      ..cubicTo(136, 138, 154, 166, 146, 204)
      ..quadraticBezierTo(100, 212, 54, 204)
      ..close(),
    bas: Path()
      ..moveTo(100, 40)
      ..cubicTo(138, 40, 160, 62, 164, 94)
      ..cubicTo(169, 130, 138, 148, 100, 148)
      ..cubicTo(62, 148, 31, 130, 36, 94)
      ..cubicTo(40, 62, 62, 40, 100, 40)
      ..close(),
    gozY: 92,
    gozAra: 31,
    yanakY: 117,
    yanakAra: 49,
    sapkaDy: 13,
    sapkaOlcek: .9,
  ),
  KarakterTuru.penguen: _Gorunum(
    kurk: const Color(0xFF3C52A3),
    kol: const Color(0xFF3C52A3),
    kolSag: const Color(0xFF2F4288),
    ayak: const Color(0xFFFF9F2E),
    ayakSag: const Color(0xFFEF8A1C),
    solGoz: const Color(0xFF17A9C4),
    sagGoz: const Color(0xFF17A9C4),
    gozKapagi: const Color(0xFFD3E2F0),
    kas: const Color(0xFF2F4288),
    yuz: Colors.white,
    govde: Path()
      ..moveTo(46, 200)
      ..cubicTo(36, 152, 58, 126, 100, 126)
      ..cubicTo(142, 126, 164, 152, 154, 200)
      ..cubicTo(140, 212, 60, 212, 46, 200)
      ..close(),
    bas: Path()
      ..moveTo(100, 28)
      ..cubicTo(142, 28, 166, 54, 166, 90)
      ..cubicTo(166, 126, 138, 148, 100, 148)
      ..cubicTo(62, 148, 34, 126, 34, 90)
      ..cubicTo(34, 54, 58, 28, 100, 28)
      ..close(),
    gozY: 88,
    gozAra: 27,
    yanakY: 113,
    yanakAra: 44,
    sapkaDy: 2,
    sapkaOlcek: .93,
  ),
};

final _kediAlin = Path()
  ..moveTo(82, 27)
  ..relativeQuadraticBezierTo(-4, 24, -28, 30)
  ..relativeQuadraticBezierTo(-12, 2, -19, -1)
  ..relativeQuadraticBezierTo(12, -24, 47, -29)
  ..close()
  ..moveTo(118, 27)
  ..relativeQuadraticBezierTo(4, 24, 28, 30)
  ..relativeQuadraticBezierTo(12, 2, 19, -1)
  ..relativeQuadraticBezierTo(-12, -24, -47, -29)
  ..close();

/// Kangalın kara ağzı
final _kopekMaske = Path()
  ..moveTo(100, 76)
  ..cubicTo(112, 76, 115, 90, 122, 98)
  ..cubicTo(139, 102, 147, 114, 143, 126)
  ..cubicTo(137, 142, 119, 148, 100, 148)
  ..cubicTo(81, 148, 63, 142, 57, 126)
  ..cubicTo(53, 114, 61, 102, 78, 98)
  ..cubicTo(85, 90, 88, 76, 100, 76)
  ..close();

final _kopekGogus = Path()
  ..moveTo(100, 136)
  ..cubicTo(126, 136, 130, 160, 122, 178)
  ..quadraticBezierTo(112, 196, 98, 196)
  ..quadraticBezierTo(82, 196, 74, 178)
  ..cubicTo(68, 160, 74, 136, 100, 136)
  ..close();

final _kopekKulak = Path()
  ..moveTo(10, -8)
  ..cubicTo(20, 0, 16, 26, 8, 44)
  ..cubicTo(2, 60, -14, 66, -24, 56)
  ..cubicTo(-34, 44, -28, 14, -18, 0)
  ..cubicTo(-10, -12, 2, -14, 10, -8)
  ..close();
final _kopekKulakGolge = Path.combine(PathOperation.difference, _kopekKulak, _kopekKulak.shift(const Offset(-9, -5)));

final _tavsanPerci = Path()
  ..moveTo(78, 45)
  ..cubicTo(74, 32, 90, 28, 94, 36)
  ..cubicTo(96, 24, 114, 24, 113, 37)
  ..cubicTo(124, 32, 130, 42, 122, 48)
  ..cubicTo(116, 60, 106, 56, 104, 52)
  ..cubicTo(98, 62, 86, 58, 86, 51)
  ..cubicTo(82, 52, 79, 49, 78, 45)
  ..close();

final _penguenYuz = Path.combine(
  PathOperation.union,
  Path.combine(PathOperation.union, Path()..addOval(const Rect.fromLTRB(44, 58, 104, 126)), Path()..addOval(const Rect.fromLTRB(96, 58, 156, 126))),
  Path()..addOval(const Rect.fromLTRB(50, 88, 150, 145)),
);
final _penguenGobek = Path()
  ..moveTo(98, 138)
  ..cubicTo(130, 138, 142, 164, 136, 190)
  ..cubicTo(130, 206, 66, 206, 60, 190)
  ..cubicTo(54, 164, 66, 138, 98, 138)
  ..close();
final _penguenTepe = Path()
  ..moveTo(90, 32)
  ..quadraticBezierTo(82, 20, 88, 10)
  ..quadraticBezierTo(96, 14, 99, 20)
  ..quadraticBezierTo(102, 8, 112, 8)
  ..quadraticBezierTo(116, 20, 108, 32)
  ..close();

final _kalp = Path()
  ..moveTo(0, .9)
  ..cubicTo(-1.5, -.1, -1.05, -1.05, -.48, -.95)
  ..cubicTo(-.2, -.9, 0, -.65, 0, -.5)
  ..cubicTo(0, -.65, .2, -.9, .48, -.95)
  ..cubicTo(1.05, -1.05, 1.5, -.1, 0, .9)
  ..close();

Path _yildizKur() {
  final y = Path();
  for (var i = 0; i < 10; i++) {
    final d = i.isEven ? 1.0 : .5, a = i * pi / 5;
    i == 0 ? y.moveTo(0, -1) : y.lineTo(d * sin(a), -d * cos(a));
  }
  return y..close();
}

final _yildiz = _yildizKur();
final _zHarfi = Path()
  ..moveTo(-.6, -.7)
  ..lineTo(.6, -.7)
  ..lineTo(-.6, .7)
  ..lineTo(.6, .7);

class KarakterCizer extends CustomPainter {
  KarakterCizer(this.k) : super(repaint: k);
  final Kukla k;

  @override
  bool shouldRepaint(KarakterCizer oldDelegate) => oldDelegate.k != k;

  @override
  bool shouldRebuildSemantics(KarakterCizer oldDelegate) => false;

  @override
  void paint(Canvas c, Size size) {
    final o = size.width / 200;
    c
      ..save()
      ..scale(o)
      ..translate(0, 8);
    _Cizim(c, k, o).ciz();
    c.restore();
  }
}

/// Tek karelik çizim
class _Cizim {
  _Cizim(this.c, this.k, this.olcek)
      : p = k.p,
        g = _gorunumler[k.tur]!,
        ufak = olcek < .3;
  final Canvas c;
  final Kukla k;
  final double olcek;
  final Poz p;
  final _Gorunum g;

  /// Küçük boyda ince ayrıntılar atlanır
  final bool ufak;

  KarakterTuru get tur => k.tur;
  bool get kedi => tur == KarakterTuru.kedi;
  bool get kopek => tur == KarakterTuru.kopek;
  bool get tavsan => tur == KarakterTuru.tavsan;
  bool get penguen => tur == KarakterTuru.penguen;
  bool get uzay => k.kiyafet == Kiyafet.astronot;
  bool get sapkali => const {Kiyafet.kasif, Kiyafet.konduktor, Kiyafet.asci}.contains(k.kiyafet);

  /// Tavşanın kulakları kâşif şapkasının deliğinden, diğer şapkaların arkasından çıkar
  bool get delikli => k.kiyafet == Kiyafet.kasif;

  /// Çizgi kalınlığı: ekranda en az [px] piksel
  double en(double v, [double px = 1.5]) => max(v, px / olcek);

  void ciz() {
    // Yerdeki gölge: zıplayınca küçülür, yerde kalır
    final yuk = (-p[K.y] / 60).clamp(0.0, .55);
    c.drawOval(Rect.fromCenter(center: Offset(100 + p[K.x], 208), width: 124 * (1 - yuk), height: 18 * (1 - yuk)), dolgu(const Color(0x291C2B5A)));

    c.save();
    c.translate(100 + p[K.x], 208 + p[K.y]);
    c.rotate(p[K.egim]);
    final sy = (1 + p[K.esne]).clamp(.6, 1.35);
    c.scale(1 / sqrt(sy), sy);
    c.translate(-100, -208);
    if (p[K.takla] != 0) {
      c.translate(100, 118);
      c.rotate(p[K.takla]);
      c.translate(-100, -118);
    }

    c.save();
    _dondur(100, 204, p[K.govde]);
    _kuyruk();
    c.restore();
    _bacaklar();
    c.save();
    _dondur(100, 204, p[K.govde]);
    c.translate(0, 204);
    c.scale(1, 1 + p[K.nefes]);
    c.translate(0, -204);
    _govde();
    c.restore();
    _ayaklar();

    c.save();
    _dondur(100, 204, p[K.govde]);
    if (p[K.onL] < .5) _kol(true);
    if (p[K.onR] < .5) _kol(false);
    if (uzay) uzayYakasi(c);

    c.save();
    c.translate(p[K.basX], p[K.basY]);
    _dondur(100, 142, p[K.basAci]);
    _basGrubu();
    c.restore();
    if (k.kiyafet == Kiyafet.atki) atkiCiz(c, k.atki, genis: penguen ? 1.1 : (tavsan ? .97 : 1), ayrinti: !ufak);

    if (p[K.onL] >= .5) _kol(true);
    if (p[K.onR] >= .5) _kol(false);
    c.restore();
    c.restore();

    if (p[K.sersem] > .05) _sersemYildizlari();
    _dusunceNoktalari();
    _parcaciklar();
  }

  void _dondur(double x, double y, double aci) {
    c.translate(x, y);
    c.rotate(aci);
    c.translate(-x, -y);
  }

  // ---------------------------------------------------------------- gövde

  void _kuyruk() {
    if (k.yatakta) return;
    switch (tur) {
      case KarakterTuru.kedi:
        _egriKuyruk(const Offset(136, 196), .05, 128, -3.55, 20, const Color(0xFFF08A2C), halka: const Color(0xFFC96815));
      case KarakterTuru.kopek:
        // Sırta kıvrılan kangal kuyruğu
        _egriKuyruk(const Offset(138, 190), -.1, 146, -5.1, 19, const Color(0xFFE9BA78), uc: KopekRenk.krem);
      case KarakterTuru.tavsan:
        final m = Offset(149 + 5 * k.kuyOrta, 190 - 6 * k.kuyOrta.abs());
        c
          ..drawCircle(m, 16, dolgu(const Color(0xFFF4DADD)))
          ..drawCircle(m + const Offset(-3, -3), 13, dolgu(const Color(0xFFFFF7F5)));
      case KarakterTuru.penguen:
        c.save();
        _dondur(142, 198, p[K.kuy] * .8);
        c.drawPath(_penguenKuyruk, dolgu(g.kolSag));
        c.restore();
    }
  }

  static final _penguenKuyruk = Path()
    ..moveTo(132, 188)
    ..quadraticBezierTo(152, 194, 170, 204)
    ..quadraticBezierTo(152, 210, 132, 206)
    ..close();

  static const _kuyrukAdim = 14;
  static final _kx = List<double>.filled(_kuyrukAdim + 1, 0), _ky = List<double>.filled(_kuyrukAdim + 1, 0);

  /// Çok parçalı kuyruk: kökün sallanması ortaya, oradan uca gecikerek geçer
  void _egriKuyruk(Offset kok, double yon, double boy, double donus, double kalin, Color renk, {Color? halka, Color? uc}) {
    final ad = boy / _kuyrukAdim;
    var x = kok.dx, y = kok.dy;
    _kx[0] = x;
    _ky[0] = y;
    for (var i = 0; i < _kuyrukAdim; i++) {
      final s = (i + .5) / _kuyrukAdim;
      final sal = s < .5 ? p[K.kuy] + (k.kuyOrta - p[K.kuy]) * s * 2 : k.kuyOrta + (k.kuyUc - k.kuyOrta) * (s - .5) * 2;
      final a = yon + donus * (1 + p[K.kivrim] * .5) * yumusat(-.05, 1.12, s) + sal * (.55 + 1.1 * s);
      x += cos(a) * ad;
      y += sin(a) * ad;
      _kx[i + 1] = x;
      _ky[i + 1] = y;
    }
    final yol = _kuyrukYolu(0, _kuyrukAdim);
    c.drawPath(yol, cizgi(renk, kalin));
    if (halka != null) {
      c.drawPath(_kuyrukYolu(7, 9), cizgi(halka, kalin, uc: StrokeCap.butt));
      c.drawPath(_kuyrukYolu(11, 13), cizgi(halka, kalin, uc: StrokeCap.butt));
    }
    if (uc != null) c.drawPath(_kuyrukYolu(12, _kuyrukAdim), cizgi(uc, kalin));
  }

  Path _kuyrukYolu(int a, int b) {
    final y = Path()..moveTo(_kx[a], _ky[a]);
    for (var i = a + 1; i < b; i++) {
      y.quadraticBezierTo(_kx[i], _ky[i], (_kx[i] + _kx[i + 1]) / 2, (_ky[i] + _ky[i + 1]) / 2);
    }
    return y..lineTo(_kx[b], _ky[b]);
  }

  Color get _kumas => const Color(0xFFFF9A3D);
  Color get _kumasGolge => const Color(0xFFE2761B);

  void _bacaklar() {
    // Ayak gövdeden uzaklaşınca arada bacak görünür
    for (final (sol, x) in [(true, 76.0), (false, 124.0)]) {
      final dx = p[sol ? K.ayLx : K.ayRx], dy = p[sol ? K.ayLy : K.ayRy];
      if (dy < 1.5) continue;
      c.drawLine(Offset(x, 194), Offset(x + dx, 200 + dy), cizgi(uzay ? (sol ? _kumas : _kumasGolge) : (penguen ? g.ayakSag : (sol ? g.kol : g.kolSag)), penguen ? 12 : 26));
    }
  }

  void _govde() {
    if (uzay) {
      c
        ..drawPath(g.govde, dolgu(_kumas))
        ..drawPath(g.govdeGolge, dolgu(_kumasGolge));
      uzayGogsu(c, ayrinti: !ufak);
      return;
    }
    c.drawPath(g.govde, dolgu(g.kurk));
    if (kedi) {
      c.drawPath(_kediGovdeGolge, dolgu(Renk.golge));
      return;
    }
    if (kopek) c.drawPath(_kopekGogus, dolgu(KopekRenk.krem));
    if (penguen) c.drawPath(_penguenGobek, dolgu(Colors.white));
    if (tavsan) c.drawOval(const Rect.fromLTRB(70, 152, 126, 202), dolgu(const Color(0xFFFFF9F7)));
    c.drawPath(g.govdeGolge, dolgu(g.ortu));
  }

  static final _kediGovdeGolge = Path()
    ..moveTo(118, 139)
    ..relativeQuadraticBezierTo(34, 10, 30, 65)
    ..relativeQuadraticBezierTo(-14, 3, -32, 4)
    ..relativeQuadraticBezierTo(16, -34, 2, -69)
    ..close();

  void _ayaklar() {
    for (final sol in const [true, false]) {
      final m = Offset((sol ? 76 : 124) + p[sol ? K.ayLx : K.ayRx], 203 + p[sol ? K.ayLy : K.ayRy]);
      final renk = dolgu(uzay && penguen ? (sol ? Colors.white : const Color(0xFFEDF4FA)) : (sol ? g.ayak : g.ayakSag));
      if (penguen) {
        c
          ..drawOval(Rect.fromCenter(center: m, width: 42, height: 15), renk)
          ..drawCircle(m + const Offset(-13, 3), 6.5, renk)
          ..drawCircle(m + const Offset(0, 4.5), 6.5, renk)
          ..drawCircle(m + const Offset(13, 3), 6.5, renk);
      } else {
        final w = tavsan ? 42.0 : 36.0;
        c.drawOval(Rect.fromCenter(center: m, width: w, height: 20), renk);
        if (!ufak) {
          final b = cizgi(sol ? g.kolSag : Color.lerp(g.kolSag, _murekkep, .1)!, 2.2);
          c
            ..drawLine(m + const Offset(-5, 4), m + const Offset(-5, 8), b)
            ..drawLine(m + const Offset(5, 4), m + const Offset(5, 8), b);
        }
      }
    }
  }

  void _kol(bool sol) {
    final yon = sol ? -1.0 : 1.0;
    final omuz = Offset(100 + yon * (penguen ? 46 : 36), penguen ? 150 : 158);
    var el = Offset(p[sol ? K.elLx : K.elRx], p[sol ? K.elLy : K.elRy]);
    final on = p[sol ? K.onL : K.onR];
    if (uzay && on < .5) {
      // El camın içinden geçmez, dışından dolanır
      final f = el - const Offset(100, 84), d = f.distance;
      if (d < 99) el = const Offset(100, 84) + f * (99 / max(d, 1));
    }
    final ara = el - omuz, d = max(ara.distance, .01);
    final kalkis = ((192 - el.dy) / 44).clamp(.12, 1.0);
    final bukum = (4 + .5 * sqrt(max(0, 66 * 66 - d * d))) * kalkis;
    // Dirsek hep dışa ve aşağı bükülür; yön değişirken sıfırdan geçer, atlamaz
    final dik = Offset(-ara.dy, ara.dx) / d, yone = ((dik.dx * yon * .8 + dik.dy * .6) * 1.7).clamp(-1.0, 1.0);
    final dirsek = omuz + ara / 2 + dik * (bukum * yone * (penguen ? .6 - .25 * kalkis : 1));
    final renk = uzay ? (sol ? const Color(0xFFFFAB57) : const Color(0xFFF08A2C)) : (sol ? g.kol : g.kolSag);

    if (penguen) {
      // Kanat: omuzda geniş, uçta ince
      final u1 = (dirsek - omuz) / max((dirsek - omuz).distance, .01), u2 = (el - dirsek) / max((el - dirsek).distance, .01);
      final n1 = Offset(-u1.dy, u1.dx), n2 = Offset(-u2.dy, u2.dx), nm = (n1 + n2) / 2;
      final a1 = omuz + n1 * 10 - u1 * 4, b1 = omuz - n1 * 10 - u1 * 4, a2 = el + n2 * 7, b2 = el - n2 * 7, uc = el + u2 * 14;
      final ua = dirsek + nm * 14, ub = dirsek - nm * 14;
      final yol = Path()
        ..moveTo(a1.dx, a1.dy)
        ..quadraticBezierTo(ua.dx, ua.dy, a2.dx, a2.dy)
        ..quadraticBezierTo(uc.dx, uc.dy, b2.dx, b2.dy)
        ..quadraticBezierTo(ub.dx, ub.dy, b1.dx, b1.dy)
        ..quadraticBezierTo(omuz.dx - u1.dx * 14, omuz.dy - u1.dy * 14, a1.dx, a1.dy)
        ..close();
      if (on >= .5) c.drawPath(yol.shift(const Offset(1, 3)), dolgu(const Color(0x331C2B5A)));
      c.drawPath(yol, dolgu(renk));
      if (uzay) c.drawCircle(el, 9, dolgu(sol ? g.kol : g.kolSag));
      return;
    }
    final yol = Path()
      ..moveTo(omuz.dx, omuz.dy)
      ..quadraticBezierTo(dirsek.dx, dirsek.dy, el.dx, el.dy);
    // Alttaki ince gölge kolun uç yarısını gövdeden ayırır
    final o1 = Offset.lerp(Offset.lerp(omuz, dirsek, .5), Offset.lerp(dirsek, el, .5), .5)!, o2 = Offset.lerp(dirsek, el, .5)!;
    final ucYol = Path()
      ..moveTo(o1.dx, o1.dy)
      ..quadraticBezierTo(o2.dx, o2.dy, el.dx, el.dy);
    final gk = uzay ? _kumasGolge : Color.lerp(g.kolSag, _murekkep, sol ? .07 : .12)!;
    c.drawPath(ucYol.shift(const Offset(1, 2.6)), cizgi(gk, on >= .5 ? 23 : 21));
    c.drawPath(yol, cizgi(renk, 22));
    final avuc = p[sol ? K.avucL : K.avucR];
    final pati = sol ? g.ayak : g.ayakSag;
    final r = 11 + 3.2 * avuc.clamp(0, 1.5);
    if (uzay || kopek || avuc > .05 || on >= .5) c.drawCircle(el, max(r, on >= .5 ? 12.5 : 0), dolgu(pati));
    if (on >= .5 && avuc < .1 && !ufak) {
      final b = cizgi(gk, 2.2), u = (el - dirsek) / max((el - dirsek).distance, .01), n = Offset(-u.dy, u.dx);
      c
        ..drawLine(el + u * 5 + n * 3.6, el + u * 9.5 + n * 3.6, b)
        ..drawLine(el + u * 5 - n * 3.6, el + u * 9.5 - n * 3.6, b);
    }
    if (avuc > .15 && !ufak) {
      final a = min(1.0, avuc), pembe = dolgu(const Color(0xFFFF9F92));
      c.drawOval(Rect.fromCenter(center: el + const Offset(0, 3.5), width: 11 * a, height: 8.5 * a), pembe);
      for (var i = -1; i <= 1; i++) {
        c.drawCircle(el + Offset(i * 6.2 * a, i == 0 ? -7 * a : -4.6 * a), 2.7 * a, pembe);
      }
    }
  }

  // ---------------------------------------------------------------- baş

  void _basGrubu() {
    final dx = p[K.donX], dy = p[K.donY];
    if (tavsan && !delikli) _tavsanKulaklari();
    if (kedi) _kediKulaklari(dx, dy);
    if (penguen && !sapkali && !uzay && k.kiyafet != Kiyafet.kral) {
      c.save();
      _dondur(100, 32, k.kulUcL * .5 - k.kulUcR * .3);
      c.drawPath(_penguenTepe, dolgu(g.kurk));
      c.restore();
    }
    c.drawPath(g.bas, dolgu(g.kurk));

    if (penguen) {
      c.save();
      c.translate(dx * 4, dy * 3);
      c.drawPath(_penguenYuz, dolgu(Colors.white));
      c.restore();
    }
    if (kopek) {
      c.save();
      c.translate(dx * 5, dy * 3 + 1);
      c.drawPath(_kopekMaske, dolgu(KopekRenk.maske));
      c.restore();
    }
    c.drawPath(g.basGolge, dolgu(kedi ? Renk.golge : g.ortu));
    if (kedi) {
      c.save();
      c.translate(dx * 2, 0);
      c.drawPath(_kediAlin, dolgu(const Color(0xFFF08A2C)));
      c.drawPath(_kediAlin, cizgi(const Color(0xFFF08A2C), 4.4));
      c.restore();
    }
    if (tavsan && !sapkali) {
      c.save();
      c.translate(dx * 3, -1 + dy);
      c.drawPath(_tavsanPerci.shift(const Offset(1, 3)), dolgu(const Color(0xFFF0D0D4)));
      c.drawPath(_tavsanPerci, dolgu(Colors.white));
      c.restore();
    }
    if (kopek) _kopekKulaklari(dx, dy);

    c.save();
    c.translate(dx * 6, dy * 4.5);
    _yanaklar();
    _gozler();
    _agizBurun();
    c.restore();

    final sapka = k.kiyafet;
    if (sapkali || sapka == Kiyafet.kral) {
      c.save();
      c.translate(100 + dx * 2, 46 + g.sapkaDy + k.sapka);
      c.rotate(k.sapka * .006);
      c.scale(g.sapkaOlcek);
      c.translate(-100, -46);
      sapkaCiz(c, sapka, ayrinti: !ufak);
      c.restore();
      if (tavsan && delikli) {
        // Kulaklar şapkadaki deliklerden çıkar
        _tavsanKulaklari(delik: true);
      }
    }
    if (uzay) {
      camBaslik(c);
      if (tavsan) {
        // Uzun kulaklar cama sığmaz: tepesindeki halkalardan dışarı çıkar
        c.save();
        c.clipPath(_camDisi);
        _tavsanKulaklari();
        c.restore();
        _tavsanKulaklari(halka: true);
      }
    }
  }

  static final _camDisi = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(const Rect.fromLTRB(-100, -150, 300, 300))
    ..addOval(Rect.fromCircle(center: camM, radius: camR - 5));

  void _kediKulaklari(double dx, double dy) {
    for (final sol in const [true, false]) {
      c.save();
      if (!sol) {
        c.translate(200, 0);
        c.scale(-1, 1);
      }
      final a = sol ? p[K.kulL] : -p[K.kulR], uc = (sol ? k.kulUcL : -k.kulUcR) * 9 - (sol ? dx : -dx) * 2.5;
      if (uzay) {
        c.translate(64, 52);
        c.scale(.72);
        c.translate(-64, -52);
      }
      _dondur(60, 54, a);
      final yol = Path()
        ..moveTo(30, 74)
        ..quadraticBezierTo(34, 42, 38 + uc, 14)
        ..relativeQuadraticBezierTo(2, -8, 10, -4)
        ..quadraticBezierTo(66 + uc * .4, 22, 82, 34)
        ..close();
      c.drawPath(yol, dolgu(const Color(0xFFF08A2C)));
      c.drawPath(
        Path()
          ..moveTo(47, 48)
          ..lineTo(48 + uc * .7, 26)
          ..lineTo(65 + uc * .3, 40)
          ..close(),
        dolgu(const Color(0xFFFFB8A8)),
      );
      c.restore();
    }
  }

  void _kopekKulaklari(double dx, double dy) {
    for (final sol in const [true, false]) {
      c.save();
      if (!sol) {
        c.translate(200, 0);
        c.scale(-1, 1);
      }
      final yan = sol ? dx : -dx;
      c.translate(38 + yan * 2.5, 50 - dy * 1.5);
      // Dışa savrulur, gözün önüne düşmez
      var uc = sol ? k.kulUcL : -k.kulUcR, kok = sol ? p[K.kulL] : -p[K.kulR];
      if (uc < 0) uc *= .25;
      if (kok < 0) kok *= .35;
      c.rotate((uzay ? .04 : .2) + kok * .7 + min(uc, .7) * .7);
      if (uzay) {
        c.translate(5, 0);
        c.scale(.74);
      }
      // Ucu köke göre gecikir: eğme ile yumuşak bükülme
      c.skew(-uc * .3, 0);
      c.drawPath(_kopekKulak, dolgu(KopekRenk.kulak));
      c.drawPath(_kopekKulakGolge, dolgu(KopekRenk.kulakAcik));
      c.restore();
    }
  }

  void _tavsanKulaklari({bool delik = false, bool halka = false}) {
    for (final sol in const [true, false]) {
      final yan = sol ? -1.0 : 1.0;
      var uc = sol ? k.kulUcL : k.kulUcR;
      // İçe doğru az, dışa doğru çok savrulur: kulaklar birbirine girmez
      if (uc * yan < 0) uc *= .35;
      final aci = p[sol ? K.kulL : K.kulR];
      final kok = delik ? Offset(100 + yan * 18 + p[K.donX] * 2, 41 + k.sapka) : Offset(100 + yan * 22, switch (k.kiyafet) { Kiyafet.asci => 34, Kiyafet.astronot => 46, _ => 56 });
      // Sol kulak dik, sağ kulağın ucu düşük
      final a = -pi / 2 + yan * .16 + aci + uc * .25;
      final b = a + (sol ? -.1 : 1.15) + uc * 1.5;
      const l1 = 33.0, l2 = 30.0;
      if (halka) {
        // Kulağın camı deldiği yer
        final u = Offset(cos(a), sin(a)), f = kok - camM, e = f.dx * u.dx + f.dy * u.dy;
        final m = kok + u * (sqrt(max(0, e * e - f.distanceSquared + camR * camR)) - e), yon = (m - camM).direction;
        c.drawArc(Rect.fromCircle(center: camM, radius: camR), yon - .19, .38, false, cizgi(const Color(0xFFD4E3F0), 11));
        continue;
      }
      if (delik) c.drawOval(Rect.fromCenter(center: kok, width: 31, height: 13), dolgu(const Color(0x731C2B5A)));
      final orta = kok + Offset(cos(a), sin(a)) * l1, son = orta + Offset(cos(b), sin(b)) * l2;
      final yol = Path()
        ..moveTo(kok.dx, kok.dy)
        ..quadraticBezierTo(orta.dx, orta.dy, son.dx, son.dy);
      c.drawPath(yol, cizgi(sol ? g.kurk : const Color(0xFFF9DDE1), 25, uc: delik ? StrokeCap.butt : StrokeCap.round));
      if (delik) c.drawCircle(son, 12.5, dolgu(sol ? g.kurk : const Color(0xFFF9DDE1)));
      final bas = Offset.lerp(kok, orta, .45)!, bit = Offset.lerp(orta, son, .86)!;
      c.drawPath(
        Path()
          ..moveTo(bas.dx, bas.dy)
          ..quadraticBezierTo(orta.dx, orta.dy, bit.dx, bit.dy),
        cizgi(const Color(0xFFFFB3BF), 11, uc: StrokeCap.round),
      );
    }
  }

  void _yanaklar() {
    final s = p[K.yanak], y = g.yanakY - 2 * p[K.kisik];
    final renk = kopek ? const Color(0xFFF7A58B) : const Color(0xFFFFB8A8);
    c
      ..drawOval(Rect.fromCenter(center: Offset(100 - g.yanakAra, y), width: 22 * s, height: 14 * s), dolgu(renk))
      ..drawOval(Rect.fromCenter(center: Offset(100 + g.yanakAra, y), width: 22 * s, height: 14 * s), dolgu(kopek ? const Color(0xFFEE9880) : const Color(0xFFFFA997)));
  }

  void _gozler() {
    for (final sol in const [true, false]) {
      final yan = sol ? -1.0 : 1.0;
      final m = Offset(100 + yan * g.gozAra, g.gozY);
      _goz(m, sol ? g.solGoz : g.sagGoz, p[sol ? K.kapakL : K.kapakR].clamp(0.0, 1.0), yan);
      // Tavşanda şapkanın kenarı kaşların üstüne gelir
      final gor = tavsan && sapkali ? 0.0 : p[K.kasGor];
      if (gor > .08) {
        // Tek kaş yukarıda: meraklı ve düşünceli
        c.save();
        c.translate(m.dx + yan * 1, m.dy - 24 + p[K.kasY] - (sol ? 0 : p[K.kasAci] * 12));
        c.rotate(yan * .12 - p[K.kasAci] * .6);
        final w = 9.5 * min(1, gor);
        c.drawPath(
          Path()
            ..moveTo(-w, 2)
            ..quadraticBezierTo(0, -4.5, w, 2),
          cizgi(g.kas, en(5, 1.4) * min(1, gor)),
        );
        c.restore();
      }
    }
  }

  void _goz(Offset m, Color iris, double kapak, double yan) {
    final kisik = p[K.kisik], buyuk = p[K.gozBuyuk];
    c.save();
    c.translate(m.dx, m.dy);
    final kalin = en(5.6, 1.5);
    if (kisik > .55) {
      final h = 15 * ((kisik - .55) / .45).clamp(.3, 1.15);
      c.drawPath(
        Path()
          ..moveTo(-13.5, 6)
          ..cubicTo(-9, 6 - h * 1.25, 9, 6 - h * 1.25, 13.5, 6),
        cizgi(_murekkep, kalin),
      );
      c.restore();
      return;
    }
    if (kapak > .84) {
      c.drawPath(
        Path()
          ..moveTo(-13.5, 2)
          ..cubicTo(-8, 11.5, 8, 11.5, 13.5, 2),
        cizgi(_murekkep, kalin),
      );
      c.restore();
      return;
    }
    final rx = 15 * buyuk, ry = 18 * buyuk * (1 - .16 * kapak);
    c.translate(0, 3 * kapak);
    final kutu = Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2);
    c.drawOval(kutu, dolgu(iris));
    if (p[K.sersem] > .5) {
      // Sersemlemiş göz: dönen sarmal
      c.drawOval(kutu, dolgu(Colors.white));
      c.drawPath(_sarmal(k.saat * 7 * yan), cizgi(_murekkep, en(3.4, 1.1)));
      c.restore();
      return;
    }
    var bx = p[K.bakX], by = p[K.bakY];
    final b = sqrt(bx * bx + by * by);
    if (b > 1) {
      bx /= b;
      by /= b;
    }
    final gx = (bx * 5.4 - yan * (1 + 5.4 * p[K.sasi])).clamp(-6.2, 6.2), gy = (1 + by * 4.2).clamp(-3.8, 4.4);
    c.drawOval(Rect.fromCenter(center: Offset(gx, gy), width: 16.5 * buyuk, height: 26 * buyuk), dolgu(_murekkep));
    // Parıltı göz bebeğinden az oynar: göz ıslak ve canlı görünür
    c.drawCircle(Offset(gx * .8 + 4.5, gy * .8 - 7.5), 5.2 * buyuk, dolgu(Colors.white));
    if (!ufak) c.drawCircle(Offset(gx * .8 - 4, gy * .8 + 7), 2.3 * buyuk, dolgu(const Color(0xB3FFFFFF)));

    final t = kutu.inflate(1.3);
    if (kapak > .03) {
      // Dış köşesi aşağı eğik kapak: kızgın değil, mahmur görünür
      c.save();
      c.rotate(yan * .12);
      final yc = -ry + 2 * ry * kapak, f = asin((yc / ry).clamp(-.999, .999)), xc = t.width / 2 * cos(f), yy = t.height / 2 * sin(f);
      c.drawPath(
        Path()
          ..addArc(t, pi - f, pi + 2 * f)
          ..quadraticBezierTo(0, yy + 5, -xc, yy)
          ..close(),
        dolgu(g.gozKapagi),
      );
      c.drawPath(
        Path()
          ..moveTo(-xc * .93, yy)
          ..quadraticBezierTo(0, yy + 5, xc * .93, yy),
        cizgi(_murekkep, en(4, 1.1)),
      );
      c.restore();
    }
    if (kisik > .03) {
      final yc = ry - 2 * ry * kisik * .9, f = asin((yc / ry).clamp(-.999, .999)), xc = t.width / 2 * cos(f), yy = t.height / 2 * sin(f);
      c.drawPath(
        Path()
          ..addArc(t, f, pi - 2 * f)
          ..quadraticBezierTo(0, yy - 8, xc, yy)
          ..close(),
        dolgu(g.yuz),
      );
    }
    c.restore();
  }

  static Path _sarmal(double faz) {
    final y = Path();
    for (var i = 0; i <= 22; i++) {
      final a = faz + i * .62, r = i * .6;
      final o = Offset(cos(a) * r * .9, sin(a) * r * 1.08);
      i == 0 ? y.moveTo(o.dx, o.dy) : y.lineTo(o.dx, o.dy);
    }
    return y;
  }

  void _agizBurun() {
    if (penguen) {
      _gaga();
      return;
    }
    final bx = p[K.burun] * 1.6, by = -p[K.burun].abs() * 1.4;
    final y0 = kopek ? 121.0 : (tavsan ? 121.0 : 117.0);
    _agiz(y0);
    c.save();
    c.translate(bx, by);
    switch (tur) {
      case KarakterTuru.kopek:
        c.drawPath(_kopekBurun, dolgu(KopekRenk.burun));
        c.drawOval(const Rect.fromLTRB(91, 98.5, 101, 102.5), dolgu(const Color(0x99FFFFFF)));
      case KarakterTuru.tavsan:
        c.drawPath(_tavsanBurun, dolgu(const Color(0xFFF2708A)));
      case _:
        c.drawPath(_kediBurun, dolgu(Renk.nar));
    }
    c.restore();
  }

  static final _kediBurun = Path()
    ..moveTo(93, 105)
    ..relativeLineTo(14, 0)
    ..relativeQuadraticBezierTo(2, 1, 0, 3)
    ..relativeLineTo(-7, 7)
    ..relativeLineTo(-7, -7)
    ..relativeQuadraticBezierTo(-2, -2, 0, -3)
    ..close();
  static final _tavsanBurun = Path()
    ..moveTo(100, 117)
    ..cubicTo(96, 116, 91, 112, 93, 109.5)
    ..cubicTo(95, 107.5, 105, 107.5, 107, 109.5)
    ..cubicTo(109, 112, 104, 116, 100, 117)
    ..close();
  static final _kopekBurun = Path()
    ..moveTo(100, 115)
    ..cubicTo(92, 114, 84, 106, 87, 100)
    ..cubicTo(89, 95, 111, 95, 113, 100)
    ..cubicTo(116, 106, 108, 114, 100, 115)
    ..close();

  void _agiz(double y0) {
    final acik = p[K.acik].clamp(0.0, 1.15), genis = p[K.genis].clamp(-1.0, 1.0), gul = p[K.gulus];
    final cizgiRengi = kopek ? KopekRenk.agiz : _murekkep;
    final yari = 16 * (1 + (genis < 0 ? .55 : .3) * genis);
    if (!kedi && acik < .07) c.drawLine(Offset(100, y0 - 5), Offset(100, y0), cizgi(cizgiRengi, en(3.6, 1.2)));
    if (acik < .07) {
      if (p[K.dil] > .08) _dilCiz(y0 + 3, 11);
      final d = 9.5 * gul;
      c.drawPath(
        Path()
          ..moveTo(100 - yari, y0)
          ..quadraticBezierTo(100 - yari / 2, y0 + d, 100, y0)
          ..quadraticBezierTo(100 + yari / 2, y0 + d, 100 + yari, y0),
        cizgi(cizgiRengi, en(4, 1.35)),
      );
      if (tavsan && !ufak) _disler(y0 + 3.5, .8);
      return;
    }
    final ust = 7.5 * gul.clamp(0.0, 1.0), h = (kopek ? 20 : 23) * acik * (genis < 0 ? 1 - .1 * genis : 1);
    // Dar ağız yuvarlak "o" olur
    final yuvar = .98 + .5 * max(0, -genis);
    final yol = Path()
      ..moveTo(100 - yari, y0)
      ..quadraticBezierTo(100, y0 + ust, 100 + yari, y0)
      ..cubicTo(100 + yari * yuvar, y0 + h * 1.3, 100 - yari * yuvar, y0 + h * 1.3, 100 - yari, y0)
      ..close();
    c.drawPath(yol, dolgu(const Color(0xFF8E2231)));
    // Kenar çizgisi kapalı ağızdan açığa geçişi yumuşatır
    final kenar = en(3, 1.1) * (1 - yumusat(.1, .4, acik)) + (kopek ? 2.6 : 0);
    if (kenar > .3) c.drawPath(yol, cizgi(kopek ? cizgiRengi : const Color(0xFF8E2231), kenar));
    if (acik > .22 && p[K.dil] < .3) {
      final w = yari * .64, hh = h * .36, alt = y0 + h * .97;
      c.drawPath(
        Path()
          ..moveTo(100 - w, alt - hh * .55)
          ..quadraticBezierTo(100, alt - hh * 1.9, 100 + w, alt - hh * .55)
          ..quadraticBezierTo(100 + w * .55, alt + .6, 100, alt + .6)
          ..quadraticBezierTo(100 - w * .55, alt + .6, 100 - w, alt - hh * .55)
          ..close(),
        dolgu(const Color(0xFFFF8C7C)),
      );
    }
    if (p[K.dil] > .08) _dilCiz(y0 + ust * .5 + h * .35, 9 + h * .55);
    if (tavsan && genis > -.6) _disler(y0 + ust * .45, 1);
  }

  void _disler(double y, double s) {
    c.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(100 - 6.2 * s, y, 12.4 * s, 8.5 * s), bottomLeft: const Radius.circular(3), bottomRight: const Radius.circular(3)), dolgu(Colors.white));
    if (!ufak) c.drawLine(Offset(100, y + 1), Offset(100, y + 7.5 * s), cizgi(const Color(0xFFD9C3CC), 1.4));
  }

  void _dilCiz(double y, double taban) {
    final d = p[K.dil].clamp(0.0, 1.15), boy = taban * d + 6 * d, sal = k.kuyUc * 7 + p[K.basAci] * -12;
    final w = kopek ? 9.0 : 7.0;
    final yol = Path()
      ..moveTo(100 - w, y)
      ..cubicTo(100 - w + sal * .3, y + boy * .5, 100 - w * 1.1 + sal, y + boy * 1.25, 100 + sal, y + boy * 1.25)
      ..cubicTo(100 + w * 1.1 + sal, y + boy * 1.25, 100 + w + sal * .3, y + boy * .5, 100 + w, y)
      ..close();
    c.drawPath(yol, dolgu(const Color(0xFFFF8C7C)));
    if (!ufak && d > .4) {
      c.drawPath(
        Path()
          ..moveTo(100, y + 1)
          ..quadraticBezierTo(100 + sal * .2, y + boy * .4, 100 + sal * .7, y + boy * .8),
        cizgi(const Color(0xFFE86A5E), 2),
      );
    }
  }

  void _gaga() {
    final acik = p[K.acik].clamp(0.0, 1.1), genis = p[K.genis], gul = p[K.gulus].clamp(0.0, 1.3);
    final w = 17 * (1 + .2 * genis), ac = 15 * acik;
    c.save();
    c.translate(100, 106 + p[K.burun]);
    if (acik > .04) {
      c.drawPath(
        Path()
          ..moveTo(-w * .86, 3)
          ..cubicTo(-w * .7, 9 + ac * 1.5, w * .7, 9 + ac * 1.5, w * .86, 3)
          ..close(),
        dolgu(const Color(0xFFE07A10)),
      );
      c.drawPath(
        Path()
          ..moveTo(-w * .7, 3)
          ..cubicTo(-w * .55, 5 + ac * 1.25, w * .55, 5 + ac * 1.25, w * .7, 3)
          ..close(),
        dolgu(const Color(0xFF8E2231)),
      );
      if (acik > .35) c.drawOval(Rect.fromCenter(center: Offset(0, 5 + ac * .62), width: w * .62, height: ac * .42), dolgu(const Color(0xFFFF8C7C)));
    } else {
      // Kapalı gaganın altı
      c.drawPath(
        Path()
          ..moveTo(-w * .7, 4)
          ..quadraticBezierTo(0, 17, w * .7, 4)
          ..close(),
        dolgu(const Color(0xFFE07A10)),
      );
    }
    final kose = 4 - 3.4 * gul;
    c.drawPath(
      Path()
        ..moveTo(-w, 2 + kose * .4)
        ..cubicTo(-w * .7, -8, -6, -11, 0, -11)
        ..cubicTo(6, -11, w * .7, -8, w, 2 + kose * .4)
        ..quadraticBezierTo(w * .55, 9, 0, 9.5)
        ..quadraticBezierTo(-w * .55, 9, -w, 2 + kose * .4)
        ..close(),
      dolgu(const Color(0xFFFFA62E)),
    );
    c.drawOval(const Rect.fromLTRB(-9, -7.5, 1, -3.5), dolgu(const Color(0x80FFFFFF)));
    c.restore();
  }

  // ---------------------------------------------------------------- parçacıklar

  void _sersemYildizlari() {
    final s = p[K.sersem];
    final m = Offset(100 + p[K.x] + p[K.basX], 30 + p[K.y] + g.sapkaDy);
    for (var i = 0; i < 4; i++) {
      final a = (k.duragan ? .4 : k.saat * 4.2) + i * pi / 2;
      final o = m + Offset(cos(a) * 62, sin(a) * 15);
      final b = (7.5 + 2.5 * sin(a)) * s;
      _yildizCiz(o, b, a, Renk.gunes, 1);
    }
  }

  void _yildizCiz(Offset o, double b, double aci, Color renk, double alfa) {
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(aci);
    c.scale(b);
    c.drawPath(_yildiz, cizgi(renk.withValues(alpha: alfa), .32));
    c.drawPath(_yildiz, dolgu(renk.withValues(alpha: alfa)));
    c.restore();
  }

  void _dusunceNoktalari() {
    if (k.ruh != Ruh.dusunuyor || k.tepki != null) return;
    final gor = ((p[K.kasGor] - .5) * 2).clamp(0.0, 1.0);
    const yer = [Offset(188, 50), Offset(195, 31), Offset(198, 7)];
    for (var i = 0; i < 3; i++) {
      final dalga = k.duragan ? 1.0 : .8 + .28 * max(0, sin(k.saat * 3.4 - i * .9));
      c.drawCircle(yer[i] + Offset(0, k.duragan ? 0 : 1.5 * sin(k.saat * 2 - i)), (4.5 + i * 2) * dalga * gor, dolgu(const Color(0xFF8E7CF0)));
    }
  }

  void _parcaciklar() {
    if (k.duragan) {
      if (k.tepki == Tepki.sev) {
        _kalpCiz(const Offset(40, 22), 12, -.2, 1);
        _kalpCiz(const Offset(164, 10), 9, .2, 1);
      } else if (k.ruh == Ruh.uykulu) {
        _zCiz(const Offset(189, 38), 8, 1);
        _zCiz(const Offset(196, 9), 12, 1);
      }
      return;
    }
    for (final q in k.parcalar) {
      if (!q.canli) continue;
      final f = q.yas / q.omur, alfa = 1 - yumusat(.65, 1, f);
      final gir = Curves.easeOutBack.transform((f * 5).clamp(0, 1));
      final o = Offset(q.x, q.y);
      switch (q.tur) {
        case ParcaTuru.kalp:
          _kalpCiz(o + Offset(4 * sin(q.yas * 5 + q.faz), 0), q.boy * gir, .25 * sin(q.yas * 4 + q.faz), alfa);
        case ParcaTuru.yildiz:
          _yildizCiz(o, q.boy * gir, q.yas * 5, Renk.gunes, alfa);
        case ParcaTuru.zzz:
          _zCiz(o + Offset(6 * sin(q.yas * 2.4), 0), (q.boy * (.6 + .7 * f)) * gir, alfa);
        case ParcaTuru.nota:
          _notaCiz(o + Offset(5 * sin(q.yas * 5), 0), q.boy * gir, .2 * sin(q.yas * 6), alfa, q.faz);
        case ParcaTuru.puf:
          c.drawCircle(o, q.boy * (.6 + f), dolgu(const Color(0xFFBDEBFA).withValues(alpha: alfa)));
      }
    }
  }

  void _kalpCiz(Offset o, double b, double aci, double alfa) {
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(aci);
    c.scale(b);
    c.drawPath(_kalp, dolgu(const Color(0xFFFF6B7A).withValues(alpha: alfa)));
    c.drawOval(const Rect.fromLTRB(-.72, -.66, -.34, -.36), dolgu(Colors.white.withValues(alpha: .75 * alfa)));
    c.restore();
  }

  void _zCiz(Offset o, double b, double alfa) {
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(-.12);
    c.scale(b);
    // Mor kontur açık zeminde, beyaz dolgu gecede seçilir
    c
      ..drawPath(_zHarfi, cizgi(Renk.gece.withValues(alpha: alfa), .96))
      ..drawPath(_zHarfi, cizgi(Colors.white.withValues(alpha: alfa), .42));
    c.restore();
  }

  void _notaCiz(Offset o, double b, double aci, double alfa, double faz) {
    final renk = [Renk.gece, Renk.nar, Renk.deniz][faz.floor() % 3].withValues(alpha: alfa);
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(aci);
    c.scale(b / 10);
    c
      ..drawOval(const Rect.fromLTRB(-9, 4, 1, 12), dolgu(renk))
      ..drawLine(const Offset(-.6, 7), const Offset(-.6, -11), cizgi(renk, 3))
      ..drawPath(
        Path()
          ..moveTo(-.6, -11)
          ..quadraticBezierTo(3, -4, 9, -5),
        cizgi(renk, 4.4),
      );
    c.restore();
  }
}
