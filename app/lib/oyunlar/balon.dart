// Balon patlatma: dört balondan doğru sonucu taşıyan patlatılır.

import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../cekirdek/mufredat.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import '../karakterler/efektler.dart';
import '../karakterler/kopek_renk.dart';
import 'balon_ortak.dart';
import 'sahne.dart';

part 'balon_cizim.dart';

class BalonSahnesi extends Sahne {
  const BalonSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<BalonSahnesi> createState() => _BalonSahnesiState();
}

enum _Hal { ucuyor, sisiyor, patladi, soniyor, sonuk, ayriliyor }

class _Balon {
  _Balon(this.i, this.deger);
  final int i, deger;
  Offset ev = Offset.zero, sapma = Offset.zero, hiz = Offset.zero;
  _Hal hal = _Hal.ucuyor;

  /// Hâlin başladığı andan beri geçen süre
  double t = 0;

  /// Tur atarken ekrandaki yeri, yönü
  Offset ucus = Offset.zero;
  double yon = 0;
  final egim = Yay(sert: 60, sonum: 4), ez = Yay(sert: 220, sonum: 9), merak = Yay(sert: 90, sonum: 10);

  /// İp ucunun balona göre gecikmesi
  final ip = Yay(sert: 40, sonum: 3.2);
  final boy = Yay(x: 0, hedef: 1, sert: 110, sonum: 11);

  bool get dokunulur => hal == _Hal.ucuyor;
}

class _BalonSahnesiState extends State<BalonSahnesi> with SingleTickerProviderStateMixin, SahneSaati {
  late final _balonlar = [for (var i = 0; i < widget.soru.secenekler.length; i++) _Balon(i, widget.soru.secenekler[i])];
  final _r = Random();
  final _parcalar = <Parca>[];

  Size _alan = Size.zero;

  /// Balon ölçeği (tasarımdaki 124x190 kutuya göre) ve uzun sayılar için enine genişleme
  double _olcek = 1, _genis = 1;

  /// Çayırın yüksekliği
  double _cayir = 110;
  Rect _kart = Rect.zero;

  _Balon? _dogru;
  bool get _bitti => _dogru != null;
  Offset? _patlamaYeri;

  // Arka plandaki canlılar
  final _gunesEz = Yay(sert: 140, sonum: 6), _gunesDon = Yay(sert: 26, sonum: 7);
  double _gunesSevinc = 0;
  Offset? _bakis;
  final _bulutEz = [for (var i = 0; i < 3; i++) Yay(sert: 130, sonum: 6)];
  final _bulutT = [9.0, 9.0, 9.0];
  final _agac = [for (var i = 0; i < 2; i++) Yay(sert: 70, sonum: 3)];
  final _kopekZipla = Yay(sert: 90, sonum: 9);
  double _kopekT = 9, _kopekX = 0, _kopekYon = 1, _adimFaz = 0;
  final _kartYay = Yay(sert: 90, sonum: 12);
  double _kartT = 0;
  double _merakBekle = 1.6;

  // Dokunuşlar
  final _ilkYer = <int, Offset>{}, _sonYer = <int, Offset>{};
  final _basili = <int, _Balon?>{};
  final _suruklendi = <int>{};

  @override
  void initState() {
    super.initState();
    for (final b in _balonlar) {
      b.boy.x = -b.i * .35;
    }
    if (widget.ipucu) _kartYay.hedef = 1;
  }

  @override
  void didUpdateWidget(BalonSahnesi o) {
    super.didUpdateWidget(o);
    if (widget.ipucu && !o.ipucu) {
      _kartYay.hedef = 1;
      _kartT = 0;
      uyandir();
    }
  }

