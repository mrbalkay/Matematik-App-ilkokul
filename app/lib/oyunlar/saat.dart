// Saat kulesi: saat okunur, kollar çevrilerek kurulur, geçen zaman hesaplanır.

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

const _akrep = Renk.nar, _yelkovan = Color(0xFF2A7FD6);

class SaatSahnesi extends Sahne {
  const SaatSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<SaatSahnesi> createState() => _SaatSahnesiState();
}

class _SaatSahnesiState extends State<SaatSahnesi> with SingleTickerProviderStateMixin, SahneSaati, TamamliSahne {
  late final bool _kur = widget.soru.topla, _gecen = widget.soru.dizi.isNotEmpty;

  /// Kurulacak saat, cevaptan uzak bir tam saatten başlar
  late final int _bas = _kur ? saatDuzelt(widget.soru.a ~/ 60 * 60 + 60 * (3 + widget.soru.a % 5)) : widget.soru.a;
  late int _zaman = _bas;
  late final _ak = Yay(x: _akrepAci(_bas), hedef: _akrepAci(_bas), sert: 260, sonum: 20);
  late final _ye = Yay(x: _yelkovanAci(_bas), hedef: _yelkovanAci(_bas), sert: 260, sonum: 20);
  final _kus = Yay(sert: 90, sonum: 9), _sars = Yay(sert: 420, sonum: 9), _ez = Yay(sert: 200, sonum: 8);
  bool _bitti = false, _oynadi = false;
  double _kusSure = 0;

  /// Tutulan kol: true yelkovan, false akrep
  bool? _tutulan;

  static double _akrepAci(int z) => z % 720 / 720 * 2 * pi;
  static double _yelkovanAci(int z) => z % 60 / 60 * 2 * pi;

  @override
  int get konan => _kur && _oynadi ? _zaman : 0;

  @override
  bool get suruyor => [_ak, _ye, _kus, _sars, _ez].any((y) => !y.durgun) || _kusSure > 0;

  @override
  void adim(double dt) {
    for (final y in [_ak, _ye, _kus, _sars, _ez]) {
      y.adim(dt);
    }
    if (_kusSure > 0 && (_kusSure -= dt) <= 0) _kus.hedef = 0;
  }

  /// Yay hep kısa yoldan dönsün
  void _don(Yay y, double aci) {
    final f = (aci - y.hedef) % (2 * pi);
    y.hedef += f > pi ? f - 2 * pi : f;
  }

  void _ayarla(int z) {
    if (z == _zaman) return;
    _zaman = z;
    _oynadi = true;
    _don(_ak, _akrepAci(z));
    _don(_ye, _yelkovanAci(z));
    HapticFeedback.selectionClick();
    Ses.cal(Efekt.dokun, ses: .35);
    setState(() {});
    uyandir();
  }

  void _tut(Offset p, double r) {
    if (_bitti || !(_kur || _gecen)) return;
    if (p.distance > r * 1.15 || p.distance < r * .06) return;
    double uzak(double a) => ((p.direction + pi / 2 - a + pi) % (2 * pi) - pi).abs();
    final a = uzak(_ak.hedef), y = uzak(_ye.hedef);
    // Kollar üst üsteyse uca yakın dokunuş yelkovanı tutar
    _tutulan = (a - y).abs() < .2 ? p.distance > r * .5 : y < a;
    _cevir(p);
  }

  void _cevir(Offset p) {
    final t = _tutulan;
    if (t == null || _bitti) return;
    final a = (p.direction + pi / 2) % (2 * pi), h = _zaman ~/ 60, m = _zaman % 60;
    if (t) {
      final adim = _gecen ? 5 : widget.soru.b, yeni = ((a / (2 * pi) * 60 / adim).round() * adim) % 60;
      var f = yeni - m;
      if (_gecen) {
        // Yelkovan on ikiyi geçince akrep de bir saat ilerler
        if (f > 30) f -= 60;
        if (f < -30) f += 60;
        return _ayarla(saatDuzelt(_zaman + f));
      }
      _ayarla(saatDuzelt(h * 60 + yeni));
    } else {
      final s = ((a / (2 * pi) * 12 - m / 60).round() - 1) % 12 + 1;
      _ayarla(s * 60 + m);
    }
  }

