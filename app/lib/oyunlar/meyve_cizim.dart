part of 'meyve.dart';

const _kahve = Color(0xFFA8612F), _kahveKoyu = Color(0xFF84481F);

/// Durağan zemin: gökyüzü ve tepeler
class _ZeminCizer extends CustomPainter {
  @override
  void paint(Canvas c, Size z) {
    c
      ..drawRect(Offset.zero & z, boya(const Color(0xFFFFE9A8)))
      ..save()
      ..translate(0, z.height * .52)
      ..scale(z.width / 390, z.height / 628)
      ..drawPath(yol('M0 0q100-40 200-14t190-20v700H0z'), boya(const Color(0xFF9BD66F)))
      ..drawPath(yol('M0 70q120-30 240-6t150-10v700H0z'), boya(Renk.yaprak))
      ..restore();
  }

  @override
  bool shouldRepaint(_ZeminCizer o) => false;
}

/// Bulutlar, ağaç, yuva, tırtıl ve ağaçtaki elmalar
class _AgacCizer extends CustomPainter {
  _AgacCizer(this.s) : super(repaint: s.kare);
  final _MeyveSahnesiState s;

  static final _tacYolu = yol('M60 300c-50-10-48-80 0-90 0-60 70-90 110-54 44-40 130-16 130 44 60 0 66 90 8 102-30 46-100 30-120 12-40 30-110 24-128-14z').shift(const Offset(-186, -332));
  static final _tacGolge = yol('M300 200c60 0 66 90 8 102-30 46-100 30-120 12 80 4 120-50 112-114z').shift(const Offset(-186, -332));
  static final _govde = yol('M-17 0h34q-4 130 22 230h-78q26-100 22-230z'), _govdeGolge = yol('M5 0h12q-4 130 22 230h-28q10-110-6-230z');
  static final _kok = yol('M-36-16q-4 12-18 17 10 7 24 1 4 8 14 1 8 10 18 1 10 7 18-1 18 7 32-1-16-6-18-18z'), _kokGolge = yol('M12-16q4 14 8 19 12 7 32-1-14-6-16-18z');
  static final _bulut = yol('M10 40q-16-2-10-18 6-12 20-8 6-18 26-14 16 2 18 16 18-4 22 10 2 14-14 14z');
  static final _dal = cizgi(_kahve, 9), _ipek = cizgi(const Color(0xFFFFF8E2), 1.8), _sap = cizgi(Renk.yaprakKoyu, 2.6), _cop = cizgi(const Color(0xFF9A6232), 3);

  @override
  void paint(Canvas c, Size z) {
    final t = s.zaman, k = s.canli, b = s._b, m = s._tac.center;
    for (var i = 0; i < 2; i++) {
      c
        ..save()
        ..translate(z.width * (i == 0 ? .0 : .8) + sin(t * .2 + i * 2) * 14 * k, z.height * (i == 0 ? .44 : .47) - 22 * b)
        ..scale(b * (i == 0 ? .8 : .95))
        ..drawPath(_bulut, boya(const Color(0xFFFFF6D9)))
        ..restore();
    }
    _cicekler(c, z);
    // Gövde
    final gx = (s._tac.width / 326).clamp(.7, 1.9), ust = s._tac.bottom - s._tac.height * .2;
    final dalY = s._yuvaKus.dy + 14 * b;
    c
      ..drawOval(Rect.fromCenter(center: Offset(m.dx, s._ayakY), width: 104 * gx, height: 17 * b), boya(const Color(0xFF2A9149)))
      ..drawPath(
        Path()
          ..moveTo(m.dx, dalY + 26 * b)
          ..quadraticBezierTo(m.dx + (s._yuvaKus.dx - m.dx) * .55, dalY + 18 * b, s._yuvaKus.dx + 18 * b, dalY),
        _dal..strokeWidth = 9 * b,
      )
      ..save()
      ..translate(m.dx, ust)
      ..scale(gx, (s._ayakY - ust) / 230)
      ..drawPath(_govde, boya(_kahve))
      ..drawPath(_govdeGolge, boya(_kahveKoyu))
      ..restore()
      ..save()
      ..translate(m.dx, s._ayakY)
      ..scale(gx, b)
      ..drawPath(_kok, boya(_kahve))
      ..drawPath(_kokGolge, boya(_kahveKoyu))
      ..restore();
    _yuva(c);
    _tirtilCiz(c);
    // Yapraklar
    c
      ..save()
      ..translate(m.dx, s._tac.bottom)
      ..skew(-s._egim, 0)
      ..scale(1 - s._basik, 1 + s._basik)
      ..save()
      ..scale(s._tac.width / 326, s._tac.height / 196)
      ..drawPath(_tacYolu, boya(Renk.yaprak))
      ..drawPath(_tacGolge, boya(Renk.yaprakKoyu))
      ..restore();
    final r = Random(11);
    for (var i = 0; i < 16; i++) {
      final a = r.nextDouble() * 2 * pi, u = .35 + .55 * sqrt(r.nextDouble()), o = Offset(cos(a) * u * s._tac.width * .42, -s._tac.height * .5 + sin(a) * u * s._tac.height * .42);
      c
        ..save()
        ..translate(o.dx, o.dy)
        ..rotate(a + .25 * sin(t * 1.6 + i * 1.3) * k + s._tacSalin.x * .6)
        ..scale(b * .85)
        ..drawPath(yol('M0 0q10-10 20 0-10 10-20 0zM0 0q-3-13 9-17 4 12-9 17z'), boya(o.dx > s._tac.width * .22 ? const Color(0xFF1F7239) : const Color(0xFF4CC470)))
        ..restore();
    }
    c.restore();
    _cerceveler(c);
    for (final e in s._elmalar) {
      if (e.yer == _Yer.agac) _agactakiElma(c, e);
    }
  }

