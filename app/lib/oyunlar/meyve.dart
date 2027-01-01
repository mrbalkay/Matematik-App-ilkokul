// Meyve sayma: ağaçtaki elmaları dokunarak say ya da sepete istenen kadar elma koy.

import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import '../karakterler/efektler.dart';
import 'balon_ortak.dart';
import 'sahne.dart';

part 'meyve_cizim.dart';

class MeyveSahnesi extends Sahne {
  const MeyveSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<MeyveSahnesi> createState() => _MeyveSahnesiState();
}

enum _Yer { agac, dusuyor, sepet, donuyor, elde, yeniyor, yendi }

class _Elma {
  _Elma(this.i);
  final int i;

  /// Ağaçtaki yeri (yapraklarla birlikte sallanmadan önce)
  Offset ev = Offset.zero;
  Offset p = Offset.zero, hiz = Offset.zero, cikis = Offset.zero;
  _Yer yer = _Yer.agac;
  double t = 0;

  /// Sayma sırası; 0 sayılmadı
  int no = 0;

  /// Sepette kaçıncı yuvada
  int yuva = 0;
  bool indi = false;
  final salin = Yay(sert: 75, sonum: 2.6), ez = Yay(sert: 240, sonum: 9), rozet = Yay(sert: 260, sonum: 13), gir = Yay(sert: 150, sonum: 12);

  bool get sepette => yer == _Yer.sepet || yer == _Yer.dusuyor;
}

class _MeyveSahnesiState extends State<MeyveSahnesi> with SingleTickerProviderStateMixin, SahneSaati, TamamliSahne {
  bool get _topla => widget.soru.topla;
  late final _elmalar = [for (var i = 0; i < (_topla ? widget.soru.b : widget.soru.a); i++) _Elma(i)];
  final _r = Random(), _parcalar = <Parca>[];

  // Yerleşim
  Size _alan = Size.zero;
  Rect _tac = Rect.zero;
  double _ayakY = 0, _elmaBoy = 40, _sepetElma = 34, _dugmeBoy = 90;

  /// Sepetin gövdesi ve kenarı
  Rect _sepet = Rect.zero;
  List<Offset> _yuvalar = const [];
  List<Rect> _cerceveler = const [];
  double _hucre = 0;
  Offset _yuvaKus = Offset.zero, _kirpi = Offset.zero, _tirtil = Offset.zero;
  double _b = 1;

  /// Kirpinin boyu: sepetin yanına sığsın diye toplama oyununda küçüktür
  double get _kb => _topla ? _b * .84 : _b;

  // Canlılar ve yaylar
  final _tacSalin = Yay(sert: 42, sonum: 2.4), _tacEz = Yay(sert: 130, sonum: 7), _sepetEz = Yay(sert: 200, sonum: 9), _sepetDon = Yay(sert: 130, sonum: 6);
  final _plaka = Yay(x: 1, hedef: 1, sert: 260, sonum: 11), _cerceve = Yay(sert: 90, sonum: 12);
  final _kus = Yay(sert: 120, sonum: 7), _tirtilBoy = Yay(x: -.2, sert: 26, sonum: 5);
  double _kusT = 9, _kirpiT = 9, _yemeT = 9, _tirtilBekle = 1.5, _yaprakBekle = 1;
  bool _agizAcik = false;

  @override
  int get konan => _topla ? _elmalar.where((e) => e.sepette).length : 0;

  int _sayilan = 0, _inen = 0;
  final _yanlislar = <int>{};
  int? _secilen;
  bool _bitti = false;
  double _bittiT = 0;
  bool _hepsiKutlandi = false;

  /// İpucunda kendiliğinden saymaya kalan süre
  double? _oto;

  final _parmak = <int, (Offset, _Elma?)>{};
  final _tasiyor = <int>{};

  @override
  void initState() {
    super.initState();
    for (final e in _elmalar) {
      e.gir
        ..x = -.12 * (e.i % 7) - .1
        ..hedef = 1;
    }
    if (widget.ipucu) _ipucuAc();
  }

  @override
  void didUpdateWidget(MeyveSahnesi o) {
    super.didUpdateWidget(o);
    if (widget.ipucu && !o.ipucu) {
      _ipucuAc();
      _elmalariDiz();
      uyandir();
    }
  }

  void _ipucuAc() {
    _cerceve.hedef = 1;
    if (_topla) return;
    // Sayma baştan, onluk çerçeve sırasıyla yapılır
    _sayilan = 0;
    for (final e in _elmalar) {
      e
        ..no = 0
        ..rozet.hedef = 0;
    }
    _oto = 2.6;
  }

