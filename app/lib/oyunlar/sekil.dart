// Şekil bahçesi: yüzlü şekiller bulunur, kenar ve köşeler dokunarak sayılır, çevre hesaplanır.

import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../cekirdek/ses.dart';
import '../cekirdek/sorular.dart';
import '../cekirdek/tema.dart';
import '../karakterler/efektler.dart';
import '../karakterler/karakter.dart';
import 'balon_ortak.dart';
import 'sahne.dart';
import 'secenekler.dart';

const _renkler = [
  (Renk.nar, Renk.narKoyu),
  (Color(0xFF2A9FE8), Color(0xFF1579B8)),
  (Renk.gunes, Renk.gunesKoyu),
  (Renk.yaprak, Renk.yaprakKoyu),
  (Color(0xFFFF9A3D), Color(0xFFD96F17)),
  (Color(0xFFE86AA6), Color(0xFFC0457F)),
  (Color(0xFF17A9C4), Color(0xFF0F7F95)),
  (Renk.gece, Renk.geceKoyu),
];

class SekilSahnesi extends Sahne {
  const SekilSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<SekilSahnesi> createState() => _SekilSahnesiState();
}

class _SekilSahnesiState extends State<SekilSahnesi> with SingleTickerProviderStateMixin, SahneSaati {
  late final _gorev = SekilGorevi.values[widget.soru.b];
  late final _aranan = Sekil.values[widget.soru.a];
  late final List<Sekil> _sekiller = _gorev == SekilGorevi.bul ? [for (final i in widget.soru.dizi) Sekil.values[i]] : [_aranan];
  late final _boy = [for (var i = 0; i < _sekiller.length; i++) Yay(x: -.3 * i, hedef: 1, sert: 130, sonum: 11)];
  late final _sars = [for (final _ in _sekiller) Yay(sert: 420, sonum: 9)];
  late final _don = [for (final _ in _sekiller) Yay(sert: 60, sonum: 8)];
  late final int _tohum = widget.soru.dizi.fold(widget.soru.a + 7, (t, x) => (t * 31 + x) & 0xFFFF);
  final _bulunan = <int>{};

  /// Dokunularak sayılan kenar ya da köşeler, sayılış sırasıyla
  final _sayilan = <int>[];
  bool _bitti = false;
  double _ipucuT = 0;

  @override
  bool get suruyor => [..._boy, ..._sars, ..._don].any((y) => !y.durgun) || (widget.ipucu && _ipucuT < 4);

  @override
  void adim(double dt) {
    for (final y in [..._boy, ..._sars, ..._don]) {
      y.adim(dt);
    }
    if (widget.ipucu) _ipucuT += dt;
  }

  @override
  void didUpdateWidget(SekilSahnesi o) {
    super.didUpdateWidget(o);
    if (widget.ipucu != o.ipucu) uyandir();
  }

  void _dokun(int i) {
    if (_bitti || _bulunan.contains(i)) return;
    HapticFeedback.lightImpact();
    if (_sekiller[i] != _aranan) {
      _sars[i].v = 46;
      uyandir();
      widget.onYanit(false);
      return;
    }
    setState(() => _bulunan.add(i));
    _boy[i].v = 5;
    if (!_aranan.cisim && !_aranan.aci) _don[i].hedef = 2 * pi;
    Ses.cal(Efekt.pat, ses: .6);
    uyandir();
    if (_bulunan.length == widget.soru.cevap) {
      _bitti = true;
      widget.onYanit(true);
    } else {
      Ses.konus('${_bulunan.length}');
    }
  }

  void _say(int i) {
    if (_bitti) return;
    HapticFeedback.selectionClick();
    setState(() => _sayilan.contains(i) ? null : _sayilan.add(i));
    _boy[0].v = 1.2;
    Ses.cal(Efekt.dokun, ses: .5);
    Ses.konus('${_sayilan.indexOf(i) + 1}');
    uyandir();
  }