  void _tamam() {
    if (_bitti) return;
    final d = _zaman == widget.soru.cevap;
    if (d) _kutla();
    if (!d) {
      _sars.v = 34;
      uyandir();
    }
    widget.onYanit(d);
  }

  void _yanit(bool d) {
    if (d) {
      if (_gecen) _ayarla(widget.soru.cevap);
      _kutla();
    } else {
      _sars.v = 34;
      uyandir();
    }
    widget.onYanit(d);
  }

  void _kutla() {
    setState(() => _bitti = true);
    _ez.v = 4;
    _guguk(3);
  }

  void _guguk(double sure) {
    _kus.hedef = 1;
    _kusSure = sure;
    Ses.cal(Efekt.cikcik, ses: .7);
    uyandir();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, k) {
        final b = k.biggest, dugme = (b.height * .19).clamp(54.0, 80.0);
        final r = min((b.height - dugme - 66) / 2, min(b.width * .4, 250.0)).clamp(56.0, 250.0), m = Offset(b.width / 2, 44 + r);
        // Uzun ekranda saatin altı boş kalmaz: karakter orada büyür, yanında sarkaç sallanır
        final kar = max(min((b.width - 2 * r) * .62, r * .9), (b.height - dugme - 14 - m.dy - r * 1.12) * .86).clamp(56.0, 190.0);
        return AnimatedBuilder(
          animation: kare,
          builder: (_, _) => Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: CustomPaint(painter: _KuleCizer(this, m, r, dugme))),
              Positioned(left: 4, bottom: dugme + 6, child: Karakter(tur: widget.tur, kiyafet: widget.kiyafet, ruh: _bitti ? Ruh.mutlu : Ruh.bosta, boyut: kar)),
              Positioned(
                left: m.dx - r * 1.12,
                top: m.dy - r * 1.12,
                width: r * 2.24,
                height: r * 2.24,
                child: Semantics(
                  label: 'Saat ${saatYazisi(_zaman)}',
                  child: GestureDetector(
                    key: const ValueKey('kadran'),
                    behavior: HitTestBehavior.opaque,
                    onPanDown: (d) => _tut(d.localPosition - Offset(r, r) * 1.12, r),
                    onPanUpdate: (d) => _cevir(d.localPosition - Offset(r, r) * 1.12),
                    onPanEnd: (_) => _tutulan = null,
                    onPanCancel: () => _tutulan = null,
                    onTap: () {
                      if (!_kur && !_gecen) _guguk(1.2);
                    },
                  ),
                ),
              ),
              Positioned(
                left: 8,
                right: 8,
                bottom: 8,
                child: _kur
                    ? Center(
                        child: TamamCagrisi(
                          tetik: tamamCagri,
                          child: SizedBox(
                            height: dugme,
                            width: 210,
                            child: ZiplayanDugme(key: const ValueKey('tamam'), renk: _bitti ? Renk.dogru : Renk.gunes, altRenk: _bitti ? null : Renk.gunesKoyu, onTap: _bitti ? null : _tamam, child: Text('Tamam', style: yazi(dugme * .42, satir: 1))),
                          ),
                        ),
                      )
                    : SecenekSirasi(secenekler: widget.soru.secenekler, cevap: widget.soru.cevap, onYanit: _yanit, yaz: saatYazisi, boy: dugme),
              ),
              if (_bitti) Positioned(left: m.dx - r * 1.1, top: m.dy - r * 2.2, child: Patlama(boyut: r * 2.2, sekil: ParcacikSekli.yildiz)),
            ],
          ),
        );
      });
}

class _KuleCizer extends CustomPainter {
  _KuleCizer(this.s, this.m, this.r, this.dugme);
  final _SaatSahnesiState s;
  final Offset m;
  final double r, dugme;