  @override
  bool get suruyor =>
      _parcalar.isNotEmpty ||
      _bitti && _bittiT < 2.2 ||
      _oto != null ||
      _kusT < 1.2 ||
      _kirpiT < 1.2 ||
      _yemeT < 1.4 ||
      [_tacSalin, _tacEz, _sepetEz, _sepetDon, _plaka, _cerceve, _kus, _tirtilBoy].any((y) => !y.durgun) ||
      _elmalar.any((e) => e.yer == _Yer.dusuyor || e.yer == _Yer.donuyor || e.yer == _Yer.yeniyor || e.hiz.distance > 1 || !e.salin.durgun || !e.ez.durgun || !e.gir.durgun || !e.rozet.durgun || e.yer == _Yer.agac && (e.p - _tacNokta(e.ev)).distance > .5);

  // ---- yerleşim ----

  void _yerlestir(Size s) {
    if (s == _alan || s.isEmpty) return;
    final ilk = _alan.isEmpty;
    _alan = s;
    final w = s.width, h = s.height;
    _b = min(w / 390, h / 560).clamp(.6, 1.7);
    final th = min(h * (_topla ? .43 : .45), w * .8), tw = min(w * .95, th * 1.9);
    _tac = Rect.fromLTWH((w - tw) / 2, 4, tw, th);
    if (_topla) {
      final sw = min(min(w * .56, h * .42), 380.0), sh = sw * .42;
      _sepet = Rect.fromLTWH(w * .475 - sw / 2, h - 16 * _b - sh, sw, sh);
      // Ağaç sepetin arkasında, çimende durur: kulp gövdenin önünde kalır
      _ayakY = _sepet.top - sw * .2;
      _kirpi = Offset(max(38 * _kb, _sepet.left * .5), h - 14 * _b);
    } else {
      _dugmeBoy = (h * .155).clamp(56.0, 130.0);
      final ust = h - _dugmeBoy - 20, sw = min(w * .36, h * .25);
      _sepet = Rect.fromLTWH(w * .73 - sw / 2, ust - 12 * _b - sw * .4, sw, sw * .4);
      _ayakY = _sepet.top + sw * .08;
      _kirpi = Offset(w * .25, _sepet.bottom + 2);
    }
    final bosluk = _ayakY - _tac.bottom;
    _yuvaKus = Offset(w / 2 + tw * .31, _tac.bottom + bosluk * .36);
    _tirtil = Offset(w / 2 - tw * .3, _tac.bottom - 12 * _b);
    _sepetYuvalari();
    _elmalariDiz();
    for (final e in _elmalar) {
      if (ilk || e.yer == _Yer.agac) e.p = _tacNokta(e.ev);
      if (!ilk && e.yer == _Yer.sepet) e.p = _yuvalar[e.yuva];
    }
  }

  void _sepetYuvalari() {
    final n = _elmalar.length, taban = n <= 10 ? 4 : (n <= 14 ? 5 : 6), ic = _sepet.width * .86;
    _sepetElma = ic / ((taban - 1) * .82 + 1);
    _yuvalar = [
      for (var s = 0; s < taban; s++)
        for (var j = 0; j < taban - s; j++)
          // Sıra ortadan dışa doğru dolar
          _sepet.topCenter + Offset(((taban - s - 1) ~/ 2 + (j.isOdd ? (j + 1) ~/ 2 : -(j ~/ 2)) - (taban - s - 1) / 2) * _sepetElma * .82, -_sepetElma * (.3 + .64 * s)),
    ];
  }