  void _yanit(bool d) {
    if (d) {
      setState(() => _bitti = true);
      _boy[0].v = 5;
    } else {
      _sars[0].v = 30;
      _ipucuT = 0;
    }
    uyandir();
    widget.onYanit(d);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, k) {
        final b = k.biggest;
        return AnimatedBuilder(
          animation: kare,
          builder: (_, _) => Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: CustomPaint(painter: _BahceCizer(this))),
              if (_gorev == SekilGorevi.bul) ..._bul(b) else ..._tek(b),
            ],
          ),
        );
      });

  List<Widget> _bul(Size b) {
    final n = _sekiller.length, kar = min(b.height * .22, 96.0), ust = 6.0, alan_ = Size(b.width - 16, b.height - ust - kar * .75);
    // Hücreleri kareye en yakın yapan sütun sayısı
    final sut = [for (var s = 2; s <= n; s++) s].reduce((a, c) {
      double boy(int s) => min(alan_.width / s, alan_.height / (n / s).ceil());
      return boy(c) > boy(a) ? c : a;
    });
    final sat = (n / sut).ceil(), h = Size(alan_.width / sut, alan_.height / sat), cap = min(h.width, h.height) * .84;
    final r = Random(_tohum);
    return [
      for (var i = 0; i < n; i++)
        Builder(builder: (_) {
          final satir = i ~/ sut, sonda = n - satir * sut, kac = min(sut, sonda);
          final m = Offset(8 + alan_.width / 2 + (i % sut - (kac - 1) / 2) * h.width, ust + h.height * (satir + .5)) +
              Offset((r.nextDouble() - .5) * (h.width - cap), (r.nextDouble() - .5) * (h.height - cap)) +
              Offset(0, 3.5 * sin(zaman * 1.6 + i * 1.9) * canli);
          return Positioned(
            left: m.dx - cap / 2 + _sars[i].x,
            top: m.dy - cap / 2,
            child: Semantics(
              button: true,
              label: 'Şekil ${i + 1}',
              excludeSemantics: true,
              onTap: () => _dokun(i),
              child: GestureDetector(
                key: ValueKey('sekil_$i'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _dokun(i),
                child: CustomPaint(size: Size.square(cap), painter: _SekilCizer(this, i, (r.nextDouble() - .5) * .5)),
              ),
            ),
          );
        }),
      Positioned(left: 10, bottom: -kar * .12, child: Karakter(tur: widget.tur, kiyafet: widget.kiyafet, ruh: _bitti ? Ruh.dans : Ruh.bosta, boyut: kar)),
      if (!_bitti || _bulunan.isNotEmpty)
        Positioned(
          right: 14,
          bottom: 10,
          child: Row(children: [
            for (var i = 0; i < widget.soru.cevap; i++)
              Padding(padding: const EdgeInsets.only(left: 4), child: Icon(Icons.star_rounded, size: 34, color: i < _bulunan.length ? Renk.gunes : Colors.white.withValues(alpha: .65))),
          ]),
        ),
      if (_bitti) Positioned.fill(child: Center(child: Patlama(boyut: min(b.width, 420), sekil: ParcacikSekli.yildiz))),
    ];
  }

  List<Widget> _tek(Size b) {
    final dugme = (b.height * .2).clamp(56.0, 84.0), cap = min(b.width * .74, b.height - dugme - 46).clamp(110.0, 460.0), m = Offset(b.width / 2, (b.height - dugme - 18) / 2);
    final k = _koseler(_aranan, cap * .42, en: _en, boy: _boyu), kenar = _gorev == SekilGorevi.kenar, sayilir = _gorev != SekilGorevi.cevre;
    Offset nokta(int i) => kenar ? (k[i] + k[(i + 1) % k.length]) / 2 : k[i];
    final kar = min(cap * .34, (b.width - cap) * .9).clamp(54.0, 120.0);
    return [
      Positioned(left: 4, bottom: dugme + 12, child: Karakter(tur: widget.tur, kiyafet: widget.kiyafet, ruh: _bitti ? Ruh.mutlu : Ruh.dusunuyor, boyut: kar)),
      Positioned(left: m.dx - cap / 2 + _sars[0].x, top: m.dy - cap / 2, child: IgnorePointer(child: CustomPaint(size: Size.square(cap), painter: _SekilCizer(this, 0, 0)))),
      if (sayilir)
        for (var i = 0; i < k.length; i++)
          Positioned(
            left: m.dx + nokta(i).dx - 29,
            top: m.dy + nokta(i).dy - 29,
            child: Semantics(
              button: true,
              label: '${kenar ? 'Kenar' : 'Köşe'} ${i + 1}',
              excludeSemantics: true,
              onTap: () => _say(i),
              child: GestureDetector(
                key: ValueKey('say_$i'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _say(i),
                child: SizedBox.square(
                  dimension: 58,
                  child: Center(
                    child: AnimatedScale(
                      scale: _sayilan.contains(i) ? 1 : 0,
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.elasticOut,
                      child: Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Renk.murekkep, width: 3)),
                        child: Text('${_sayilan.indexOf(i) + 1}', style: yazi(24, satir: 1)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          )
      else
        for (var i = 0; i < 4; i++)
          Positioned(
            left: m.dx + nokta2(k, i).dx - 45,
            top: m.dy + nokta2(k, i).dy - 20,
            child: Container(
              width: 90,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: widget.ipucu && !_bitti && (_ipucuT * 1.3).floor() % 4 == i && _ipucuT < 9 ? Renk.gunes : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Renk.murekkep, width: 2.5),
              ),
              child: Text('${widget.soru.dizi[i.isEven ? 0 : 1]} cm', style: yazi(21, satir: 1)),
            ),
          ),
      Positioned(left: 8, right: 8, bottom: 8, child: SecenekSirasi(secenekler: widget.soru.secenekler, cevap: widget.soru.cevap, onYanit: _yanit, boy: dugme)),
      if (_bitti) Positioned(left: m.dx - 160, top: m.dy - 160, child: const Patlama(boyut: 320, sekil: ParcacikSekli.yildiz)),
    ];
  }

  Offset nokta2(List<Offset> k, int i) => (k[i] + k[(i + 1) % 4]) / 2;

  /// Çevre sorusunda dikdörtgenin gerçek oranı (çok uzamasın)
  double get _en => _gorev == SekilGorevi.cevre ? 1.0 : .95;
  double get _boyu => _gorev == SekilGorevi.cevre ? (widget.soru.dizi[1] / widget.soru.dizi[0]).clamp(.45, 1.0) : .6;
}

/// Düz şeklin köşeleri, merkeze göre
List<Offset> _koseler(Sekil s, double r, {double en = .95, double boy = .6}) => switch (s) {
      Sekil.ucgen => [Offset(0, -r), Offset(r, r * .78), Offset(-r, r * .78)],
      Sekil.kare => [Offset(-r * .84, -r * .84), Offset(r * .84, -r * .84), Offset(r * .84, r * .84), Offset(-r * .84, r * .84)],
      Sekil.dikdortgen => [Offset(-r * en, -r * boy * en), Offset(r * en, -r * boy * en), Offset(r * en, r * boy * en), Offset(-r * en, r * boy * en)],
      Sekil.besgen || Sekil.altigen => [for (var i = 0; i < s.kenar; i++) kutup(-pi / 2 + i * 2 * pi / s.kenar, r)],
      _ => const [],
    };

class _SekilCizer extends CustomPainter {
  _SekilCizer(this.s, this.i, this.aci);
  final _SekilSahnesiState s;
  final int i;
  final double aci;

  @override
  void paint(Canvas c, Size z) {
    final x = s._sekiller[i], tek = s._gorev != SekilGorevi.bul, r = z.width * (tek ? .42 : .44), t = s.zaman * s.canli;
    final (renk, koyu) = _renkler[(s._tohum + i * 3) % _renkler.length];
    final bulundu = s._bulunan.contains(i) || (tek && s._bitti), b = max(0.0, s._boy[i].x);
    // Aranan şekiller yanlıştan sonra usulca kıpırdar
    final ima = s.widget.ipucu && !tek && x == s._aranan && !bulundu ? .07 * sin(s._ipucuT * 6) : 0.0;
    c
      ..translate(z.width / 2, z.height / 2)
      ..scale(b * (1 + ima));
    if (bulundu && !tek) c.drawCircle(Offset.zero, r * 1.12, boya(const Color(0x8CFFFFFF)));
    c
      ..save()
      ..rotate((tek ? 0 : (x.cisim ? aci * .3 : aci)) + s._don[i].x + .04 * sin(t * 1.4 + i * 2));
    var yuz = Offset.zero, olcek = r / 52;
    if (x.cisim) {
      yuz = _cisim(c, x, r, renk, koyu);
      olcek *= .85;
    } else if (x.aci) {
      yuz = _aci(c, x, r, renk, koyu);
      olcek *= .72;
    } else {
      final y = x == Sekil.daire ? (Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r * .92))) : (Path()..addPolygon(_koseler(x, r, en: s._en, boy: s._boyu), true));
      c
        ..save()
        ..translate(0, r * .09)
        ..drawPath(y, boya(koyu))
        ..drawPath(y, cizgi(koyu, r * .14))
        ..restore()
        ..drawPath(y, cizgi(renk, r * .14))
        ..drawPath(y, boya(renk));
      if (tek && s._gorev == SekilGorevi.kenar) {
        final k = _koseler(x, r, en: s._en, boy: s._boyu);
        for (final e in s._sayilan) {
          c.drawLine(k[e], k[(e + 1) % k.length], cizgi(Colors.white, r * .1));
        }
      }
      if (x == Sekil.ucgen) yuz = Offset(0, r * .22);
      if (x == Sekil.dikdortgen) olcek *= .8;
    }
    c.restore();
    // Yüz dik durur
    c
      ..translate(yuz.dx, yuz.dy)
      ..scale(olcek);
    final kirpik = kirp(t, i * 1.0), bak = 1.6 * sin(t * .7 + i);
    gozCiz(c, const Offset(-12, -4), const Offset(12, -4), 5, kapali: kirpik, mutlu: bulundu, bak: bak);
    c
      ..drawCircle(const Offset(-21, 7), 5, boya(const Color(0x55FFFFFF)))
      ..drawCircle(const Offset(21, 7), 5, boya(const Color(0x55FFFFFF)));
    bulundu
        ? c.drawPath(
            Path()
              ..moveTo(-9, 6)
              ..quadraticBezierTo(0, 22, 9, 6)
              ..close(),
            boya(Renk.murekkep))
        : c.drawArc(const Rect.fromLTWH(-7, 1, 14, 11), .3, pi - .6, false, cizgi(Renk.murekkep, 3));
  }

  Offset _cisim(Canvas c, Sekil x, double r, Color renk, Color koyu) {
    final acik = Color.lerp(renk, Colors.white, .35)!;
    switch (x) {
      case Sekil.kup:
        final d = r * .42, a = r * 1.15, sol = -r * .8, ust = -r * .38;
        c
          ..drawPath(Path()..addPolygon([Offset(sol, ust), Offset(sol + d, ust - d), Offset(sol + d + a, ust - d), Offset(sol + a, ust)], true), boya(acik))
          ..drawPath(Path()..addPolygon([Offset(sol + a, ust), Offset(sol + a + d, ust - d), Offset(sol + a + d, ust - d + a), Offset(sol + a, ust + a)], true), boya(koyu))
          ..drawRect(Rect.fromLTWH(sol, ust, a, a), boya(renk));
        return Offset(sol + a / 2, ust + a / 2);
      case Sekil.kure:
        c
          ..drawCircle(Offset.zero, r * .88, boya(renk))
          ..drawPath(Path.combine(PathOperation.difference, Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r * .88)), Path()..addOval(Rect.fromCircle(center: Offset(-r * .2, -r * .2), radius: r * .92))), boya(koyu))
          ..drawArc(Rect.fromCenter(center: Offset.zero, width: r * 1.76, height: r * .5), .25, pi - .5, false, cizgi(koyu.withValues(alpha: .5), r * .04))
          ..drawOval(Rect.fromCenter(center: Offset(-r * .36, -r * .5), width: r * .4, height: r * .24), boya(const Color(0xAAFFFFFF)));
        return Offset(0, -r * .04);
      case Sekil.silindir:
        final e = r * .68, o = r * .26;
        c
          ..drawOval(Rect.fromCenter(center: Offset(0, r * .62), width: e * 2, height: o * 2), boya(renk))
          ..drawRect(Rect.fromLTRB(-e, -r * .62, e, r * .62), boya(renk))
          ..drawPath(
              Path()
                ..moveTo(e * .55, -r * .6)
                ..lineTo(e, -r * .6)
                ..lineTo(e, r * .62)
                ..quadraticBezierTo(e * .9, r * .8, e * .55, r * .84)
                ..close(),
              boya(koyu))
          ..drawOval(Rect.fromCenter(center: Offset(0, -r * .62), width: e * 2, height: o * 2), boya(acik));
        return Offset(-r * .06, r * .16);
      default:
        final e = r * .78;
        c
          ..drawPath(
              Path()
                ..moveTo(0, -r)
                ..lineTo(e, r * .58)
                ..quadraticBezierTo(0, r * 1.12, -e, r * .58)
                ..close(),
              boya(renk))
          ..drawPath(
              Path()
                ..moveTo(0, -r)
                ..lineTo(e, r * .58)
                ..quadraticBezierTo(e * .7, r * .78, e * .38, r * .81)
                ..close(),
              boya(koyu))
          ..drawArc(Rect.fromCenter(center: Offset(0, r * .58), width: e * 2, height: r * .44), pi, pi, false, cizgi(koyu.withValues(alpha: .45), r * .04));
        return Offset(-r * .06, r * .3);
    }
  }

  Offset _aci(Canvas c, Sekil x, double r, Color renk, Color koyu) {
    // Aynı türün açıları hep aynı büyüklükte olmasın
    final derece = switch (x) { Sekil.dikAci => 90.0, Sekil.darAci => 38.0 + (i * 13) % 27, _ => 118.0 + (i * 17) % 32 }, a = derece * pi / 180;
    final m = Offset(x == Sekil.genisAci ? 0 : -r * .55, r * .55), uz = x == Sekil.genisAci ? r * .98 : r * 1.35;
    final u = m + kutup(0, uz), v = m + kutup(-a, uz);
    final dilim = Path()
      ..moveTo(m.dx, m.dy)
      ..arcTo(Rect.fromCircle(center: m, radius: uz * .74), -a, a, false)
      ..close();
    c
      ..drawPath(dilim, boya(Color.lerp(renk, Colors.white, .45)!))
      ..drawPath(
          Path()
            ..moveTo(u.dx, u.dy)
            ..lineTo(m.dx, m.dy)
            ..lineTo(v.dx, v.dy),
          cizgi(koyu, r * .15));
    if (x == Sekil.dikAci) {
      c.drawPath(
          Path()
            ..moveTo(m.dx + r * .3, m.dy)
            ..lineTo(m.dx + r * .3, m.dy - r * .3)
            ..lineTo(m.dx, m.dy - r * .3),
          cizgi(koyu, r * .06));
    }
    return m + kutup(-a / 2, uz * (x == Sekil.darAci ? .55 : .42));
  }

  @override
  bool shouldRepaint(_SekilCizer o) => true;
}