  @override
  bool get suruyor =>
      _parcalar.isNotEmpty ||
      _bitti && _dogru!.t < 2 ||
      _kopekT < 1 ||
      !_kartYay.durgun ||
      !_gunesDon.durgun ||
      !_gunesEz.durgun ||
      _bulutT.any((t) => t < 3.5) ||
      _bulutEz.any((y) => !y.durgun) ||
      _agac.any((y) => !y.durgun) ||
      _balonlar.any((b) => b.hal == _Hal.soniyor || b.hal == _Hal.sisiyor || !b.boy.durgun || !b.ez.durgun || !b.egim.durgun || b.hiz.distance > 1);

  void _yerlestir(Size s) {
    if (s == _alan || s.isEmpty) return;
    _alan = s;
    final w = s.width, h = s.height;
    _cayir = (h * .235).clamp(70.0, 200.0);
    final kw = min(w - 20, 640.0);
    _kart = Rect.fromLTWH((w - kw) / 2, h - _cayir + 2, kw, _cayir - 12);
    final hane = widget.soru.secenekler.fold(1, (m, x) => max(m, '$x'.length));
    _genis = switch (hane) { <= 2 => 1.0, 3 => 1.08, 4 => 1.2, _ => 1.3 };
    final n = _balonlar.length, tek = w > h * 1.3, sut = tek ? n : 2, sat = (n / sut).ceil();
    final ust = h - _cayir + 14, pay = min(h * .05, 34.0);
    _olcek = min(w / sut * .9 / (116 * _genis), (ust - pay) / sat / 184).clamp(.4, 2.0);
    final satirBoy = (ust - pay) / sat;
    for (final b in _balonlar) {
      final k = b.i % sut, st = b.i ~/ sut;
      // Tasarımdaki gibi: satırlar hafif kaymış, sütunlar farklı yükseklikte
      final x = tek ? (k + .5) / sut : const [.245, .715, .285, .75][(st % 2) * 2 + k];
      final kenar = 58 * _olcek * _genis + 8;
      b.ev = Offset((w * x).clamp(kenar, w - kenar), satirBoy * st + (k.isOdd ? pay : 0) + 10 + 69 * _olcek + (satirBoy - 184 * _olcek) * .5);
    }
  }

  Offset _yer(_Balon b) => b.hal == _Hal.soniyor ? b.ucus : b.ev + b.sapma;

  double _tepeY(double x) {
    // Arka tepenin üst kenarı (tasarımdaki eğri)
    final w = _alan.width, k = w / 390, u = (x / k).clamp(0.0, 390.0), y0 = _alan.height - _cayir * .66, d = _cayir / 112;
    if (u < 190) {
      final t = u / 185;
      return y0 + d * (-120 * t * (1 - t) - 20 * t * t);
    }
    final t = (u - 190) / 200;
    return y0 + d * (-20 * (1 - t) * (1 - t) + 40 * t * (1 - t) - 50 * t * t);
  }

  Offset get _gunesM => Offset(_alan.width - _gunesR * 1.75, _gunesR * 1.8);
  double get _gunesR => min(_alan.width * .09, _alan.height * .07).clamp(24.0, 60.0);
  double get _bulutB => (_alan.width / 390).clamp(.8, 1.9);
  Offset _bulutM(int i) {
    final w = _alan.width, h = _alan.height;
    final o = [Offset(w * .13, h * .1), Offset(w * .53, h * .3), Offset(w * .1, h * .57)][i];
    return o + Offset(sin(zaman * (.16 + i * .05) + i * 2) * 16 * canli, 0);
  }

  Offset _agacM(int i) {
    final x = _alan.width * (i == 0 ? .09 : .915);
    return Offset(x, _tepeY(x) + 12);
  }

  double get _agacB => (_cayir / 112).clamp(.7, 1.7);
  double get _kopekB => (_cayir / 112).clamp(.7, 1.6) * .8;

  /// Köpeğin ayaklarının yeri: ipucu kartı açılınca üstüne çıkar
  Offset get _kopekM {
    final tepe = _tepeY(_kopekX) + 9;
    return Offset(_kopekX, min(tepe, tepe + (_kart.top + 2 - tepe) * _kartYay.x.clamp(0, 1)));
  }