  void _elmalariDiz() {
    if (_alan.isEmpty) return;
    final n = _elmalar.length, m = _tac.center;
    if (!_topla && widget.ipucu) {
      // Onluk çerçeve: beşerli sıralar
      final iki = n > 10, sat = iki ? 4 : 2, ara = iki ? 10.0 * _b : 0.0;
      _hucre = min(min(_tac.width * .8 / 5, (_tac.height * .95 - ara - 12) / sat), 84 * _b);
      _elmaBoy = _hucre * .9;
      final sol = m.dx - _hucre * 2.5, ust = m.dy - (_hucre * sat + ara) / 2;
      _cerceveler = [for (var k = 0; k < (iki ? 2 : 1); k++) Rect.fromLTWH(sol, ust + k * (_hucre * 2 + ara), _hucre * 5, _hucre * 2)];
      for (final e in _elmalar) {
        final c = _cerceveler[e.i ~/ 10];
        e.ev = Offset(c.left + (e.i % 5 + .5) * _hucre, c.top + (e.i % 10 ~/ 5 + .5) * _hucre + _hucre * .05);
      }
      return;
    }
    // Tacın biçimine uyan sıralar; elmanın en büyük kalabildiği sıra sayısı seçilir
    final gw = _tac.width * .44, gh = _tac.height * .43;
    double yari(double v) => gw * pow(1 - pow(v.abs(), 2.3), 1 / 2.3).toDouble();
    List<int>? iyi;
    var enBoy = 0.0;
    for (var s = 1; s <= 4 && s <= n; s++) {
      final g = [for (var i = 0; i < s; i++) yari(s == 1 ? 0 : (i + .5) / s * 2 - 1)], top = g.fold(0.0, (a, x) => a + x);
      final adet = [for (final x in g) max(1, (n * x / top).floor())];
      while (adet.fold(0, (a, x) => a + x) > n) {
        adet[adet.indexOf(adet.reduce(max))]--;
      }
      while (adet.fold(0, (a, x) => a + x) < n) {
        var en = 0;
        for (var i = 1; i < s; i++) {
          if (g[i] / (adet[i] + 1) > g[en] / (adet[en] + 1) + .01) en = i;
        }
        adet[en]++;
      }
      var boy = gh * 2 / s;
      for (var i = 0; i < s; i++) {
        boy = min(boy, g[i] * 2 / adet[i]);
      }
      if (boy > enBoy + .5) {
        enBoy = boy;
        iyi = adet;
      }
    }
    if (iyi == null) return;
    _elmaBoy = min(enBoy * .93, 66 * _b);
    final r = Random(n * 7 + 3), s = iyi.length;
    var k = 0;
    for (var i = 0; i < s; i++) {
      final v = s == 1 ? 0.0 : (i + .5) / s * 2 - 1, aralik = min(yari(v) * 2 / iyi[i], _elmaBoy * 1.9), payX = max(0.0, aralik - _elmaBoy * 1.06) / 2, payY = max(0.0, gh * 2 / s - _elmaBoy * 1.06) / 2;
      for (var j = 0; j < iyi[i]; j++) {
        _elmalar[k++].ev = m + Offset((j - (iyi[i] - 1) / 2) * aralik + (r.nextDouble() * 2 - 1) * min(payX, 16 * _b), v * gh + (r.nextDouble() * 2 - 1) * min(payY, 16 * _b) + _elmaBoy * .06);
      }
    }
  }

  double get _egim => _tacSalin.x * .05 + .014 * sin(zaman * 1.1) * canli;
  double get _basik => _tacEz.x * .12 + .008 * sin(zaman * 1.7) * canli;

  /// Ağaç sallanınca elmalar da onunla gider
  Offset _tacNokta(Offset o) {
    final y = o.dy - _tac.bottom, x = o.dx - _tac.center.dx;
    return Offset(_tac.center.dx + x * (1 - _basik) - y * _egim, _tac.bottom + y * (1 + _basik));
  }

  // ---- ilerleme ----

  @override
  void adim(double dt) {
    for (var i = _parcalar.length - 1; i >= 0; i--) {
      if (!_parcalar[i].adim(dt)) _parcalar.removeAt(i);
    }
    for (final y in [_tacSalin, _tacEz, _sepetEz, _sepetDon, _plaka, _cerceve, _kus, _tirtilBoy]) {
      y.adim(dt);
    }
    _kusT += dt;
    _kirpiT += dt;
    _yemeT += dt;
    if (_bitti) _bittiT += dt;
    if (az) {
      _tirtilBoy.hedef = .7;
    } else {
      _tirtilBekle -= dt;
      if (_tirtilBekle < 0) {
        _tirtilBoy.hedef = _tirtilBoy.hedef > .5 ? -.2 : 1;
        _tirtilBekle = _tirtilBoy.hedef > .5 ? 5 : 3;
      }
      _yaprakBekle -= dt;
      if (_yaprakBekle < 0) {
        _yaprakBekle = 2.4;
        _yaprakDok(Offset(_tac.left + _tac.width * (.15 + .7 * _r.nextDouble()), _tac.bottom - 14), 1);
      }
    }
    if (_oto != null && !_bitti) {
      // Çatı ipucunu okurken beklenir
      _oto = _oto! - dt;
      if (_oto! <= 0) {
        final e = _elmalar.where((e) => e.no == 0).firstOrNull;
        if (e == null) {
          _oto = null;
        } else if (Ses.konusuyor.value && _sayilan == 0) {
          _oto = .3;
        } else {
          _say(e);
          _oto = .95;
        }
      }
    }
    for (final e in _elmalar) {
      _elmaAdimi(e, dt);
    }
  }

