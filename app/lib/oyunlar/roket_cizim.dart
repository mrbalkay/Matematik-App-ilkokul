part of 'roket.dart';

const _gok = Color(0xFF2D2380), _tepeRenk = Color(0xFF43339E), _tepeKoyu = Color(0xFF382A8C), _hap = Color(0xFF5A48C8), _hapBos = Color(0xFF3A2D94), _turuncu = Color(0xFFFF9A3D), _turuncuKoyu = Color(0xFFD96F17);

/// Durağan gökyüzü ve ay yüzeyi
class _UzayCizer extends CustomPainter {
  _UzayCizer(this.o);
  final _ROlcu o;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height, y = o.bidonUst;
    c.drawRect(Offset.zero & s, boya(_gok));
    final r = Random(11);
    for (var i = 0; i < 34; i++) {
      c.drawCircle(Offset(w * r.nextDouble(), y * .95 * r.nextDouble()), 1 + r.nextDouble() * 1.1, boya(const Color(0x73FFFFFF)));
    }
    c
      ..drawPath(
          Path()
            ..moveTo(0, h)
            ..lineTo(0, y * .9)
            ..quadraticBezierTo(w * .3, y * .78, w * .62, y * .88)
            ..quadraticBezierTo(w * .86, y * .95, w, y * .82)
            ..lineTo(w, h)
            ..close(),
          boya(_tepeRenk))
      ..drawPath(
          Path()
            ..moveTo(0, h)
            ..lineTo(0, y + o.bidonH * .5)
            ..quadraticBezierTo(w * .4, y + o.bidonH * .3, w, y + o.bidonH * .56)
            ..lineTo(w, h)
            ..close(),
          boya(_tepeKoyu));
    for (final (x, yy, b) in const [(.55, .935, .06), (.9, .93, .045), (.03, .955, .035), (.73, .975, .03)]) {
      final m = Offset(w * x, y * yy), g = w * b;
      c
        ..drawOval(Rect.fromCenter(center: m, width: g * 2, height: g * .62), boya(_tepeKoyu))
        ..drawOval(Rect.fromCenter(center: m.translate(g * .1, g * .08), width: g * 1.6, height: g * .4), boya(const Color(0xFF2F2379)));
    }
  }

  @override
  bool shouldRepaint(_UzayCizer e) => e.o != o;
}

class _RoketCizer extends CustomPainter {
  _RoketCizer(this.s) : super(repaint: s.kare);
  final _RoketSahnesiState s;

  @override
  bool shouldRepaint(_RoketCizer e) => true;

  @override
  void paint(Canvas c, Size boy) {
    final o = s._o;
    if (o == null) return;
    final d = s._dogruAn == null ? -1.0 : s.t - s._dogruAn!;
    _gokyuzu(c, o);
    c.save();
    // Ateşlemede hafif sarsıntı
    if (!s.az && s._alev > 0) {
      final g = s._alev * (1 - oran(d, _RoketSahnesiState._kalkis + .2, .6)) * min(3.0, boy.width * .006);
      c.translate(sin(s.t * 71) * g, cos(s.t * 57) * g);
    }
    if (s._bolme) {
      _yigin(c, o);
      s._parca.ciz(c);
      _miniler(c, o);
    } else {
      _rampa(c, o);
      if (s._blok) {
        _bloklar(c, o);
      } else {
        _siralar(c, o);
      }
      s._parca.ciz(c);
      _roket(c, o);
    }
    _ucuslar(c);
    _bidonlar(c, o, d);
    if (s._bolme && d < 0) s._parca.ciz(c);
    _sayim(c, o, d);
    _el(c, o);
    c.restore();
  }

  // ---- Gökyüzü ----

  void _gokyuzu(Canvas c, _ROlcu o) {
    final w = o.boy.width, h = o.bidonUst, r = Random(3);
    for (var i = 0; i < 20; i++) {
      final m = Offset(w * r.nextDouble(), h * .9 * r.nextDouble()), f = r.nextDouble() * 6, b = 1.8 + 1.6 * r.nextDouble();
      final k = s.az ? .8 : .55 + .45 * sin(s.bos * (1.3 + f * .3) + f);
      if (i % 4 == 0) {
        // Dört kollu parıltı
        c
          ..drawLine(m - Offset(b * 2.2 * k, 0), m + Offset(b * 2.2 * k, 0), cizgi(Colors.white, 1.6))
          ..drawLine(m - Offset(0, b * 2.2 * k), m + Offset(0, b * 2.2 * k), cizgi(Colors.white, 1.6));
      } else {
        c.drawCircle(m, b * k, boya(const Color(0xCCFFFFFF)));
      }
    }
    final ky = oran(s.t, s._kayanAn, .8);
    if (ky > 0 && ky < 1 && !s.az) {
      final bas = s._kayanYer + Offset(-w * .5, w * .22) * ky, uz = Offset(w * .13, -w * .057) * sin(pi * ky);
      c
        ..drawLine(bas, bas + uz, cizgi(const Color(0x99FFFFFF), 2.5))
        ..drawCircle(bas, 3.2, boya(Colors.white));
    }
    _ay(c, o);
    _gezegen(c, o);
    _ufo(c, o);
  }