  @override
  void adim(double dt) {
    final t = zaman;
    for (var i = _parcalar.length - 1; i >= 0; i--) {
      if (!_parcalar[i].adim(dt)) _parcalar.removeAt(i);
    }
    _gunesEz.adim(dt);
    _gunesDon.adim(dt);
    _gunesSevinc = max(0, _gunesSevinc - dt);
    for (var i = 0; i < 3; i++) {
      _bulutEz[i].adim(dt);
      final once = _bulutT[i];
      _bulutT[i] += dt;
      // Dokunulan bulut birkaç damla bırakır
      if (once < 1.1 && (once / .09).floor() != (_bulutT[i] / .09).floor()) {
        _parcalar.add(Parca(ParcaTuru.damla, _bulutM(i) + Offset((_r.nextDouble() - .5) * 60, 14) * _bulutB, const Offset(0, 40), boy: 7 * _bulutB, renk: const Color(0xFF2E9BD6), cekim: 420, omur: .75));
      }
    }
    for (final a in _agac) {
      a.adim(dt);
    }
    _kopegiYurut(dt);
    _kartYay.adim(dt);
    if (_kartYay.hedef == 1 && !_bitti) _kartT += dt;

    // Arada bir balonun arkasından bir yolcu başını uzatır
    if (!az && !_bitti) {
      _merakBekle -= dt;
      if (_merakBekle < 0) {
        _merakBekle = 2.2;
        final sec = _balonlar[_r.nextInt(_balonlar.length)];
        for (final b in _balonlar) {
          b.merak.hedef = b == sec ? 1 : 0;
        }
      }
    }
    for (final b in _balonlar) {
      _balonAdimi(b, dt, t);
    }
  }

  void _kopegiYurut(double dt) {
    final w = _alan.width;
    _kopekZipla.adim(dt);
    _kopekT += dt;
    final onceki = _kopekX;
    _kopekX = az ? w * .5 : w * (.5 + .27 * sin(zaman * .55 - 1.2));
    final d = _kopekX - onceki;
    if (!az && d.abs() > .02) _kopekYon += (d.sign - _kopekYon) * min(1, dt * 9);
    _adimFaz += d.abs() * .16 / _kopekB;
  }

  void _balonAdimi(_Balon b, double dt, double t) {
    b.t += dt;
    b.egim.adim(dt);
    b.ez.adim(dt);
    b.merak.adim(dt);
    b.boy.adim(dt);
    switch (b.hal) {
      case _Hal.ucuyor || _Hal.sonuk:
        final f = b.i * 1.9;
        final ruzgar = Offset(sin(t * .7 + f) * 46 + sin(t * 1.7 + f * 2) * 20, sin(t * 1.05 + f * 1.4) * 52) * canli * (b.hal == _Hal.sonuk ? .5 : 1);
        b.hiz += (b.sapma * -7.5 - b.hiz * 1.5 + ruzgar) * dt;
        b.sapma += b.hiz * dt;
        final sinir = 46 * _olcek;
        if (b.sapma.distance > sinir) {
          b.sapma = b.sapma / b.sapma.distance * sinir;
          b.hiz *= .6;
        }
        b.egim.hedef = (b.hiz.dx * .006).clamp(-.35, .35);
      case _Hal.sisiyor:
        b.hiz *= .9;
        b.egim.hedef = 0;
        if (b.t > .26) _patlat(b);
      case _Hal.patladi:
        break;
      case _Hal.ayriliyor:
        b.hiz += Offset(sin(t * 2 + b.i) * 60, -820 - b.i * 90) * _olcek * dt;
        b.sapma += b.hiz * dt;
        b.egim.hedef = (b.hiz.dx * .004).clamp(-.3, .3);
      case _Hal.soniyor:
        _turAt(b, dt);
    }
    b.ip.hedef = -b.hiz.dx * .16 - b.egim.x * 40;
    b.ip.adim(dt);
  }