  void _elmaAdimi(_Elma e, double dt) {
    e.t += dt;
    e.salin.adim(dt);
    e.ez.adim(dt);
    e.rozet.adim(dt);
    e.gir.adim(dt);
    final bx = _b;
    switch (e.yer) {
      case _Yer.agac:
        final h = _tacNokta(e.ev);
        // Sayma oyununda parmak elmayı biraz çekebilir; bırakınca lastik gibi döner
        e.hiz += ((h - e.p) * 210 - e.hiz * 17) * dt;
        e.p += e.hiz * dt;
      case _Yer.dusuyor:
        final y = _yuvalar[e.yuva], g = 2300 * bx;
        if (e.t < 0) return; // kopmadan önce kısa bir gerilme
        e.hiz += Offset(0, g * dt);
        final kalan = _dususSuresi(e.p.dy, y.dy, e.hiz.dy, g);
        e.hiz = Offset(kalan < .02 ? 0 : (y.dx - e.p.dx) / kalan, e.hiz.dy);
        e.p += e.hiz * dt;
        if (e.p.dy >= y.dy && e.hiz.dy > 0) _kondu(e);
      case _Yer.sepet:
        e.hiz += ((_yuvalar[e.yuva] - e.p) * 260 - e.hiz * 17) * dt;
        e.p += e.hiz * dt;
      case _Yer.donuyor:
        final u = (e.t / .5).clamp(0.0, 1.0), v = Curves.easeInOutCubic.transform(u);
        e.p = Offset.lerp(e.cikis, _tacNokta(e.ev), v)! - Offset(0, sin(pi * u) * 46 * bx);
        if (u == 1) {
          e
            ..yer = _Yer.agac
            ..hiz = Offset.zero
            ..salin.v = 5
            ..ez.v = -3;
        }
      case _Yer.elde:
        break;
      case _Yer.yeniyor:
        final u = (e.t / .55).clamp(0.0, 1.0), v = yumusak(u);
        e.p = Offset.lerp(e.cikis, _kirpiAgiz, v)! - Offset(0, sin(pi * u) * 70 * bx);
        if (u == 1) {
          e.yer = _Yer.yendi;
          _agizAcik = false;
          _yemeT = 0;
          Ses.cal(Efekt.yut);
          for (var i = 0; i < 9; i++) {
            _parcalar.add(Parca(ParcaTuru.kirinti, _kirpiAgiz, kutup(-pi * _r.nextDouble(), 90 + 90 * _r.nextDouble()) * bx, boy: 3.4 * bx, renk: i.isEven ? Renk.nar : const Color(0xFFFFF1C9), cekim: 500, omur: .6));
          }
        }
      case _Yer.yendi:
        break;
    }
  }

  static double _dususSuresi(double y0, double y1, double v, double g) => (-v + sqrt(max(0, v * v + 2 * g * max(0, y1 - y0)))) / g;

  Offset get _kirpiAgiz => _kirpi + Offset(32, -14) * _kb;

  void _kondu(_Elma e) {
    final hiz = e.hiz.dy;
    e
      ..yer = _Yer.sepet
      ..hiz = Offset(e.hiz.dx * .2, -hiz * .22)
      ..ez.v = 6;
    _sepetEz.v += 3.4;
    _sepetDon.v += (e.p.dx - _sepet.center.dx) / _sepet.width * 2;
    Ses.cal(Efekt.dus);
    for (var i = 0; i < 3; i++) {
      _parcalar.add(Parca(ParcaTuru.yaprak, e.p, Offset((_r.nextDouble() - .5) * 140, -80), boy: 6 * _b, renk: const Color(0xFF9BE07A), cekim: 200, omur: .8, aci: _r.nextDouble() * 6, donus: 4));
    }
    if (!e.indi) {
      e.indi = true;
      _inen++;
      _plaka.v = 6;
      if (!_bitti) Ses.konus('$_inen');
    }
  }

  // ---- oyun ----

  void _say(_Elma e) {
    if (_bitti) return;
    if (e.no > 0) {
      // İkinci dokunuş saymaz; elma yalnızca kıpırdar
      e.salin.v += 3;
      e.rozet.v = 3;
      uyandir();
      return;
    }
    setState(() => e.no = ++_sayilan);
    e
      ..rozet.hedef = 1
      ..salin.v += e.i.isEven ? 6 : -6
      ..ez.v = -5;
    Ses.cal(Efekt.hop, ses: .5);
    Ses.konus('${e.no}');
    HapticFeedback.selectionClick();
    if (_sayilan == _elmalar.length && !_hepsiKutlandi) {
      _hepsiKutlandi = true;
      for (final x in _elmalar) {
        x.ez.v += -3;
      }
      _tacEz.v = 2;
    }
    uyandir();
  }