  void _cerceveler(Canvas c) {
    final g = s._cerceve.x;
    if (s._topla || g < .02) return;
    for (final r in s._cerceveler) {
      c
        ..save()
        ..translate(r.center.dx, r.center.dy)
        ..scale(g)
        ..translate(-r.center.dx, -r.center.dy)
        ..drawRRect(RRect.fromRectAndRadius(r.inflate(5), const Radius.circular(16)).shift(const Offset(0, 4)), boya(const Color(0xFF1F7239)))
        ..drawRRect(RRect.fromRectAndRadius(r.inflate(5), const Radius.circular(16)), boya(const Color(0xFFFFF6D9)));
      for (var i = 0; i < 10; i++) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left + (i % 5) * s._hucre + 2, r.top + (i ~/ 5) * s._hucre + 2, s._hucre - 4, s._hucre - 4), const Radius.circular(10)), boya(const Color(0xFFDDF0C8)));
      }
      c.restore();
    }
  }

  void _agactakiElma(Canvas c, _Elma e) {
    final g = e.gir.x.clamp(0.0, 1.4);
    if (g <= .02) return;
    final t = s.zaman;
    var p = e.p, donus = e.salin.x * .5 + .045 * sin(t * 1.7 + e.i * 1.1) * s.canli, esne = e.ez.x;
    if (s._bitti && !s.az) {
      // Dans: dalga hâlinde zıplarlar
      final u = (s._bittiT - e.i * .045).clamp(0.0, 9.0), zi = sin(u * 9).abs() * min(1, u * 4);
      p -= Offset(0, zi * 15 * s._b);
      donus += sin(u * 9) * .3 * min(1, u * 4);
      esne += (zi - .5) * .16 * min(1, u * 4);
    }
    elmaCiz(c, p, s._elmaBoy * g, donus: donus, esne: esne);
    if (e.no > 0) rozetCiz(c, '${e.no}', p + Offset(0, s._elmaBoy * .05), s._elmaBoy * .31, e.rozet.x);
  }

  void _cicekler(Canvas c, Size z) {
    for (var i = 0; i < 4; i++) {
      final x = z.width * const [.06, .2, .83, .95][i], y = z.height * const [.655, .68, .665, .69][i];
      c
        ..save()
        ..translate(x, y)
        ..scale(s._b * .9)
        ..rotate(.16 * sin(s.zaman * 1.5 + i * 1.7) * s.canli)
        ..drawLine(Offset.zero, const Offset(0, -15), _sap);
      for (var k = 0; k < 5; k++) {
        c.drawCircle(const Offset(0, -18) + kutup(k * 2 * pi / 5, 4.4), 3.6, boya(i.isEven ? Colors.white : const Color(0xFFFFB8A8)));
      }
      c
        ..drawCircle(const Offset(0, -18), 3, boya(Renk.gunes))
        ..restore();
    }
  }

  void _yuva(Canvas c) {
    final t = s.zaman, k = s.canli, mutlu = s._kusT < 1.3 || s._bitti, sev = mutlu && !s.az ? 1.0 : 0.0;
    c
      ..save()
      ..translate(s._yuvaKus.dx, s._yuvaKus.dy)
      ..scale(s._b)
      ..rotate(.02 * sin(t * 1.3) * k + s._tacSalin.x * .05);
    for (var i = 0; i < 2; i++) {
      final ac = max(0.0, sin(t * 2.2 + i * 2.5)) * k;
      c
        ..save()
        ..translate(i == 0 ? -25 : 25, -11 - 3 * ac - sev * 5 * sin(t * 13 + i).abs())
        ..scale(.66);
      kusCiz(c, renk: const Color(0xFFFFD84D), golge: const Color(0xFFF2B41F), goz: k * kirp(t, 3.0 + i), mutlu: mutlu, gaga: mutlu ? sin(t * 14 + i).abs() : ac);
      c.restore();
    }
    c
      ..save()
      ..translate(0, -14 - s._kus.x * 40 - 1.2 * sin(t * 2.4) * k)
      ..rotate(.1 * sin(t * .9) * k)
      ..scale(1 - s._kus.x * .2, 1 + s._kus.x * .2);
    kusCiz(c, renk: const Color(0xFF7FDCEB), golge: const Color(0xFF3BB9D1), kanat: mutlu ? .5 + .5 * sin(t * 22) : .05, goz: k * kirp(t, 1), mutlu: mutlu, bak: 1.2 * sin(t * .7) * k, gaga: s._kusT < .6 ? sin(s._kusT * 16).abs() : 0);
    c
      ..restore()
      ..drawPath(yol('M-38-2q38 9 76 0-3 23-30 23h-16q-27 0-30-23z'), boya(const Color(0xFFC98A4B)))
      ..drawPath(yol('M14 2q14-1 24-4-3 23-30 23h-6q14-6 12-19z'), boya(_kahve))
      ..drawPath(yol('M-41 1l14 4M-25 12l16-3M-6 15l14-4M27 3l14-6M-20 4l16 2'), _cop)
      ..restore();
  }

  void _tirtilCiz(Canvas c) {
    final u = s._tirtilBoy.x;
    if (u < 0) return;
    final t = s.zaman, k = s.canli, m = s._tirtilM, b = s._b;
    c
      ..drawLine(s._tirtil, m - Offset(0, 30 * b), _ipek)
      ..save()
      ..translate(m.dx, m.dy)
      ..scale(b)
      ..rotate(.1 * sin(t * 1.5) * k);
    for (var i = 4; i >= 1; i--) {
      c.drawCircle(Offset(sin(t * 3.4 - i * .9) * 4 * k + (i.isEven ? 2 : -2), 9 - i * 10.0), 7.6 - i * .5, boya(i.isEven ? const Color(0xFFB7D93B) : const Color(0xFF93BC26)));
    }
    c
      ..drawPath(yol('M-5 3q-3-7-8-7M5 3q3-7 8-7'), _sap)
      ..drawCircle(const Offset(0, 11), 11, boya(const Color(0xFFC7E35B)))
      ..drawOval(const Rect.fromLTWH(-10, 13, 5, 3.4), boya(const Color(0xFFFF9C8B)))
      ..drawOval(const Rect.fromLTWH(5, 13, 5, 3.4), boya(const Color(0xFFFF9C8B)));
    gozCiz(c, const Offset(-4, 9), const Offset(4, 9), 2.2, kapali: k * kirp(t, 4), mutlu: s._bitti);
    c
      ..drawArc(const Rect.fromLTWH(-3, 11, 6, 5), .2, pi - .4, false, _agiz)
      ..restore();
  }

  static final _agiz = cizgi(Renk.murekkep, 1.7);

  @override
  bool shouldRepaint(_AgacCizer o) => false;
}