  static const _turSuresi = 1.7;

  /// Havası kaçan balon ekranda kıvrıla kıvrıla döner, yorgun hâlde yerine gelir
  void _turAt(_Balon b, double dt) {
    final u = b.t / _turSuresi;
    if (u >= 1) {
      b
        ..hal = _Hal.sonuk
        ..t = 0
        ..hiz = Offset.zero
        ..sapma = Offset.zero
        ..boy.hedef = .8
        ..ez.v = 3
        ..egim.x = 0
        ..yon = 0;
      return;
    }
    Offset yolda(double u) {
      final w = _alan.width, h = _alan.height, m = Offset(w * .5, h * .4), bas = atan2(b.ev.dy - m.dy, b.ev.dx - m.dx), k = pow(sin(pi * u), .6).toDouble();
      final a = bas + 2 * pi * u * (b.i.isEven ? 1 : -1);
      final buyuk = m + Offset(cos(a) * w * .36, sin(a) * h * .3), kucuk = kutup(a * 5, min(w, h) * .07) * k;
      return Offset.lerp(b.ev, buyuk, k)! + kucuk;
    }

    b.ucus = yolda(u);
    final d = yolda(min(1, u + .01)) - b.ucus;
    final hedef = atan2(d.dy, d.dx) + pi / 2;
    var fark = (hedef - b.yon + pi) % (2 * pi) - pi;
    if (u > .86) fark = (-b.yon + pi) % (2 * pi) - pi;
    b.yon += fark * min(1, dt * (u > .86 ? 16 : 14));
    b.boy.hedef = 1 - .48 * sin(pi * min(1, u * 1.1)) - .2 * u;
    if (_r.nextDouble() < dt * 28) {
      final arka = b.ucus - kutup(b.yon - pi / 2, 50 * _olcek * b.boy.x);
      _parcalar.add(Parca(ParcaTuru.duman, arka, -d * 6, boy: 5 * _olcek, renk: Colors.white, omur: .45));
    }
    // Yanından geçtiği balonlar savrulur
    for (final o in _balonlar) {
      if (o == b || o.hal != _Hal.ucuyor) continue;
      final f = _yer(o) - b.ucus;
      if (f.distance < 120 * _olcek && f.distance > 1) o.hiz += f / f.distance * 260 * dt;
    }
  }