  @override
  void paint(Canvas c, Size z) {
    final w = z.width, h = z.height, t = s.zaman * s.canli;
    c.drawRect(Rect.fromLTWH(0, -2, w, h + 2), boya(zemin(s.widget.soru.oyun)));
    // Uzak evler ve tepeler
    c.drawOval(Rect.fromLTWH(-w * .2, h * .62, w * 1.4, h * .7), boya(const Color(0xFFFFB98A)));
    for (var i = 0; i < 6; i++) {
      final x = w * (.02 + i * .17), b = w * .13, y = h - dugme - 34 - (i * 23) % 30;
      c
        ..drawRect(Rect.fromLTWH(x, y, b, h - y), boya(i.isEven ? const Color(0xFFF7946B) : const Color(0xFFEE8360)))
        ..drawPath(Path()..addPolygon([Offset(x - 5, y), Offset(x + b / 2, y - 24), Offset(x + b + 5, y)], true), boya(const Color(0xFFC8553D)));
      for (var k = 0; k < 2; k++) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + b * (.18 + .42 * k), y + 10, b * .22, 13), const Radius.circular(3)), boya(sin(t * .6 + i * 2 + k) > 0 ? const Color(0xFFFFE08A) : const Color(0xFFB8452F)));
      }
    }
    for (var i = 0; i < 2; i++) {
      final x = (w * (.15 + i * .6) + t * 6) % (w + 100) - 50, y = h * (.1 + i * .13);
      for (final (dx, dy, q) in const [(-20.0, 4.0, 11.0), (0.0, -3.0, 16.0), (20.0, 4.0, 12.0)]) {
        c.drawCircle(Offset(x + dx, y + dy), q, boya(const Color(0xB3FFFFFF)));
      }
    }
    c.drawRect(Rect.fromLTWH(0, h - dugme - 12, w, dugme + 14), boya(const Color(0xFF7CC98A)));
    c
      ..save()
      ..translate(m.dx + s._sars.x, m.dy);
    // Kule
    final g = r * 1.2;
    c
      ..drawRect(Rect.fromLTRB(-g, -r * .6, g, h - dugme - 8 - m.dy), boya(const Color(0xFF8A6AD6)))
      ..drawRect(Rect.fromLTRB(g * .72, -r * .6, g, h - dugme - 8 - m.dy), boya(const Color(0xFF6D4FB8)))
      ..drawPath(Path()..addPolygon([Offset(-g * 1.12, -r * .58), Offset(0, -r - 42), Offset(g * 1.12, -r * .58)], true), boya(const Color(0xFF4A3696)));
    // Camlı bölmede sallanan sarkaç
    final bos = h - dugme - 8 - m.dy - r * 1.12;
    if (bos > 70) {
      final y = r * 1.12 + bos * .1, boy = bos * .84, x = g * .24, en = min(g * .9, boy * .9), aci = .32 * sin(s.zaman * 2.6) * s.canli;
      final bolme = RRect.fromRectAndRadius(Rect.fromLTWH(x - en / 2, y, en, boy), Radius.circular(en * .3));
      c
        ..drawRRect(bolme.inflate(6), boya(Renk.gunes))
        ..drawRRect(bolme, boya(const Color(0xFF3B2A7D)))
        ..save()
        ..clipRRect(bolme)
        ..translate(x, y)
        ..rotate(aci)
        ..drawLine(Offset.zero, Offset(0, boy * .66), cizgi(Renk.gunesKoyu, 5))
        ..drawCircle(Offset(0, boy * .68), min(en, boy) * .2, boya(Renk.gunesKoyu))
        ..drawCircle(Offset(0, boy * .67), min(en, boy) * .17, boya(Renk.gunes))
        ..drawCircle(Offset(-boy * .03, boy * .64), min(en, boy) * .045, boya(const Color(0xCCFFFFFF)))
        ..restore();
    }
    // Guguk kuşu çatıdaki kapıdan çıkar
    final k = s._kus.x.clamp(0.0, 1.15);
    c
      ..drawCircle(Offset(0, -r - 8), 15, boya(Renk.geceKoyu))
      ..save()
      ..translate(0, -r - 8 - 16 * k)
      ..scale(.35 + .75 * k);
    if (k > .03) kusCiz(c, renk: Renk.gunes, golge: Renk.gunesKoyu, kanat: k > .5 ? .5 + .5 * sin(s.zaman * 18) : 0, mutlu: s._bitti, gaga: k > .5 ? .5 + .5 * sin(s.zaman * 14) : 0);
    c.restore();
    // Kadran
    final e = 1 + .05 * s._ez.x;
    c
      ..scale(e)
      ..drawCircle(Offset(0, r * .05), r * 1.06, boya(Renk.gunesKoyu))
      ..drawCircle(Offset.zero, r * 1.06, boya(Renk.gunes))
      ..drawCircle(Offset.zero, r * .94, boya(const Color(0xFFFFFDF4)));
    final ipucu = s.widget.ipucu && !s._bitti && !s._gecen, a = s.widget.soru.a;
    for (var i = 0; i < 60; i++) {
      final y = kutup(i * pi / 30 - pi / 2, 1);
      i % 5 == 0 ? c.drawLine(y * r * .86, y * r * .92, cizgi(Renk.murekkep, r * .035)) : c.drawCircle(y * r * .9, r * .012, boya(const Color(0xFF8C97B5)));
    }
    final onda = (a % 60) ~/ 5 == 0 ? 12 : (a % 60) ~/ 5;
    for (var i = 1; i <= 12; i++) {
      final o = kutup(i * pi / 6 - pi / 2, r * .74);
      // Yardımda kolların göstereceği sayılar kolun rengiyle parlar
      if (ipucu && (i == a ~/ 60 || i == onda)) {
        c.drawCircle(o, r * .135 * (1 + .08 * sin(s.zaman * 5) * s.canli), boya((i == onda ? _yelkovan : _akrep).withValues(alpha: .35)));
        if (i == onda && i == a ~/ 60) c.drawCircle(o, r * .15, cizgi(_akrep, r * .025));
      }
      yaziCiz(c, '$i', o, (r * .2).roundToDouble(), Renk.murekkep);
    }
    // Yüz
    c
      ..save()
      ..translate(0, r * .3)
      ..scale(r / 120);
    gozCiz(c, const Offset(-20, -8), const Offset(20, -8), 6, kapali: kirp(t, 1.3), mutlu: s._bitti, bak: 2 * sin(t * .6));
    c
      ..drawCircle(const Offset(-33, 8), 7, boya(const Color(0x66FFA997)))
      ..drawCircle(const Offset(33, 8), 7, boya(const Color(0x66FFA997)))
      ..drawArc(const Rect.fromLTWH(-10, 0, 20, 14), .2, pi - .4, false, cizgi(Renk.murekkep, 3.4))
      ..restore();
    _kol(c, s._ak.x, r * .4, r * .085, _akrep, s._tutulan == false);
    _kol(c, s._ye.x, r * .58, r * .06, _yelkovan, s._tutulan == true);
    c
      ..drawCircle(Offset.zero, r * .075, boya(Renk.murekkep))
      ..drawCircle(Offset.zero, r * .03, boya(Renk.gunes))
      ..restore();
  }

  void _kol(Canvas c, double aci, double boy, double en, Color renk, bool tutulu) {
    final cevrilir = (s._kur || s._gecen) && !s._bitti, uc = Offset(0, -boy);
    c
      ..save()
      ..rotate(aci);
    if (tutulu) c.drawCircle(uc, en * 2.5, boya(renk.withValues(alpha: .25)));
    c
      ..drawLine(Offset(0, boy * .14), uc, cizgi(Colors.white, en + r * .03))
      ..drawLine(Offset(0, boy * .14), uc, cizgi(renk, en));
    // Tutulacak topuz
    if (cevrilir) {
      c
        ..drawCircle(uc, en * 1.35, boya(Colors.white))
        ..drawCircle(uc, en * 1.05, boya(renk));
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_KuleCizer o) => true;
}