class _BahceCizer extends CustomPainter {
  _BahceCizer(this.s);
  final _SekilSahnesiState s;

  @override
  void paint(Canvas c, Size z) {
    final w = z.width, h = z.height, t = s.zaman * s.canli;
    c.drawRect(Rect.fromLTWH(0, -2, w, h + 2), boya(zemin(s.widget.soru.oyun)));
    // Gökte süzülen soluk şekiller
    for (var i = 0; i < 9; i++) {
      final x = w * ((i * .37 + .08) % 1), y = (h * ((i * .23 + .1) % 1) - t * (4 + i % 3)) % (h + 60) - 30, b = 11.0 + (i * 7) % 12;
      c
        ..save()
        ..translate(x, y)
        ..rotate(t * .2 + i);
      final p = boya(const Color(0x59FFFFFF));
      i % 3 == 0 ? c.drawCircle(Offset.zero, b, p) : c.drawPath(Path()..addPolygon([for (var k = 0; k < 3 + i % 3; k++) kutup(k * 2 * pi / (3 + i % 3), b)], true), p);
      c.restore();
    }
    c
      ..drawOval(Rect.fromLTWH(-w * .25, h * .76, w * .95, h * .6), boya(const Color(0xFFA9DDB0)))
      ..drawOval(Rect.fromLTWH(w * .35, h * .8, w * .95, h * .6), boya(const Color(0xFF8FD39A)));
    for (var i = 0; i < 6; i++) {
      final x = w * (.09 + i * .165), y = h * (.93 + .035 * (i % 2)), e = .1 * sin(t * 1.5 + i);
      c
        ..save()
        ..translate(x, y)
        ..rotate(e)
        ..drawLine(Offset.zero, const Offset(0, -18), cizgi(Renk.yaprakKoyu, 3));
      for (var k = 0; k < 6; k++) {
        c.drawCircle(const Offset(0, -23) + kutup(k * pi / 3, 6), 4, boya(i.isEven ? const Color(0xFFFFA7C6) : Colors.white));
      }
      c
        ..drawCircle(const Offset(0, -23), 4, boya(Renk.gunes))
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_BahceCizer o) => true;
}