  void _dokun(_Elma e) {
    if (_bitti) return;
    if (!_topla) {
      if (_oto != null) _oto = 2.8;
      return _say(e);
    }
    e.sepette ? _geri(e) : _koy(e);
  }

  void _koy(_Elma e) {
    if (_bitti || e.sepette) return;
    setState(() {
      e
        ..yuva = _elmalar.where((x) => x.sepette).length
        ..yer = _Yer.dusuyor
        ..indi = false
        ..t = az ? 0 : -.1
        ..hiz = Offset(0, -110 * _b)
        ..ez.v = -4;
    });
    Ses.cal(Efekt.hop, ses: .5);
    HapticFeedback.selectionClick();
    _tacSalin.v += (e.ev.dx - _tac.center.dx) / _tac.width * 5;
    _yaprakDok(e.p, 2);
    for (final o in _elmalar) {
      if (o.yer == _Yer.agac) o.salin.v += 90 * _b / max(40, (o.ev - e.ev).distance) * (o.ev.dx < e.ev.dx ? 1.5 : -1.5);
    }
    uyandir();
  }

  void _sepettenCik(_Elma e) {
    if (e.indi) {
      _inen--;
      _plaka.v = -5;
    }
    e.indi = false;
    for (final o in _elmalar) {
      if (o != e && o.sepette && o.yuva > e.yuva) o.yuva--;
    }
  }

  void _geri(_Elma e, {bool eldeydi = false}) {
    setState(() {
      if (!eldeydi) _sepettenCik(e);
      e
        ..yer = _Yer.donuyor
        ..t = 0
        ..cikis = e.p;
    });
    if (!eldeydi) _sepetEz.v -= 2;
    Ses.cal(Efekt.hop, ses: .5);
    uyandir();
  }

  void _tamam() {
    final n = _elmalar.where((e) => e.sepette).length;
    if (_bitti) return;
    _sepetEz.v = 3;
    uyandir();
    if (n == 0) {
      // Boş sepet yanıt sayılmaz; elmalar "beni al" diye kıpırdar
      _sepetDon.v = 2.5;
      for (final e in _elmalar) {
        e.salin.v += e.i.isEven ? 4 : -4;
      }
      return;
    }
    final dogru = n == widget.soru.cevap;
    dogru ? _kutla() : _sepetDon.v = 5;
    widget.onYanit(dogru);
  }

  void _secildi(int i) {
    if (_bitti || _yanlislar.contains(i)) return;
    final dogru = widget.soru.secenekler[i] == widget.soru.cevap;
    setState(() {
      if (dogru) {
        _secilen = i;
      } else {
        _yanlislar.add(i);
      }
    });
    if (dogru) _kutla();
    uyandir();
    widget.onYanit(dogru);
  }

  void _kutla() {
    _oto = null;
    // Elde kalan elmalar yerine döner
    for (final e in _elmalar) {
      if (e.yer == _Yer.elde) {
        e
          ..yer = _Yer.donuyor
          ..t = 0
          ..cikis = e.p;
      }
    }
    setState(() {
      _bitti = true;
      _bittiT = 0;
    });
    _tacEz.v = 4;
    _tacSalin.v = 3;
    _kusT = 0;
    _kus.v = 6;
    _yaprakDok(_tac.center, 12);
    // Sepet görevinde kirpi ağaçtan bir elma kapar; saymada ağaç yanıtla aynı kalsın diye yalnızca yuvarlanır
    if (!_topla) _kirpiT = 0;
    final kapilan = _topla ? _elmalar.where((e) => e.yer == _Yer.agac).lastOrNull : null;
    if (kapilan != null) {
      kapilan
        ..yer = _Yer.yeniyor
        ..t = -.5
        ..cikis = kapilan.p;
      _agizAcik = true;
    }
    uyandir();
  }

  void _yaprakDok(Offset m, int adet) {
    for (var k = 0; k < adet; k++) {
      final genis = adet > 4 ? _tac.width * .8 : 30 * _b;
      _parcalar.add(Parca(ParcaTuru.yaprak, m + Offset((_r.nextDouble() - .5) * genis, _r.nextDouble() * 20), Offset((_r.nextDouble() - .5) * 50, 10), boy: (6 + _r.nextDouble() * 4) * _b, renk: const [Renk.yaprakKoyu, Color(0xFF9BE07A), Color(0xFF57C878)][k % 3], cekim: 70, salin: 46, aci: _r.nextDouble() * 6, donus: 1.8, omur: 2.2));
    }
  }