final _elmaG = yol('M0-12q6-8 15-5 12 5 8 20-4 16-14 17-5 1-9-1-4 2-9 1-10-1-14-17-4-15 8-20 9-3 15 5z');
final _elmaK = yol('M15-17q12 5 8 20-4 16-14 17-4 0-6-1 18-12 12-36z');
final _elmaS = yol('M0-12q-1-8 4-13'), _elmaY = yol('M4-20q6-10 17-7-5 10-17 7z');
final _sapC = cizgi(const Color(0xFF7A4420), 3.5);

/// Tasarımdaki elma; [boy] yaklaşık genişlik. [hayalet]: sepette eksik kalan yer
void elmaCiz(Canvas c, Offset p, double boy, {double donus = 0, double esne = 0, bool hayalet = false}) {
  final k = boy / 50;
  c
    ..save()
    ..translate(p.dx, p.dy)
    // Sapından asılı sallanır
    ..translate(0, -20 * k)
    ..rotate(donus)
    ..translate(0, 20 * k)
    ..scale(k * (1 - esne * .7), k * (1 + esne * .7));
  if (hayalet) {
    c.drawPath(_elmaG, boya(const Color(0xB3FFF6D9)));
  } else {
    c
      ..drawPath(_elmaG, boya(Renk.nar))
      ..drawPath(_elmaK, boya(Renk.narKoyu))
      ..drawPath(_elmaS, _sapC)
      ..drawPath(_elmaY, boya(const Color(0xFF9BE07A)))
      ..drawOval(const Rect.fromLTWH(-16, -11, 8, 12), boya(const Color(0x80FFFFFF)));
  }
  c.restore();
}