  void _ay(Canvas c, _ROlcu o) {
    final m = o.ay, r = o.gokR, z = s._tavsan.x;
    // Tavşan ayın arkasından bakar, dokununca zıplar
    hayvanBasi(c, Hayvan.tavsan, m + Offset(r * .25, -r * (.62 + max(0, z) * .75) + (s.az ? 0 : sin(s.bos * 1.6) * r * .06)), r * .46, goz: gozKirp(s.bos, 2), sallanma: s.az ? 0 : sin(s.bos * 2.4) * .08 + z * .5, egim: .16, mutlu: z.abs() > .15);
    c
      ..save()
      ..translate(m.dx, m.dy + r * .22)
      ..scale(r * (1 + .05 * z), r * (1 - .05 * z));
    c
      ..drawCircle(Offset.zero, .82, boya(const Color(0xFFFFEDB8)))
      ..drawPath(_ayGolge, boya(const Color(0xFFEBCF85)));
    for (final (x, y, b) in const [(-.34, -.1, .17), (.08, .36, .13), (.22, -.24, .1)]) {
      c.drawCircle(Offset(x, y), b, boya(const Color(0xFFEBCF85)));
    }
    c.restore();
  }

  static final _ayGolge = Path()
    ..moveTo(.35, -.742)
    ..arcToPoint(const Offset(-.3, .763), radius: const Radius.circular(.82))
    ..arcToPoint(const Offset(.35, -.742), radius: const Radius.circular(1.0), clockwise: false)
    ..close();

  void _gezegen(Canvas c, _ROlcu o) {
    c
      ..save()
      ..translate(o.gezegen.dx, o.gezegen.dy + (s.az ? 0 : sin(s.bos * .8) * 2))
      ..rotate(-.28)
      ..scale(o.gokR * .95);
    final halka = cizgi(Renk.gunes, .15);
    const oval = Rect.fromLTRB(-1.62, -.34, 1.62, .34);
    final a = s._halka;
    void boncuk(bool on) {
      for (var i = 0; i < 3; i++) {
        final f = a + i * 2.1;
        if ((sin(f) > 0) == on) c.drawCircle(Offset(1.62 * cos(f), .34 * sin(f)), .17, boya(i == 0 ? Colors.white : const Color(0xFFFFE58C)));
      }
    }

    c.drawArc(oval, pi, pi, false, halka);
    boncuk(false);
    c
      ..drawCircle(Offset.zero, 1, boya(_turuncu))
      ..save()
      ..clipPath(_birimDaire);
    // Yüzey lekeleri dönüşle birlikte kayar
    for (final (x, y, g) in const [(0.0, -.5, .5), (1.6, .1, .62), (3.1, -.15, .4), (4.3, .55, .5), (5.3, -.62, .34)]) {
      final f = (x + a * .9) % (2 * pi);
      if (cos(f) > -.2) c.drawOval(Rect.fromCenter(center: Offset(sin(f) * .95, y), width: g * max(.15, cos(f)), height: g * .5), boya(const Color(0xFFFFB871)));
    }
    c
      ..drawPath(_gezegenGolge, boya(_turuncuKoyu))
      ..restore()
      ..drawArc(oval, 0, pi, false, halka);
    boncuk(true);
    c.restore();
  }