  void _salla(Offset p) {
    _tacEz.v += 2.6;
    _tacSalin.v += p.dx < _tac.center.dx ? 4 : -4;
    for (final e in _elmalar) {
      if (e.yer == _Yer.agac) e.salin.v += (_r.nextBool() ? 1 : -1) * (2 + 260 * _b / max(50, (e.ev - p).distance));
    }
    _yaprakDok(p, 4);
    _yaprakDok(_tac.center + Offset(0, _tac.height * .2), 5);
    _tirtilBoy.hedef = 1;
    _tirtilBekle = 5;
    Ses.cal(Efekt.hop, ses: .3);
    uyandir();
  }

  void _kusDokun() {
    _kusT = 0;
    _kus.v = 8;
    Ses.cal(Efekt.cikcik);
    uyandir();
  }

  void _kirpiDokun() {
    if (_kirpiT < 1 || _agizAcik) return;
    _kirpiT = 0;
    Ses.cal(Efekt.hop, ses: .4);
    uyandir();
  }

  void _sepetDokun() {
    _sepetEz.v = 4;
    _sepetDon.v = 2;
    Ses.cal(Efekt.dokun, ses: .4);
    uyandir();
  }

  void _tirtilDokun() {
    _tirtilBoy.v = -6;
    _tirtilBoy.hedef = _tirtilBoy.hedef > .5 ? .25 : 1;
    _tirtilBekle = 2.5;
    Ses.cal(Efekt.dokun, ses: .4);
    uyandir();
  }

  // ---- dokunma ----

  Offset get _tirtilM => _tirtil + Offset(0, (20 + 46 * _tirtilBoy.x.clamp(0, 1)) * _b);

  _Elma? _elmaBul(Offset p) {
    _Elma? en;
    var d = 1.0;
    for (final e in _elmalar) {
      if (e.yer != _Yer.agac && e.yer != _Yer.sepet) continue;
      final sepette = e.yer == _Yer.sepet, r = sepette ? max(20.0, _sepetElma * .62) : max(26.0, _elmaBoy * .62);
      if (sepette && p.dy > _sepet.top + _sepet.height * .12) continue;
      final u = (p - e.p).distance / r;
      if (u < d) {
        d = u;
        en = e;
      }
    }
    return en;
  }

  Rect get _sepetAlan => Rect.fromLTRB(_sepet.left - 22, _sepet.top - _sepetElma * 2.2, _sepet.right + 22, _alan.height);

  void _bas(PointerDownEvent ev) {
    if (_bitti) return;
    final p = ev.localPosition, e = _elmaBul(p);
    // Aynı elmaya iki parmak: ikincisi sayılmaz
    final dolu = _parmak.values.any((x) => e != null && x.$2 == e);
    _parmak[ev.pointer] = (p, dolu ? null : e);
    if (e != null) e.ez.v = -3.5;
    uyandir();
  }

  void _kay(PointerMoveEvent ev) {
    final k = _parmak[ev.pointer];
    if (k == null || _bitti) return;
    final (ilk, e) = k;
    final p = ev.localPosition, d = p - ilk;
    if (e == null) {
      if (d.distance > 26 && !_tasiyor.contains(ev.pointer) && _tac.contains(p)) {
        _tasiyor.add(ev.pointer);
        _salla(p);
      }
      return;
    }
    uyandir();
    if (!_topla) {
      final u = d.distance, uz = 26 * _b * (1 - exp(-u / 60));
      if (u > 4) e.p = _tacNokta(e.ev) + d / u * uz;
      return;
    }
    if (!_tasiyor.contains(ev.pointer)) {
      if (d.distance < 12 || (e.yer != _Yer.agac && e.yer != _Yer.sepet)) return;
      _tasiyor.add(ev.pointer);
      setState(() {
        if (e.yer == _Yer.sepet) {
          _sepettenCik(e);
        } else {
          _yaprakDok(e.p, 3);
          _tacSalin.v += d.dx.sign * -2.5;
        }
        e
          ..yer = _Yer.elde
          ..hiz = Offset.zero;
      });
      Ses.cal(Efekt.hop, ses: .4);
    }
    if (e.yer != _Yer.elde) return;
    e
      ..p = p - Offset(0, _elmaBoy * .25)
      ..salin.v += ev.localDelta.dx * .12;
  }