  void _patlat(_Balon b) {
    final m = _yer(b), renk = _balonRenk[b.i % 4];
    b
      ..hal = _Hal.patladi
      ..t = 0;
    Ses.cal(Efekt.pat);
    HapticFeedback.mediumImpact();
    for (var i = 0; i < 16; i++) {
      final a = 2 * pi * (i + _r.nextDouble() * .6) / 16;
      _parcalar.add(Parca(
        ParcaTuru.kaucuk,
        m + kutup(a, 34 * _olcek),
        kutup(a, 170 + _r.nextDouble() * 190) * _olcek + const Offset(0, -70),
        boy: (7 + _r.nextDouble() * 9) * _olcek,
        renk: i % 3 == 0 ? Color.lerp(renk, Renk.murekkep, .16)! : renk,
        cekim: 460,
        aci: a,
        donus: (_r.nextDouble() - .5) * 16,
        omur: .9 + _r.nextDouble() * .4,
      ));
    }
    for (final o in _balonlar) {
      if (o == b || o.hal == _Hal.patladi) continue;
      final f = _yer(o) - m, u = max(1.0, f.distance);
      o
        ..hal = _Hal.ayriliyor
        ..t = 0
        ..hiz += Offset(f.dx, f.dy * .5) / u * 300 * _olcek / (1 + u / 260)
        ..ez.v = -3
        ..merak.hedef = 1;
    }
    for (final (i, a) in _agac.indexed) {
      a.v += i == 0 ? -2.4 : 2.4;
      _yaprakDok(i, 3);
    }
    _gunesSevinc = 2.5;
    _gunesDon
      ..x = 0
      ..hedef = pi * 2;
    _gunesEz.v = 3;
    _kopekT = 0;
    _kopekZipla.v = 9;
    _kartYay.hedef = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Ses.cal(Efekt.cikcik, ses: .6);
      setState(() => _patlamaYeri = m);
    });
  }

  void _sec(_Balon b) {
    if (_bitti || !b.dokunulur) return;
    final dogru = b.deger == widget.soru.cevap;
    setState(() {
      b
        ..hal = dogru ? _Hal.sisiyor : _Hal.soniyor
        ..t = 0
        ..merak.hedef = 0
        ..ucus = _yer(b);
      if (dogru) _dogru = b;
      // "Hareketi azalt": tur atmadan yerinde söner
      if (!dogru && az) {
        b
          ..hal = _Hal.sonuk
          ..boy.hedef = .8;
      }
    });
    uyandir();
    widget.onYanit(dogru);
  }

  void _yaprakDok(int i, int adet) {
    final m = _agacM(i) - Offset(0, 44 * _agacB);
    for (var k = 0; k < adet; k++) {
      _parcalar.add(Parca(ParcaTuru.yaprak, m + Offset((_r.nextDouble() - .5) * 44, _r.nextDouble() * 20) * _agacB, Offset((_r.nextDouble() - .5) * 60, 10), boy: 6 * _agacB, renk: k.isEven ? Renk.yaprakKoyu : const Color(0xFFBDE37E), cekim: 60, salin: 40, aci: _r.nextDouble() * 6, donus: 2, omur: 1.3));
    }
  }

  void _gunesDokun() {
    _gunesEz.v = -5;
    _gunesDon
      ..x = 0
      ..hedef = pi;
    _gunesSevinc = 1.6;
    Ses.cal(Efekt.yildiz, ses: .4);
    uyandir();
  }

  void _bulutDokun(int i) {
    _bulutEz[i].v = -7;
    _bulutT[i] = 0;
    Ses.cal(Efekt.hop, ses: .4);
    uyandir();
  }

  void _agacDokun(int i) {
    _agac[i].v += _r.nextBool() ? 4 : -4;
    _yaprakDok(i, 6);
    Ses.cal(Efekt.hop, ses: .3);
    uyandir();
  }

  void _kopekDokun() {
    _kopekT = 0;
    _kopekZipla.v = 10;
    Ses.cal(Efekt.hav, ses: .5);
    uyandir();
  }

  _Balon? _balonBul(Offset p) {
    _Balon? en;
    var d = 1.0;
    for (final b in _balonlar) {
      if (!b.dokunulur) continue;
      final f = p - _yer(b), q = (Offset(f.dx / (62 * _olcek * _genis + 8), f.dy / (76 * _olcek + 8))).distance;
      if (q < d) {
        d = q;
        en = b;
      }
    }
    return en;
  }

  void _bas(PointerDownEvent e) {
    final p = e.localPosition;
    _ilkYer[e.pointer] = _sonYer[e.pointer] = _bakis = p;
    if (_bitti) return;
    final b = _balonBul(p);
    _basili[e.pointer] = b;
    b?.ez.v = -3.2;
    uyandir();
  }

  void _kay(PointerMoveEvent e) {
    final p = e.localPosition, once = _sonYer[e.pointer];
    if (once == null) return;
    _sonYer[e.pointer] = _bakis = p;
    if ((p - _ilkYer[e.pointer]!).distance > 26) _suruklendi.add(e.pointer);
    if (_bitti || !_suruklendi.contains(e.pointer)) return;
    // Parmak rüzgâr estirir
    final d = p - once, it = d.distance > 24 ? d / d.distance * 24 : d, r = 130 * _olcek;
    for (final b in _balonlar) {
      if (b.hal != _Hal.ucuyor && b.hal != _Hal.sonuk) continue;
      final u = (_yer(b) - p).distance;
      if (u < r) b.hiz += it * 5.0 * (1 - u / r);
    }
    for (var i = 0; i < 2; i++) {
      if ((_agacM(i) - p).distance < 90 * _agacB) _agac[i].v += it.dx * .03;
    }
    if (d.distance > 3 && _r.nextDouble() < .3) {
      _parcalar.add(Parca(ParcaTuru.ruzgar, p, it * 6, boy: 1, renk: Colors.white, omur: .5, aci: atan2(d.dy, d.dx)));
    }
    uyandir();
  }

  void _kalk(PointerEvent e) {
    final p = e.localPosition, b = _basili.remove(e.pointer), surukle = _suruklendi.remove(e.pointer), vardi = _ilkYer.remove(e.pointer) != null;
    _sonYer.remove(e.pointer);
    if (!vardi || surukle || e is PointerCancelEvent) return;
    if (b != null) return _sec(b);
    if ((p - _gunesM).distance < max(26, _gunesR * 1.2)) return _gunesDokun();
    if (!_bitti && _kartYay.hedef == 1 && _kart.contains(p)) {
      // Karta dokununca sayma baştan başlar
      _kartT = 0;
      return uyandir();
    }
    if ((p - _kopekM + Offset(0, 22 * _kopekB)).distance < 34) return _kopekDokun();
    for (var i = 0; i < 2; i++) {
      if (Rect.fromCenter(center: _agacM(i) - Offset(0, 34 * _agacB), width: 58 * _agacB, height: 84 * _agacB).contains(p)) return _agacDokun(i);
    }
    for (var i = 0; i < 3; i++) {
      if (Rect.fromCenter(center: _bulutM(i), width: 96 * _bulutB, height: max(48, 52 * _bulutB)).contains(p)) return _bulutDokun(i);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, k) {
          _yerlestir(k.biggest);
          final o = _olcek, pb = 260 * o;
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _bas,
            onPointerMove: _kay,
            onPointerUp: _kalk,
            onPointerCancel: _kalk,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(child: ColoredBox(color: zemin(OyunTuru.balon))),
                Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _GokCizer(this)))),
                Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _TepeCizer(_cayir)))),
                Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _CayirCizer(this)))),
                Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _BalonCizer(this)))),
                if (_patlamaYeri case final p?) Positioned(left: p.dx - pb / 2, top: p.dy - pb / 2, width: pb, height: pb, child: Patlama(boyut: pb, sekil: ParcacikSekli.yildiz, adet: 18)),
                for (var i = 0; i < 3; i++) alan(_bulutM(i), Size(90 * _bulutB, 50 * _bulutB), DokunmaAlani(etiket: 'Bulut', onTap: () => _bulutDokun(i))),
                alan(_gunesM, Size.square(_gunesR * 2), DokunmaAlani(etiket: 'Güneş', onTap: _gunesDokun)),
                for (var i = 0; i < 2; i++) alan(_agacM(i) - Offset(0, 34 * _agacB), Size(54 * _agacB, 80 * _agacB), DokunmaAlani(etiket: 'Ağaç', onTap: () => _agacDokun(i))),
                alan(Offset(_alan.width / 2, _tepeY(_alan.width / 2) - 10), const Size(56, 48), DokunmaAlani(etiket: 'Köpek', onTap: _kopekDokun)),
                for (final b in _balonlar)
                  if (b.hal != _Hal.patladi)
                    alan(
                      b.ev,
                      Size(108 * o * _genis, 134 * o),
                      DokunmaAlani(
                        key: ValueKey('secenek_${b.i}'),
                        etiket: '${b.deger} yazan balon${b.hal == _Hal.sonuk || b.hal == _Hal.soniyor ? ', denendi' : ''}',
                        acik: !_bitti && b.dokunulur,
                        onTap: () => _sec(b),
                      ),
                    ),
              ],
            ),
          );
        },
      );
}