  static final _birimDaire = Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 1));
  static final _gezegenGolge = Path()
    ..moveTo(.62, -.9)
    ..quadraticBezierTo(.75, .7, -.72, .78)
    ..lineTo(0, 1.2)
    ..lineTo(1.2, 1)
    ..lineTo(1.2, -.9)
    ..close();

  void _ufo(Canvas c, _ROlcu o) {
    final w = o.boy.width, k = o.serit * .012, z = s._ufoZip.x, isin = oran(s.t, s._isinAn + .1, 2.1);
    final m = Offset(w * .5 + (s.az ? 0 : sin(s.bos * .7) * w * .035), o.serit * .52 + (s.az ? 0 : sin(s.bos * 1.9) * 3) - z * 5);
    c
      ..save()
      ..translate(m.dx, m.dy)
      ..scale(k)
      ..rotate((s.az ? 0 : sin(s.bos * 1.1) * .07) + z * .12);
    if (isin > 0 && isin < 1) {
      // Işın küçük bir koyunu alıp yerine bırakır
      final g = min(1.0, min(isin, 1 - isin) * 6), b = sin(pi * isin);
      c.drawPath(
          Path()
            ..moveTo(-10, 8)
            ..lineTo(10, 8)
            ..lineTo(34 * g, 92 * g + 8)
            ..lineTo(-34 * g, 92 * g + 8)
            ..close(),
          boya(const Color(0x667FDCEB)));
      c
        ..save()
        ..translate(0, 92 - 62 * b)
        ..rotate(sin(isin * 20) * .25)
        ..scale(1 - .35 * b);
      if (g >= .99) koyunCiz(c, const Offset(0, 8), 34, faz: s.t * 9, adim: 1);
      c.restore();
    }
    // Uzaylı
    final el = s.az ? .2 : sin(s.t * (isin > 0 && isin < 1 ? 13 : 4)) * .35;
    c
      ..save()
      ..translate(13, -8)
      ..rotate(.55 + el)
      ..drawLine(Offset.zero, const Offset(0, -14), cizgi(const Color(0xFF58B545), 4.5))
      ..restore();
    c
      ..drawLine(const Offset(-5, -24), Offset(-8 - el * 3, -33), cizgi(const Color(0xFF58B545), 2.4))
      ..drawLine(const Offset(5, -24), Offset(8 - el * 3, -33), cizgi(const Color(0xFF58B545), 2.4))
      ..drawCircle(Offset(-8 - el * 3, -34), 3, boya(Renk.gunes))
      ..drawCircle(Offset(8 - el * 3, -34), 3, boya(Renk.gunes))
      ..drawOval(const Rect.fromLTRB(-14, -27, 14, 2), boya(const Color(0xFF8ADB6E)));
    final g = gozKirp(s.bos, 4);
    for (final x in const [-5.5, 5.5]) {
      c
        ..drawOval(Rect.fromCenter(center: Offset(x, -15), width: 8.5, height: max(1.5, 10 * g)), boya(Colors.white))
        ..drawOval(Rect.fromCenter(center: Offset(x, -14.5), width: 4.6, height: max(1, 6 * g)), boya(Renk.murekkep));
    }
    c
      ..drawArc(const Rect.fromLTRB(-4, -12, 4, -5), .2, pi - .4, false, cizgi(Renk.murekkep, 1.6))
      // Cam kubbe ve gövde
      ..drawArc(const Rect.fromLTRB(-22, -32, 22, 20), pi, pi, true, boya(const Color(0x407FDCEB)))
      ..drawOval(const Rect.fromLTRB(-36, -7, 36, 15), boya(const Color(0xFFC9D2F2)))
      ..drawPath(_ufoGolge, boya(const Color(0xFF98A4D6)))
      ..drawOval(const Rect.fromLTRB(-22, -7, 22, 3), boya(const Color(0xFFE6EBFC)));
    for (var i = 0; i < 4; i++) {
      c.drawCircle(Offset(-22.5 + i * 15, 7.2 - (i == 0 || i == 3 ? 2 : 0)), 2.9, boya(((s.bos * 3).floor() + i) % 2 == 0 ? Renk.gunes : Renk.nar));
    }
    c.restore();
  }

  static final _ufoGolge = Path()
    ..moveTo(-36, 4)
    ..quadraticBezierTo(0, 16, 36, 4)
    ..quadraticBezierTo(30, 15, 0, 15)
    ..quadraticBezierTo(-30, 15, -36, 4)
    ..close();

  // ---- Çarpma: yıldız sıraları ----

  void _siralar(Canvas c, _ROlcu o) {
    final a = s.widget.soru.a, b = s.widget.soru.b;
    for (final (i, r) in s._siralar.indexed) {
      final k = o.sira(i, a, b), g = r.gidis, z = r.zip.x * .09;
      c
        ..save()
        ..translate(k.center.dx, k.center.dy)
        ..scale(1 + z, 1 - z * .7)
        ..translate(-k.center.dx, -k.center.dy);
      final bosaldi = g != null && s.t > g + .07 * b;
      c.drawRRect(RRect.fromRectAndRadius(k, Radius.circular(k.height / 2)), boya(bosaldi || (g != null && s._kilit) ? _hapBos : _hap));
      for (var j = 0; j < b; j++) {
        if (g != null && s.t >= g + j * (s._kilit ? .018 : .07)) continue;
        // Sırayla parıldayan dalga
        final f = s.az ? 0.0 : max(0.0, sin(s.bos * 2.2 - j * .45 - i * .7) - .72) * 1.1;
        yildizCiz(c, o.yildiz(i, j, a, b), o.yildizR * (1 + f), aci: f * .9);
      }
      if (r.toplam case final v?) s.kalem.ciz(c, '$v', k.center, min(k.height * .86, 50 * o.rs), Renk.gunes, olcek: 1 + z * 1.5);
      c.restore();
    }
  }

  // ---- Çarpma: onluk ve birlik blokları ----

  void _bloklar(Canvas c, _ROlcu o) {
    final a = s.widget.soru.a, b = s.widget.soru.b, onluk = b ~/ 10, birlik = b % 10;
    for (final (i, r) in s._siralar.indexed) {
      final k = s._blokAlan(i), z = r.zip.x * .06, g = r.gidis, adim = s._blokAdim, bos = k.height - s._blokBaslik - adim * a;
      final kutu = Rect.fromLTRB(k.left, k.top + bos * .5 - 4, k.right, k.bottom - bos * .5 + 4);
      c
        ..save()
        ..translate(kutu.center.dx, kutu.center.dy)
        ..scale(1 + z, 1 - z * .7)
        ..translate(-kutu.center.dx, -kutu.center.dy)
        ..drawRRect(RRect.fromRectAndRadius(kutu, Radius.circular(min(22, k.width * .2))), boya(g == null ? _hap : _hapBos));
      s.kalem.ciz(c, '$a × ${s._tekBlok && s.widget.ipucu ? '$onluk onluk' : (i == 0 ? onluk * 10 : birlik)}', Offset(k.center.dx, kutu.top + s._blokBaslik * .52), min(s._blokBaslik * .62, 34), Colors.white, enCok: k.width - 14);
      for (var j = 0; j < a; j++) {
        if (g != null && s.t >= g + j * (s._kilit ? .018 : .07)) continue;
        final m = s._blokSatir(i, j), f = s.az ? 0.0 : max(0.0, sin(s.bos * 2.2 - j * .5 - i) - .7) * .5;
        if (i == 0) {
          final en = min((k.width - 16) / onluk, 92.0);
          for (var n = 0; n < onluk; n++) {
            _cubukCiz(c, Offset(m.dx + (n - (onluk - 1) / 2) * en, m.dy), en * .88, adim * .72 * (1 + f));
          }
        } else {
          final en = min((k.width - 14) / birlik, adim * .95), yr = min(en * .44, adim * .36);
          for (var n = 0; n < birlik; n++) {
            final p = Offset(m.dx + (n - (birlik - 1) / 2) * en, m.dy);
            yr < 5 ? c.drawCircle(p, yr * (1 + f), boya(Renk.gunes)) : yildizCiz(c, p, yr * (1 + f));
          }
        }
      }
      if (r.toplam != null) {
        final alt = Offset(k.center.dx, ara(kutu.top + s._blokBaslik, kutu.bottom, .46));
        s.kalem.ciz(c, s._tekBlok && !s._kilit ? s._blokYazi : '${r.deger}', alt, min(k.width * .42, 62), Renk.gunes, enCok: k.width - 16, olcek: 1 + z * 2);
      }
      c.restore();
    }
  }

  /// Onluk: on bölmeli yakıt çubuğu
  void _cubukCiz(Canvas c, Offset m, double en, double boy) {
    final r = Rect.fromCenter(center: m, width: en, height: boy);
    c
      ..drawRRect(RRect.fromRectAndRadius(r, Radius.circular(boy * .36)), boya(Renk.gunes))
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(r.left, r.bottom - boy * .3, r.right, r.bottom), Radius.circular(boy * .15)), boya(const Color(0xFFF0AE12)));
    s.kalem.ciz(c, '10', m, min(boy * .92, 30), Renk.murekkep, enCok: en * .86);
  }

  // ---- Büyük roket ----

  void _rampa(Canvas c, _ROlcu o) {
    final m = o.egzoz, k = o.rs;
    c
      ..drawOval(Rect.fromCenter(center: m.translate(0, 15 * k), width: 150 * k, height: 22 * k), boya(const Color(0xFF2F2379)))
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: m.translate(0, 7 * k), width: 112 * k, height: 13 * k), Radius.circular(6 * k)), boya(const Color(0xFF98A4D6)))
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: m.translate(0, 3.5 * k), width: 112 * k, height: 7 * k), Radius.circular(3.5 * k)), boya(const Color(0xFFC9D2F2)));
    for (var i = 0; i < 5; i++) {
      c.drawCircle(m.translate((-44 + i * 22) * k, 9 * k), 2.6 * k, boya(((s.bos * 2.5).floor() + i) % 3 == 0 || s._alev > 0 ? Renk.gunes : Renk.nar));
    }
  }

  void _roket(Canvas c, _ROlcu o) {
    final y = s._yukselme, k = o.rs;
    if (y > 1.15) return;
    final e = (s._roketZip.x * .1).clamp(-.16, .2), gerilme = s.az ? 0.0 : s._alev * (y > 0 ? .07 : -.05);
    final nefes = s.az || s._kilit ? 0.0 : sin(s.bos * 2.1) * .007;
    c
      ..save()
      ..translate(o.roket.dx, o.egzoz.dy - y * o.boy.height - max(0, s._roketZip.x) * 16 * k)
      ..rotate(s._roketEgim.x * .07 + (s.az || s._kilit ? 0 : sin(s.bos * 1.3) * .008))
      ..scale(k * (1 - (e + gerilme) * .6), k * (1 + e + gerilme + nefes))
      ..translate(-60, -268);
    if (s._alev > 0) {
      final f = s._alev * (s.az ? 1 : .88 + .16 * sin(s.t * 47) + .08 * sin(s.t * 31));
      c
        ..save()
        ..translate(60, 262)
        ..scale(.9 + .2 * f, f * (y > 0 ? 1.3 : .62))
        ..translate(-60, -268)
        ..drawPath(_alevDis, boya(_turuncu))
        ..drawPath(_alevIc, boya(Renk.gunes))
        ..restore();
    }
    c
      ..drawPath(_kanat, boya(Renk.nar))
      ..drawPath(_kanatGolge, boya(Renk.narKoyu))
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(36, 258, 84, 273), const Radius.circular(4)), boya(Renk.murekkep))
      ..drawPath(_govde, boya(Colors.white))
      ..drawPath(_govdeGolge, boya(Renk.golge))
      ..drawPath(_burun, boya(Renk.nar))
      ..drawPath(_burunGolge, boya(Renk.narKoyu))
      ..drawCircle(const Offset(60, 112), 29, boya(Renk.murekkep))
      ..drawCircle(const Offset(60, 112), 22, boya(Renk.denizAcik));
    final d = s._dogruAn == null ? -1.0 : s.t - s._dogruAn!;
    if (d > .8) {
      final g = s.az ? 1.0 : Curves.easeOutBack.transform(oran(d, .8, .25));
      c
        ..save()
        ..clipPath(_camYol);
      hayvanBasi(c, hayvanOlarak(s.widget.tur), Offset(60, 117 + 26 * (1 - g)), 17.5, goz: gozKirp(s.t, 1), mutlu: true, sallanma: s.az ? 0 : sin(s.t * 9) * .1);
      c.restore();
    }
    c
      ..drawArc(const Rect.fromLTRB(43, 95, 77, 129), pi * 1.08, pi * .36, false, cizgi(Colors.white, 5))
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(25, 232, 95, 244), const Radius.circular(3)), boya(Renk.nar));
    _depo(c);
    c.restore();
  }

  /// Yakıt deposu: dalgalanan seviye ve içindeki ara toplam
  void _depo(Canvas c) {
    c
      ..drawRRect(_depoDis, boya(Renk.murekkep))
      ..save()
      ..clipRRect(_depoIc)
      ..drawRRect(_depoIc, boya(const Color(0xFF3B4C86)));
    final v = s._seviye.x.clamp(0.0, 1.05), ust = 218 - 64 * v;
    if (v > .005) {
      final yol = Path()..moveTo(20, 222);
      for (var x = 20.0; x <= 100; x += 8) {
        yol.lineTo(x, ust + (s.az ? 0 : sin(x * .13 + s.bos * 4) * (1.6 + s._roketEgim.x.abs() * 5)) + (x - 60) * -s._roketEgim.x * .2);
      }
      yol
        ..lineTo(100, 222)
        ..close();
      c.drawPath(yol, boya(const Color(0xFFE07A12)));
      if (!s.az) {
        for (var i = 0; i < 4; i++) {
          final f = (s.bos * (.5 + i * .13) + i * .31) % 1;
          if (f < v) c.drawCircle(Offset(34.0 + i * 17, 216 - 62 * f), 2.4, boya(const Color(0xFFFFC46B)));
        }
      }
    }
    c.restore();
    s.kalem.ciz(c, s._tekBlok && !s._kilit && s._toplam > 0 ? '${s._toplam ~/ 10}×10' : '${s._toplam}', const Offset(60, 186.5), 38, Colors.white, enCok: 52, olcek: 1 + s._sayiNabiz.x * .35);
  }

  static final _depoDis = RRect.fromRectAndRadius(const Rect.fromLTRB(24, 149, 96, 223), const Radius.circular(18));
  static final _depoIc = RRect.fromRectAndRadius(const Rect.fromLTRB(28.5, 153.5, 91.5, 218.5), const Radius.circular(14));
  static final _camYol = Path()..addOval(Rect.fromCircle(center: const Offset(60, 112), radius: 22));
  static final _alevDis = Path()
    ..moveTo(28, 268)
    ..relativeQuadraticBezierTo(18, 74, 32, 84)
    ..relativeQuadraticBezierTo(14, -10, 32, -84)
    ..close();
  static final _alevIc = Path()
    ..moveTo(42, 268)
    ..relativeQuadraticBezierTo(10, 44, 18, 52)
    ..relativeQuadraticBezierTo(8, -8, 18, -52)
    ..close();
  static final _kanat = Path()
    ..moveTo(18, 180)
    ..lineTo(-8, 236)
    ..lineTo(-4, 260)
    ..lineTo(30, 238)
    ..close()
    ..moveTo(102, 180)
    ..lineTo(128, 236)
    ..lineTo(124, 260)
    ..lineTo(90, 238)
    ..close();
  static final _kanatGolge = Path()
    ..moveTo(128, 236)
    ..lineTo(124, 260)
    ..lineTo(90, 238)
    ..lineTo(104, 226)
    ..close()
    ..moveTo(-8, 236)
    ..lineTo(-4, 260)
    ..lineTo(30, 238)
    ..lineTo(22, 228)
    ..close();
  static final _govde = Path()
    ..moveTo(60, 0)
    ..relativeQuadraticBezierTo(52, 60, 46, 180)
    ..relativeQuadraticBezierTo(-2, 54, -14, 88)
    ..lineTo(28, 268)
    ..relativeQuadraticBezierTo(-12, -34, -14, -88)
    ..quadraticBezierTo(8, 60, 60, 0)
    ..close();
  static final _govdeGolge = Path()
    ..moveTo(60, 0)
    ..relativeQuadraticBezierTo(52, 60, 46, 180)
    ..relativeQuadraticBezierTo(-2, 54, -14, 88)
    ..lineTo(66, 268)
    ..relativeQuadraticBezierTo(30, -120, -6, -268)
    ..close();
  static final _burun = Path()
    ..moveTo(60, 0)
    ..relativeQuadraticBezierTo(22, 26, 33, 62)
    ..relativeQuadraticBezierTo(-33, -12, -66, 0)
    ..quadraticBezierTo(38, 26, 60, 0)
    ..close();
  static final _burunGolge = Path()
    ..moveTo(60, 0)
    ..relativeQuadraticBezierTo(22, 26, 33, 62)
    ..relativeQuadraticBezierTo(-9, -3.5, -18, -5)
    ..quadraticBezierTo(74, 26, 60, 0)
    ..close();

  // ---- Bölme ----

  void _yigin(Canvas c, _ROlcu o) {
    final y = o.yigin, z = s._yiginZip.x, kaldi = s._yiginda;
    final d = s._dogruAn == null ? 0.0 : oran(s.t, s._dogruAn! + .35, .3);
    if (d >= 1) return;
    c
      ..save()
      ..translate(y.center.dx, y.bottom)
      ..scale((1 + z * .03) * (1 - d), (1 - z * .05) * (1 - d))
      ..translate(-y.center.dx, -y.bottom);
    if (s._tekTek) {
      final r = s._yiginR, en = s._taban * r * 2.05 + r * 2, mx = y.left + y.width * .38;
      c
        ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(mx, y.bottom - r * .1), width: en, height: r * 1.1), Radius.circular(r * .55)), boya(_hap))
        ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(mx, y.bottom + r * .22), width: en, height: r * .46), Radius.circular(r * .23)), boya(_hapBos));
      for (var i = 0; i < kaldi; i++) {
        final f = s.az ? 0.0 : max(0.0, sin(s.bos * 2 - i * .6) - .75) * .9;
        yildizCiz(c, s._yiginYildiz(i), r * .92 * (1 + f), aci: (i % 5 - 2) * .1 + f);
      }
      final n = Offset(min(y.right - y.width * .125, mx + en / 2 + y.width * .14), y.bottom - y.height * .4);
      _rozet(c, n, '$kaldi', min(y.height * .46, 58));
    } else {
      final k = s._cubuk, b = s.widget.soru.b, oran_ = kaldi / s.widget.soru.a, en = k.width / b;
      for (var j = 0; j < b; j++) {
        final p = RRect.fromRectAndRadius(Rect.fromLTWH(k.left + en * j + 1.5, k.top, en - 3, k.height), Radius.circular(min(12, en * .24)));
        c
          ..drawRRect(p, boya(_hapBos))
          ..save()
          ..clipRRect(p);
        final ust = k.bottom - k.height * oran_;
        c
          ..drawRect(Rect.fromLTRB(p.left, ust + (s.az || oran_ == 0 ? 0 : sin(s.bos * 3 + j) * 1.5), p.right, k.bottom + 2), boya(Renk.gunes))
          ..drawRect(Rect.fromLTRB(p.left, max(ust, k.bottom - k.height * .22), p.right, k.bottom + 2), boya(const Color(0xFFF0AE12)))
          ..restore();
        if (oran_ > .6) {
          final yr = min(en * .27, k.height * .27) * (s.az ? 1 : 1 + .08 * sin(s.bos * 3 + j));
          c
            ..save()
            ..translate(p.center.dx, k.center.dy)
            ..rotate(s.az ? 0 : sin(s.bos * 2 + j) * .14)
            ..scale(yr)
            ..drawPath(birimYildiz, boya(Colors.white))
            ..restore();
        }
      }
      _rozet(c, Offset(y.center.dx, y.top + y.height * .26), '$kaldi', min(y.height * .44, 60));
    }
    c.restore();
  }

  /// Kalan yıldız sayısı
  void _rozet(Canvas c, Offset m, String metin, double boy) {
    final g = s.kalem.genislik(metin, boy * .8), en = g + boy * 1.25, r = Rect.fromCenter(center: m, width: en, height: boy);
    c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(boy / 2)), boya(Colors.white));
    yildizCiz(c, Offset(r.left + boy * .5, m.dy), boy * .27);
    s.kalem.ciz(c, metin, Offset(r.left + boy * .87 + g / 2, m.dy), boy * .8, Renk.murekkep);
  }

  static const _miniRenk = [(Renk.nar, Renk.narKoyu), (Renk.deniz, Color(0xFF0E7C92)), (Renk.gunes, Color(0xFFE0A200)), (Renk.yaprak, Renk.yaprakKoyu), (Color(0xFFFF8FB1), Color(0xFFDB6489)), (Renk.turuncu, Color(0xFFC96815))];

  void _miniler(Canvas c, _ROlcu o) {
    final b = s._miniler.length, k = o.ms;
    for (final (j, m) in s._miniler.indexed) {
      final yer = o.mini(j, b), y = s._miniYukselme(j);
      // Raftaki yıldızlar
      if (s._tekTek) {
        final kac = s._kilit ? (1 - oran(s.t, s._dogruAn! + .95, .4)) : 1.0;
        for (var n = 0; n < s._gelen[j]; n++) {
          final f = s.az ? 0.0 : sin(s.bos * 3 + n + j) * .05;
          yildizCiz(c, o.raf(j, n, b), o.rafR * .88 * (1 + f) * kac);
        }
      }
      if (y > 1.1) continue;
      final e = (m.zip.x * .11).clamp(-.2, .24), f = s.az ? 0.0 : sin(s.bos * 2 + j * 1.3);
      c.drawOval(Rect.fromCenter(center: yer, width: 46 * k * (1 - min(1, y * 3)), height: 8 * k), boya(const Color(0x552A1F6E)));
      c
        ..save()
        ..translate(yer.dx, yer.dy - y * o.boy.height - (max(0, m.zip.x) * 12 + 3) * k)
        ..rotate(f * .022 * (y > 0 ? 0 : 1))
        ..scale(k * (1 - e * .6), k * (1 + e + f * .008));
      if (s._alev > 0) {
        final a = s._alev * (s.az ? 1 : .85 + .2 * sin(s.t * 44 + j));
        c
          ..save()
          ..scale(1, a)
          ..drawPath(_miniAlev, boya(_turuncu))
          ..drawPath(_miniAlevIc, boya(Renk.gunes))
          ..restore();
      }
      final (r1, r2) = _miniRenk[j % _miniRenk.length];
      c
        ..drawPath(_miniKanat, boya(r1))
        ..drawPath(_miniKanatGolge, boya(r2))
        ..drawPath(_miniGovde, boya(Colors.white))
        ..drawPath(_miniGolge, boya(Renk.golge))
        ..drawPath(_miniBurun, boya(r1))
        ..drawPath(_miniBurunGolge, boya(r2))
        ..drawCircle(const Offset(0, -53), 12.5, boya(Renk.murekkep))
        ..drawCircle(const Offset(0, -53), 9.8, boya(Renk.denizAcik));
      if (m.bas.x > .03) {
        c
          ..save()
          ..clipPath(_miniCam);
        hayvanBasi(c, s._yolcular[j % s._yolcular.length], Offset(0, -51 + 18 * (1 - m.bas.x)), 8.2, goz: gozKirp(s.t, j + 1), mutlu: true, sallanma: f * .1);
        c.restore();
      }
      final v = s._gelen[j];
      s.kalem.ciz(c, v == 0 ? '?' : '$v', const Offset(0, -24), 30, v == 0 ? const Color(0xFF8C97BF) : Renk.murekkep, enCok: 36, olcek: 1 + m.zip.x * .2);
      c.restore();
    }
  }

  static final _miniCam = Path()..addOval(Rect.fromCircle(center: const Offset(0, -53), radius: 9.8));
  static final _miniGovde = Path()
    ..moveTo(0, -94)
    ..cubicTo(30, -70, 30, -28, 17, -4)
    ..quadraticBezierTo(0, 0, -17, -4)
    ..cubicTo(-30, -28, -30, -70, 0, -94)
    ..close();
  static final _miniGolge = Path()
    ..moveTo(0, -94)
    ..cubicTo(30, -70, 30, -28, 17, -4)
    ..quadraticBezierTo(12, -2.6, 7, -2.2)
    ..cubicTo(20, -30, 18, -70, 0, -94)
    ..close();
  static final _miniBurun = Path()
    ..moveTo(0, -94)
    ..quadraticBezierTo(13, -84, 18.5, -70)
    ..quadraticBezierTo(0, -76, -18.5, -70)
    ..quadraticBezierTo(-13, -84, 0, -94)
    ..close();
  static final _miniBurunGolge = Path()
    ..moveTo(0, -94)
    ..quadraticBezierTo(13, -84, 18.5, -70)
    ..lineTo(11, -72)
    ..quadraticBezierTo(8, -84, 0, -94)
    ..close();
  static final _miniKanat = Path()
    ..moveTo(-20, -34)
    ..quadraticBezierTo(-33, -24, -31, 0)
    ..lineTo(-14, -8)
    ..close()
    ..moveTo(20, -34)
    ..quadraticBezierTo(33, -24, 31, 0)
    ..lineTo(14, -8)
    ..close();
  static final _miniKanatGolge = Path()
    ..moveTo(31.5, -12)
    ..lineTo(31, 0)
    ..lineTo(14, -8)
    ..lineTo(16, -14)
    ..close();
  static final _miniAlev = Path()
    ..moveTo(-14, -4)
    ..quadraticBezierTo(-8, 24, 0, 32)
    ..quadraticBezierTo(8, 24, 14, -4)
    ..close();
  static final _miniAlevIc = Path()
    ..moveTo(-7, -3)
    ..quadraticBezierTo(-4, 13, 0, 18)
    ..quadraticBezierTo(4, 13, 7, -3)
    ..close();

  // ---- Uçan yakıt ----

  void _ucuslar(Canvas c) {
    for (final u in s._ucuslar) {
      if (s.t < u.basla) continue;
      final k = oran(s.t, u.basla, u.sure), q = Curves.easeInOut.transform(k), uz = (u.p1 - u.p0).distance;
      final m = Offset.lerp(u.p0, u.p1, q)! - Offset(0, sin(pi * k) * uz * .28 * u.kavis);
      final b = u.boyut * ara(1, u.sonBoyut, q) * (1 + .25 * sin(pi * k));
      switch (u.tip) {
        case _Yakit.yildiz:
          yildizCiz(c, m, b, aci: k * 5);
        case _Yakit.onluk:
          _cubukCiz(c, m, b * 3, b * 1.3);
        case _Yakit.birlik:
          for (final x in const [-1.0, 0.0, 1.0]) {
            yildizCiz(c, m + Offset(x * b * .8, x * x * b * .3), b * .42, aci: k * 5);
          }
        case _Yakit.paket:
          yildizCiz(c, m, b * 1.12, aci: sin(k * pi) * .5);
          s.kalem.ciz(c, '+${u.metin}', m + Offset(0, b * .08), b * .78, Renk.murekkep, enCok: b * 1.25);
      }
    }
  }

  // ---- Yakıt bidonları (seçenekler) ----

  void _bidonlar(Canvas c, _ROlcu o, double d) {
    final n = s._bidonlar.length;
    for (final ust in const [false, true]) {
      for (final (i, b) in s._bidonlar.indexed) {
        if ((i == s._secilen) != ust) continue;
        final r = o.bidon(i, n);
        var m = r.center, olcek = 1.0, aci = b.egim.x * .09, akan = 0.0;
        if (d >= 0 && i == s._secilen) {
          // Depoya uçar, eğilip boşalır
          final hedef = s._bolme ? Offset(o.boy.width / 2, r.center.dy) : o.depo + Offset(62 * o.rs, -46 * o.rs);
          final k = Curves.easeInOut.transform(oran(d, .02, .34)), bit = oran(d, .66, .22);
          m = Offset.lerp(m, hedef, k)! - Offset(0, sin(pi * k) * r.height * .35);
          olcek = ara(1, s._bolme ? 1.12 : .62, k) * (1 - Curves.easeInBack.transform(bit).clamp(-.2, 1));
          aci = s._bolme ? sin(d * 14) * .06 : -1.75 * Curves.easeInOut.transform(oran(d, .26, .2));
          akan = s._bolme ? 0 : oran(d, .36, .12) * (1 - bit);
        } else if (d >= 0) {
          m += Offset(0, Curves.easeInBack.transform(oran(d, .05 + .07 * i, .4)) * r.height * 1.5);
        } else if (!s.az) {
          m += Offset(0, sin(s.bos * 1.8 + i * 1.4) * 1.6);
        }
        if (olcek <= .02) continue;
        if (akan > 0) {
          c.drawLine(m + Offset(-r.width * .3 * olcek, 0), o.depo + Offset(18 * o.rs, 0), cizgi(const Color(0xFFE07A12), 9 * o.rs));
        }
        final z = b.zip.x * .09;
        c
          ..save()
          ..translate(m.dx, m.dy + r.height * .5 * olcek)
          ..rotate(aci)
          ..scale(olcek * (1 - z * .6), olcek * (1 + z))
          ..translate(0, -r.height * .5);
        _bidon(c, r.size, '${b.deger}', b, i);
        c.restore();
      }
    }
  }

  void _bidon(Canvas c, Size b, String metin, _Bidon d, int i) {
    final w = b.width, h = b.height, kafa = h * .17, ust = -h / 2 + kafa, yr = Radius.circular(min(w, h) * .24), alt = h / 2 - 7;
    // Sap ve ağız
    c
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(-w * .3, ust - kafa * .72, w * .12, ust + kafa), Radius.circular(kafa * .6)), cizgi(Renk.golge, kafa * .44))
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(w * .22, ust - kafa * .8, w * .4, ust + kafa * .6), Radius.circular(kafa * .25)), boya(Renk.nar))
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(w * .19, ust - kafa * .85, w * .43, ust - kafa * .35), Radius.circular(kafa * .25)), boya(Renk.narKoyu));
    final govde = RRect.fromRectAndRadius(Rect.fromLTRB(-w / 2, ust, w / 2, alt), yr);
    c
      ..drawRRect(govde.shift(const Offset(0, 7)), boya(const Color(0xFF2A1F6E)))
      ..drawRRect(govde, boya(Colors.white))
      ..save()
      ..clipRRect(govde);
    // Dipte çalkalanan yakıt
    final su = alt - (alt - ust) * .2, g = 2 + d.calkanti.x.abs() * 14, yol = Path()..moveTo(-w / 2, alt + 2);
    for (var k = 0; k <= 10; k++) {
      final x = -w / 2 + w * k / 10;
      yol.lineTo(x, su + (s.az ? 0 : sin(k * .9 + s.bos * 3 + i * 2) * min(g, 8)) + x * d.egim.x * .12);
    }
    yol
      ..lineTo(w / 2, alt + 2)
      ..close();
    c
      ..drawPath(yol, boya(_turuncu))
      ..restore();
    s.kalem.ciz(c, metin, Offset(0, ara(ust, su, .53)), min((su - ust) * .98, w * .5), Renk.murekkep, enCok: w * .86);
  }

  // ---- Geri sayım ve el ----

  void _sayim(Canvas c, _ROlcu o, double d) {
    final k = (d - _RoketSahnesiState._sayimBas) / _RoketSahnesiState._sayimAdim;
    if (k < 0 || k >= 3) return;
    final f = k - k.floor(), m = s._bolme ? Offset(o.boy.width / 2, o.bidonUst + o.bidonH * .45) : Offset(o.panel.center.dx, o.panel.center.dy);
    final b = s.az ? 1.0 : Curves.easeOutBack.transform(min(1, f * 2.4)) * (1 - max(0, f - .8) * 2);
    final boy = min(o.bidonH * (s._bolme ? 1.0 : 1.35), o.boy.width * .34);
    c.drawCircle(m, boy * .62 * b, boya(Renk.nar));
    s.kalem.ciz(c, '${3 - k.floor()}', m, boy, Colors.white, olcek: max(.01, b));
  }

  void _el(Canvas c, _ROlcu o) {
    final bas = s._elAn;
    if (bas == null || s._kilit) return;
    Offset? m;
    if (s._bolme) {
      if (s._planlanan > 0) m = s._tekTek ? Offset(o.yigin.left + o.yigin.width * .38, o.yigin.bottom - o.yigin.height * .4) : s._cubuk.center;
    } else {
      final i = s._siralar.indexWhere((e) => e.gidis == null);
      if (i >= 0) m = s._blok ? s._blokAlan(i).center : o.sira(i, s.widget.soru.a, s.widget.soru.b).center;
    }
    if (m == null) return;
    final b = s.az ? 1.0 : pow(sin((s.t - bas) * 4).abs(), 2).toDouble();
    elCiz(c, m, max(38, min(o.boy.width * .12, 64)), b);
  }
}