/// Beyaz yuvarlak içinde sayma sırası
void rozetCiz(Canvas c, String m, Offset p, double r, double olcek) {
  if (olcek <= .03) return;
  c
    ..save()
    ..translate(p.dx, p.dy)
    ..scale(olcek)
    ..drawCircle(Offset.zero, r, boya(Colors.white));
  yaziCiz(c, m, Offset.zero, r * (m.length > 1 ? 1.22 : 1.45), Renk.murekkep);
  c.restore();
}

/// Sepet, düşen ve sepetteki elmalar, kirpi, uçuşan yapraklar
class _OnCizer extends CustomPainter {
  _OnCizer(this.s) : super(repaint: s.kare);
  final _MeyveSahnesiState s;

  static final _cit = cizgi(_kahve, 5), _kulp = cizgi(_kahve, 9), _agiz = cizgi(Renk.murekkep, 2.2);

  @override
  void paint(Canvas c, Size z) {
    _kirpiCiz(c);
    final r = s._sepet, k = r.width / 162, d = r.bottomCenter, ez = s._sepetEz.x;
    final zip = s._bitti && s._topla && !s.az ? sin(s._bittiT * 9).abs() * 14 * s._b * max(0, 1 - s._bittiT / 2) : 0.0;
    c
      ..drawOval(Rect.fromCenter(center: d + const Offset(0, 2), width: r.width * .8, height: 12 * s._b), boya(const Color(0xFF2A9149)))
      ..save()
      ..translate(d.dx, d.dy - zip)
      ..rotate(s._sepetDon.x * .12)
      ..scale(1 + ez * .32, 1 - ez * .45)
      ..translate(-d.dx, -d.dy);
    // Arka: kulp ve sepetin içi. Ölçü birimi: tasarımdaki 162 genişlik
    c
      ..save()
      ..translate(r.center.dx, r.top)
      ..scale(k)
      ..drawPath(yol('M-65 4q65-108 130 0'), _kulp)
      ..drawOval(const Rect.fromLTWH(-76, -9, 152, 18), boya(_kahveKoyu))
      ..restore();
    if (s._topla) _icindekiler(c);
    c
      ..save()
      ..translate(r.center.dx, r.top)
      ..scale(k, r.height / 68)
      ..drawPath(yol('M-75 6h150l-14 50q-4 12-16 12h-90q-12 0-16-12z'), boya(const Color(0xFFD98B3A)))
      ..drawPath(yol('M48 6h27l-14 50q-4 12-16 12h-14q14-24 17-62z'), boya(const Color(0xFFBF7529)))
      ..drawPath(yol('M-69 30h138M-63 48h126'), _cit)
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-81, -6, 162, 17), const Radius.circular(5)), boya(const Color(0xFFF2AE5F)))
      ..restore();
    if (s._topla) {
      final pr = r.height * .36, m = r.center + Offset(0, r.height * .1);
      c
        ..save()
        ..translate(m.dx, m.dy)
        ..scale(1 + (s._plaka.x - 1) * .7)
        ..drawCircle(Offset(0, pr * .1), pr, boya(_kahve))
        ..drawCircle(Offset.zero, pr, boya(Colors.white));
      yaziCiz(c, '${s._inen}', Offset.zero, pr * 1.35, Renk.murekkep);
      c.restore();
    }
    c.restore();
    for (final e in s._elmalar) {
      if (e.yer == _Yer.donuyor || e.yer == _Yer.elde || e.yer == _Yer.yeniyor) {
        final y = e.yer == _Yer.yeniyor ? 1 - .35 * yumusak(e.t / .55) : (e.yer == _Yer.elde ? 1.15 : 1);
        elmaCiz(c, e.p, s._elmaBoy * y, donus: e.salin.x * .5 + (e.yer == _Yer.yeniyor && e.t > 0 ? e.t * 9 : 0), esne: e.ez.x);
      }
    }
    for (final p in s._parcalar) {
      p.ciz(c);
    }
  }

  void _icindekiler(Canvas c) {
    final boy = s._sepetElma, hedef = s.widget.soru.a, ipucu = s._cerceve.x > .5 && !s._bitti, adet = s._elmalar.where((e) => e.sepette).length;
    // Üst sıralar arkada kalsın
    final ic = s._elmalar.where((e) => e.sepette).toList()..sort((a, b) => b.yuva.compareTo(a.yuva));
    if (ipucu) {
      for (var i = min(hedef, s._yuvalar.length) - 1; i >= adet; i--) {
        elmaCiz(c, s._yuvalar[i], boy * (.94 + .05 * sin(s.zaman * 3 + i) * s.canli), hayalet: true);
      }
    }
    // Sayma sırası: alt sıradan başlayarak soldan sağa
    final okuma = [...ic]..sort((a, b) {
        final ya = s._yuvalar[a.yuva], yb = s._yuvalar[b.yuva];
        return (ya.dy - yb.dy).abs() > 1 ? yb.dy.compareTo(ya.dy) : ya.dx.compareTo(yb.dx);
      });
    for (final e in ic) {
      final dusen = e.yer == _Yer.dusuyor;
      // Düşerken ağaçtaki boydan sepettekine geçer
      final y = dusen ? ((e.p.dy - s._tac.bottom) / max(1, s._sepet.top - s._tac.bottom)).clamp(0.0, 1.0) : 1.0;
      final no = ipucu ? okuma.indexOf(e) + 1 : 0, fazla = ipucu && no > hedef && !dusen;
      var esne = e.ez.x + (dusen && e.t > 0 ? (e.hiz.dy / 9000).clamp(0.0, .14) : 0);
      var p = e.p;
      if (s._bitti && !s.az) p -= Offset(0, sin(s._bittiT * 9 - e.yuva * .5).abs() * 9 * s._b * max(0, 1 - s._bittiT / 2));
      // Fazla elma kendini belli eder: zıplar ve ok gösterir
      if (fazla) {
        final h = s.az ? .5 : sin(s.zaman * 6 + e.yuva).abs();
        p -= Offset(0, h * 7 * s._b);
        esne += (h - .5) * .12;
      }
      elmaCiz(c, p, s._elmaBoy + (boy - s._elmaBoy) * y, donus: e.salin.x * .4 + (dusen ? sin(e.t * 20) * .16 : ((e.i * 37) % 7 - 3) * .07), esne: esne);
      if (ipucu && !dusen) {
        rozetCiz(c, '$no', p + Offset(0, -boy * .02), boy * .3, 1);
        if (fazla) c.drawPath(yol('M0-9l8 9h-4v8h-8v-8h-4z').shift(p - Offset(0, boy * .62)), boya(Renk.murekkep));
      }
    }
  }

  static const _diken = Color(0xFF7A4A2C), _dikenAcik = Color(0xFF9C6840), _yuz = Color(0xFFF7DDB4), _yuzKoyu = Color(0xFFE3BC86);

  Path _dikenler(double rx, double ry, double a0, double a1, int n, Offset m) {
    final y = Path();
    for (var i = 0; i <= n * 2; i++) {
      final a = a0 + (a1 - a0) * i / (n * 2), q = (i.isOdd ? 1.14 + .04 * sin(s.zaman * 3.2 + i * .8) * s.canli : .93), o = m + Offset(cos(a) * rx * q, sin(a) * ry * q);
      i == 0 ? y.moveTo(o.dx, o.dy) : y.lineTo(o.dx, o.dy);
    }
    return y..close();
  }

  void _kirpiCiz(Canvas c) {
    final t = s.zaman, k = s.canli, m = s._kirpi, yuvar = s._kirpiT < 1 ? s._kirpiT : 1.0, cig = s._yemeT < 1.3, sev = s._bitti && !cig && !s._agizAcik && s._yemeT > 1.3 && s._bittiT > .4;
    final zip = sev && !s.az ? sin(t * 11).abs() * 9 : 0.0;
    c
      ..drawOval(Rect.fromCenter(center: m + const Offset(0, 1), width: 62 * s._kb, height: 9 * s._kb), boya(const Color(0xFF2A9149)))
      ..save()
      ..translate(m.dx, m.dy)
      ..scale(s._kb);
    if (yuvar < 1) {
      // Top olup döner, sonra açılır
      final u = yuvar, h = sin(pi * u) * 30, kap = min(1.0, min(u, 1 - u) * 8);
      c
        ..translate(0, -26 - (s.az ? 0 : h))
        ..rotate(s.az ? 0 : 4 * pi * yumusak(u))
        ..scale(.8 + .2 * kap)
        ..drawPath(_dikenler(27, 27, 0, 2 * pi, 15, Offset.zero), boya(_diken))
        ..drawPath(_dikenler(18, 18, .2, 2 * pi + .2, 11, Offset.zero), boya(_dikenAcik))
        ..drawOval(const Rect.fromLTWH(2, -11, 21, 20), boya(_yuz))
        ..drawCircle(const Offset(21, 2), 3.6, boya(Renk.murekkep));
      gozCiz(c, const Offset(8, -2), const Offset(15, -2), 2, mutlu: true);
      c.restore();
      return;
    }
    final nefes = .018 * sin(t * 2.3) * k, ciN = cig && !s.az ? .05 * sin(s._yemeT * 26) : 0.0;
    c
      ..translate(0, -zip)
      ..scale(1 - nefes, 1 + nefes)
      ..rotate(s._agizAcik ? -.14 : .02 * sin(t * 1.1) * k);
    for (final x in const [-16.0, 12.0]) {
      c.drawOval(Rect.fromLTWH(x - 8, -7 + (sev && !s.az ? 3 * sin(t * 11 + x) : 0), 17, 9), boya(_yuzKoyu));
    }
    c
      ..drawPath(_dikenler(33, 29, pi * .9, pi * 2.02, 11, const Offset(-3, -17)), boya(_diken))
      ..drawPath(_dikenler(23, 20, pi * .95, pi * 1.9, 8, const Offset(-6, -16)), boya(_dikenAcik))
      ..drawPath(yol('M-28-12q14 8 34 4v6h-26q-8-2-8-10z'), boya(_yuzKoyu))
      ..drawCircle(const Offset(8, -35), 6.5, boya(_yuzKoyu))
      ..drawPath(yol('M5-34q16-3 22 9 10 3 16 9 2 7-6 9-16 7-32 2-12-13 0-29z'), boya(_yuz))
      ..drawCircle(const Offset(8, -34.5), 3.4, boya(const Color(0xFFFFB8A8)));
    if (cig) c.drawCircle(Offset(25, -12), 8 + ciN * 24, boya(_yuz));
    c.drawOval(const Rect.fromLTWH(13, -19, 9, 6), boya(const Color(0xFFFFA997)));
    gozCiz(c, const Offset(17, -25), const Offset(26, -24), 2.7, kapali: k * kirp(t, 6), mutlu: cig || sev, bak: s._parmak.isEmpty ? .6 * sin(t * .8) * k : 1);
    c.drawCircle(Offset(42, -17 + .8 * sin(t * 7) * k * (sin(t * .9) > .5 ? 1 : 0)), 4.2, boya(Renk.murekkep));
    if (s._agizAcik) {
      c.drawOval(const Rect.fromLTWH(23, -16, 12, 10), boya(Renk.narKoyu));
    } else {
      c.drawArc(Rect.fromLTWH(25, -15 + ciN * 20, 11, 8), .2, pi - .6, false, _agiz);
    }
    // Küçük el
    c
      ..save()
      ..translate(6, -13)
      ..rotate(s._agizAcik || sev ? -.9 + .3 * sin(t * 12) * k : .25 + .06 * sin(t * 2.3) * k)
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-3, -4, 17, 8), const Radius.circular(4)), boya(_yuzKoyu))
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(_OnCizer o) => false;
}