  void _kalk(PointerEvent ev) {
    final k = _parmak.remove(ev.pointer), tasidi = _tasiyor.remove(ev.pointer);
    if (k == null || _bitti) return;
    final (ilk, e) = k;
    final p = ev.localPosition;
    if (e != null) {
      if (_topla && tasidi) {
        if (e.yer != _Yer.elde) return;
        if (ev is! PointerCancelEvent && _sepetAlan.contains(p)) {
          e.yer = _Yer.agac; // _koy yeniden yerleştirir
          _koy(e);
          e
            ..t = 0
            ..hiz = Offset.zero;
        } else {
          _geri(e, eldeydi: true);
        }
        return;
      }
      if (ev is! PointerCancelEvent) _dokun(e);
      return;
    }
    if (tasidi || ev is PointerCancelEvent || (p - ilk).distance > 26) return;
    if (_sepet.inflate(10).contains(p)) {
      if (_topla) return _tamam();
      return _sepetDokun();
    }
    if ((p - _kirpi + Offset(0, 24 * _b)).distance < 38 * max(.8, _b)) return _kirpiDokun();
    if ((p - _yuvaKus + Offset(0, 8 * _b)).distance < 36 * max(.8, _b)) return _kusDokun();
    if (_tirtilBoy.x > .1 && (p - _tirtilM).distance < 28) return _tirtilDokun();
    if (_tac.contains(p) || (p.dx - _tac.center.dx).abs() < 30 * _b && p.dy < _ayakY) _salla(p);
  }

  String _elmaEtiketi(_Elma e) => switch (e) {
        _ when _topla => e.sepette ? 'Sepetteki elma. Ağaca geri koymak için dokun' : 'Ağaçtaki elma. Sepete koymak için dokun',
        _ when e.no > 0 => 'Elma, ${e.no}. olarak sayıldı',
        _ => 'Elma. Saymak için dokun',
      };

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
        _yerlestir(k.biggest);
        final w = _alan.width, h = _alan.height, s = widget.soru, n = s.secenekler.length, ara = 14 * _b, en = min((w - 32 - ara * (n - 1)) / max(1, n), 200.0);
        final sol = (w - en * n - ara * (n - 1)) / 2, pb = _dugmeBoy * 2.4, koyulan = _elmalar.where((e) => e.sepette).length;
        final tEn = min(w - _sepet.right - 24, 150.0);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _ZeminCizer()))),
            Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _AgacCizer(this)))),
            Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _OnCizer(this)))),
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _bas,
                onPointerMove: _kay,
                onPointerUp: _kalk,
                onPointerCancel: _kalk,
                child: Stack(
                  children: [
                    alan(_yuvaKus - Offset(0, 8 * _b), Size.square(60 * _b), DokunmaAlani(etiket: 'Yuvadaki kuş', onTap: _kusDokun)),
                    alan(_kirpi - Offset(0, 24 * _b), Size(66 * _b, 54 * _b), DokunmaAlani(etiket: 'Kirpi', onTap: _kirpiDokun)),
                    Positioned.fromRect(
                      rect: _sepet,
                      child: DokunmaAlani(
                        key: const ValueKey('sepet'),
                        etiket: _topla ? 'Sepet, içinde $koyulan elma var. Bitirmek için dokun' : 'Sepet',
                        onTap: _topla ? _tamam : _sepetDokun,
                      ),
                    ),
                    for (final e in _elmalar)
                      if (e.yer != _Yer.yendi && e.yer != _Yer.yeniyor)
                        alan(e.sepette ? _yuvalar[e.yuva] : e.ev, Size.square(e.sepette ? _sepetElma : _elmaBoy), DokunmaAlani(key: ValueKey('elma_${e.i}'), etiket: _elmaEtiketi(e), acik: !_bitti, onTap: () => _dokun(e))),
                  ],
                ),
              ),
            ),
            if (_topla)
              Positioned(
                right: 12,
                bottom: 18 * _b,
                width: max(76, tEn),
                height: max(68, 76 * _b),
                child: TamamCagrisi(
                  tetik: tamamCagri,
                  child: ZiplayanDugme(
                    key: const ValueKey('tamam'),
                    etiket: 'Tamam',
                    renk: koyulan == 0 ? const Color(0xFFD9EBCB) : Renk.gunes,
                    altRenk: koyulan == 0 ? const Color(0xFF9CC58A) : Renk.gunesKoyu,
                    dolgu: const EdgeInsets.all(4),
                    onTap: _tamam,
                    child: FittedBox(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        _Isaret(dogru: true, boy: 32 * max(1, _b), renk: Renk.murekkep),
                        Text('Tamam', style: yazi(18 * max(1, _b), satir: 1)),
                      ]),
                    ),
                  ),
                ),
              )
            else ...[
              for (var i = 0; i < n; i++)
                Positioned(
                  left: sol + i * (en + ara),
                  top: h - _dugmeBoy - 12,
                  width: en,
                  height: _dugmeBoy,
                  child: _SecenekDugmesi(
                    anahtar: ValueKey('secenek_$i'),
                    sira: i,
                    sayi: s.secenekler[i],
                    yanlis: _yanlislar.contains(i),
                    dogru: _secilen == i,
                    punto: _dugmeBoy * .5,
                    onTap: _bitti || _yanlislar.contains(i) ? null : () => _secildi(i),
                  ),
                ),
              if (_secilen case final i?) Positioned(left: sol + i * (en + ara) + en / 2 - pb / 2, top: h - _dugmeBoy / 2 - 12 - pb / 2, width: pb, height: pb, child: Patlama(boyut: pb, sekil: ParcacikSekli.yildiz, adet: 16)),
            ],
            if (_topla && _bitti) Positioned(left: _sepet.center.dx - pb * .75, top: _sepet.top - pb * .85, width: pb * 1.5, height: pb * 1.5, child: Patlama(boyut: pb * 1.5, sekil: ParcacikSekli.yildiz, adet: 20)),
          ],
        );
      });
}

/// Beyaz yanıt düğmesi: sırayla zıplayarak gelir, yanlışta başını sallar
class _SecenekDugmesi extends StatefulWidget {
  const _SecenekDugmesi({required this.anahtar, required this.sira, required this.sayi, required this.yanlis, required this.dogru, required this.punto, required this.onTap});
  final Key anahtar;
  final int sira, sayi;
  final bool yanlis, dogru;
  final double punto;
  final VoidCallback? onTap;

  @override
  State<_SecenekDugmesi> createState() => _SecenekDugmesiState();
}

class _SecenekDugmesiState extends State<_SecenekDugmesi> with TickerProviderStateMixin {
  late final _giris = AnimationController(vsync: this, duration: Duration(milliseconds: 520 + widget.sira * 90))..forward();
  late final _tepki = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
  late final _buyu = CurvedAnimation(parent: _giris, curve: Interval(widget.sira * .12, 1, curve: Curves.easeOutBack));

  @override
  void didUpdateWidget(_SecenekDugmesi o) {
    super.didUpdateWidget(o);
    if (widget.yanlis != o.yanlis || widget.dogru != o.dogru) _tepki.forward(from: 0);
  }

  @override
  void dispose() {
    _buyu.dispose();
    _giris.dispose();
    _tepki.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return AnimatedBuilder(
      animation: Listenable.merge([_buyu, _tepki]),
      builder: (_, c) {
        final t = _tepki.value, son = 1 - t;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.translationValues(w.yanlis ? sin(t * 5 * pi) * 9 * son : 0, w.dogru ? -sin(t * 2 * pi).abs() * 16 * son : 0, 0)..scaleByDouble(_buyu.value, _buyu.value, 1, 1),
          child: c,
        );
      },
      child: ZiplayanDugme(
        key: w.anahtar,
        etiket: '${w.sayi}${w.yanlis ? ', denendi' : ''}',
        renk: w.dogru ? Renk.dogru : (w.yanlis ? Renk.yanlis : Colors.white),
        altRenk: w.dogru ? const Color(0xFF1E7A3C) : (w.yanlis ? const Color(0xFFE39A8C) : const Color(0xFF237A3F)),
        kalinlik: 8,
        dolgu: const EdgeInsets.symmetric(horizontal: 8),
        onTap: w.onTap,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('${w.sayi}', style: yazi(w.punto, renk: w.yanlis ? const Color(0xFF7C5A66) : Renk.murekkep, satir: 1.1)),
            if (w.dogru || w.yanlis) Padding(padding: EdgeInsets.only(left: w.punto * .15), child: _Isaret(dogru: w.dogru, boy: w.punto * .5, renk: w.dogru ? const Color(0xFF17662F) : const Color(0xFFA5402F))),
          ]),
        ),
      ),
    );
  }
}

/// Kalın, yuvarlak uçlu onay ya da çarpı işareti
class _Isaret extends StatelessWidget {
  const _Isaret({required this.dogru, required this.boy, required this.renk});
  final bool dogru;
  final double boy;
  final Color renk;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(boy), painter: _IsaretCizer(dogru, renk));
}

class _IsaretCizer extends CustomPainter {
  _IsaretCizer(this.dogru, this.renk);
  final bool dogru;
  final Color renk;

  @override
  void paint(Canvas c, Size z) {
    c
      ..scale(z.width / 24)
      ..drawPath(yol(dogru ? 'M4 13l6 6L20 6' : 'M5 5l14 14M19 5L5 19'), cizgi(renk, 4.6));
  }

  @override
  bool shouldRepaint(_IsaretCizer o) => o.dogru != dogru || o.renk != renk;
}
