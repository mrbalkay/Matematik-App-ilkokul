// Tahterevalli: iki sayı karşılaştırılır ya da sayılar basamaklara sırayla dizilir.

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

const _levhaRenk = [Renk.gunes, Color(0xFF7FDCEB), Color(0xFFFFA997), Color(0xFFB9AEF5)];
const _levhaAlt = [Renk.gunesKoyu, Color(0xFF3FB3C6), Color(0xFFE8705A), Color(0xFF8577DB)];

class TahterevalliSahnesi extends Sahne {
  const TahterevalliSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<TahterevalliSahnesi> createState() => _TahterevalliSahnesiState();
}

class _TahterevalliSahnesiState extends State<TahterevalliSahnesi> with SingleTickerProviderStateMixin, SahneSaati {
  late final List<int> _sayilar = widget.soru.dizi;
  late final _gorev = KiyasGorevi.values[widget.soru.b];
  late final bool _sirala = widget.soru.topla;

  /// Dizme sırası: sayıların [_sayilar] içindeki yerleri
  late final List<int> _sira = [for (var i = 0; i < _sayilar.length; i++) i]
    ..sort((a, b) => (_sayilar[a] - _sayilar[b]) * (_gorev == KiyasGorevi.artan || _gorev == KiyasGorevi.kucuk ? 1 : -1));

  late final _sars = [for (final _ in _sayilar) Yay(sert: 420, sonum: 9)];
  late final _yol = [for (final _ in _sayilar) Yay(sert: 120, sonum: 15)];
  late final _ziplama = [for (final _ in _sayilar) Yay(sert: 190, sonum: 8)];
  late final List<int> _diger = [for (var i = 0; i < KarakterTuru.values.length; i++) i]..remove(widget.tur.index);

  /// Kalasın eğimi: artıysa sağ uç aşağıdadır
  final _egim = Yay(sert: 34, sonum: 4.2);
  final _tirman = Yay(sert: 70, sonum: 13);
  final _gunes = Yay(sert: 140, sonum: 6);
  double _denge = 0;
  int _konan = 0;
  bool _bitti = false;

  @override
  bool get suruyor => [..._sars, ..._yol, ..._ziplama, _egim, _tirman, _gunes].any((y) => !y.durgun) || _denge > 0;

  @override
  void adim(double dt) {
    for (final y in [..._sars, ..._yol, ..._ziplama, _tirman, _gunes]) {
      y.adim(dt);
    }
    if (_denge > 0) {
      _denge -= dt;
      if (_denge <= 0 && !_bitti) _egim.hedef = 0;
    }
    // Karar verilene kadar iki uç usulca iner çıkar
    if (!_bitti && _denge <= 0 && !az) _egim.hedef = .05 * sin(zaman * 1.5);
    _egim.adim(dt);
  }

  void _dokun(int i) {
    if (_bitti) return;
    final dogru = _sirala ? i == _sira[_konan] : _sayilar[i] == widget.soru.cevap;
    if (_sirala && _sira.indexOf(i) < _konan) return;
    HapticFeedback.lightImpact();
    if (!dogru) {
      _sars[i].v = 46;
      if (!_sirala) _gercekEgim(.5, 1.6);
      uyandir();
      widget.onYanit(false);
      return;
    }
    _ziplama[i].v = 7;
    if (_sirala) {
      _yol[i].hedef = 1;
      _konan++;
      _tirman.hedef = _konan.toDouble();
      Ses.cal(Efekt.hop);
      _bitti = _konan == _sayilar.length;
      if (!_bitti) Ses.konus('${_sayilar[i]}');
    } else {
      _bitti = true;
      _gercekEgim(1, 9);
      Ses.cal(Efekt.dus);
    }
    setState(() {});
    uyandir();
    if (_bitti) widget.onYanit(true);
  }

  /// Büyük sayı ağırdır: onun tarafı iner
  void _gercekEgim(double oran, double sure) {
    _egim.hedef = (_sayilar[1] > _sayilar[0] ? .2 : -.2) * oran;
    _denge = sure;
  }

  void _gunesDokun() {
    _gunes.v = 5;
    Ses.cal(Efekt.hop, ses: .4);
    uyandir();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, k) {
          final b = k.biggest;
          return AnimatedBuilder(
            animation: kare,
            builder: (_, _) => Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(child: CustomPaint(painter: _ParkCizer(this))),
                Positioned(right: 8, top: 0, width: 84, height: 84, child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _gunesDokun)),
                if (_sirala) ..._merdiven(b) else ..._kalas(b),
              ],
            ),
          );
        },
      );

  double _levhaBoy(Size b) => min(b.height * .2, _sirala ? b.width / (_sayilar.length + .6) * .7 : 96.0).clamp(52.0, 120.0);

  /// Tahterevallideki iki levha yan yana sığmalı
  double _levhaEn(int i, Size b) {
    final boy = _levhaBoy(b), en = max(boy * 1.25, boy * (.5 + .46 * '${_sayilar[i]}'.length));
    return min(en, _sirala ? min(b.width / _sayilar.length, 170.0) * .93 : b.width * .4);
  }

  Widget _levha(int i, Size b, {double olcek = 1}) {
    final boy = _levhaBoy(b), n = _sayilar[i], sirada = widget.ipucu && !_bitti && (_sirala ? _sira[min(_konan, _sira.length - 1)] == i : false);
    return Transform.translate(
      offset: Offset(_sars[i].x, 0),
      child: Transform.scale(
        scale: olcek * (1 + .12 * _ziplama[i].x),
        child: Semantics(
          button: true,
          label: '$n',
          excludeSemantics: true,
          onTap: () => _dokun(i),
          child: GestureDetector(
            key: ValueKey('sayi_$i'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _dokun(i),
            child: Container(
              width: _levhaEn(i, b),
              height: boy,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _levhaRenk[i],
                borderRadius: BorderRadius.circular(boy * .28),
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: [BoxShadow(color: _levhaAlt[i], offset: const Offset(0, 6)), if (sirada) const BoxShadow(color: Colors.white, blurRadius: 14, spreadRadius: 7)],
              ),
              child: FittedBox(child: _rakamlar(n, boy)),
            ),
          ),
        ),
      ),
    );
  }

  /// Yanlıştan sonra karşılaştırmayı belirleyen basamak renklenir
  Widget _rakamlar(int n, double boy) {
    final s = '$n';
    if (!widget.ipucu) return Text(s, style: yazi(boy * .58, satir: 1));
    final l = [for (final x in _sayilar) '$x'], en = l.map((x) => x.length).reduce(max);
    final h = [for (final x in l) x.padLeft(en)];
    final yer = [for (var i = 0; i < en; i++) i].firstWhere((i) => h.map((x) => x[i]).toSet().length > 1, orElse: () => 0) - (en - s.length);
    return Text.rich(TextSpan(children: [for (var i = 0; i < s.length; i++) TextSpan(text: s[i], style: yazi(boy * .58, satir: 1, renk: i == yer ? Renk.narKoyu : Renk.murekkep.withValues(alpha: .62)))]));
  }

  List<Widget> _kalas(Size b) {
    final boy = _levhaBoy(b), kar = min(b.width * .27, b.height * .34), zeminY = b.height * .86, yari = min(min(b.width * .29, b.height * .8), 300.0), dx = b.width / 2;
    final destek = min(b.height * .2, 96.0);
    return [
      for (final (i, yon) in const [(0, -1.0), (1, 1.0)])
        Builder(builder: (_) {
          final a = _egim.x, u = Offset(dx + yon * yari * cos(a), zeminY - destek + yon * yari * sin(a));
          final z = max(0.0, _ziplama[i].x) * 26;
          return Positioned(
            left: u.dx - b.width * .24,
            width: b.width * .48,
            top: u.dy - kar * 1.12 - boy - 14 - z,
            child: Column(
              children: [
                _levha(i, b),
                const SizedBox(height: 10),
                Transform.rotate(
                  angle: a * .5,
                  child: Karakter(
                    tur: i == 0 ? widget.tur : KarakterTuru.values[_diger[widget.soru.a % _diger.length]],
                    kiyafet: i == 0 ? widget.kiyafet : Kiyafet.yok,
                    ruh: _bitti ? Ruh.mutlu : Ruh.bosta,
                    boyut: kar,
                  ),
                ),
              ],
            ),
          );
        }),
      if (_bitti)
        Positioned(
          left: dx + (_sayilar[0] == widget.soru.cevap ? -1 : 1) * yari - 120,
          top: zeminY - destek - kar - boy - 80,
          child: const Patlama(sekil: ParcacikSekli.yildiz),
        ),
    ];
  }

  Rect basamak(Size b, int k) {
    final n = _sayilar.length, en = min(b.width * .94, 720.0) / (n + .7), sol = (b.width - en * (n + .7)) / 2 + en * .7, alt = b.height;
    final artan = _gorev == KiyasGorevi.artan, kat = artan ? k : n - 1 - k;
    final boy = b.height * (.19 + .09 * kat);
    return Rect.fromLTWH(sol + en * k, alt - boy, en, boy);
  }

  List<Widget> _merdiven(Size b) {
    final n = _sayilar.length, boy = _levhaBoy(b), ust = b.height * .15 + boy / 2, aralik = min(b.width / n, 170.0);
    Offset ev(int i) => Offset(b.width / 2 + (i - (n - 1) / 2) * aralik, ust + (i.isOdd ? boy * .28 : 0) + 4 * sin(zaman * 1.7 + i * 2) * canli);
    Offset yuva(int i) {
      final r = basamak(b, _sira.indexOf(i));
      return Offset(r.center.dx, r.top + r.width * .36);
    }

    // Oyuncu, konan her sayıyla bir basamak ilerler
    final kar = min(b.width / (n + .6) * .86, b.height * .27), t = _tirman.x.clamp(0.0, n.toDouble()), k = (t - 1).clamp(0.0, n - 1.0);
    final a = basamak(b, k.floor()), c = basamak(b, k.ceil()), u = k - k.floor();
    final once = t < 1 ? 1 - t : 0.0;
    final yer = Offset(a.center.dx + (c.center.dx - a.center.dx) * u - once * a.width * .86, a.top + (c.top - a.top) * u + once * (b.height * .965 - a.top)) - Offset(0, 30 * sin(pi * (t - t.floor())));
    return [
      Positioned(left: yer.dx - kar / 2, top: yer.dy - kar * 1.1, child: Karakter(tur: widget.tur, kiyafet: widget.kiyafet, ruh: _bitti ? Ruh.dans : Ruh.bosta, boyut: kar)),
      for (var i = 0; i < n; i++)
        Builder(builder: (_) {
          final v = _yol[i].x.clamp(0.0, 1.06), p = Offset.lerp(ev(i), yuva(i), v)!;
          final en = _levhaEn(i, b), sigan = basamak(b, 0).width * .94 / en;
          return Positioned(left: p.dx - en / 2, top: p.dy - boy / 2, child: _levha(i, b, olcek: 1 + (min(1.0, sigan) - 1) * v));
        }),
      if (_bitti) Positioned(left: yer.dx - 120, top: yer.dy - kar - 90, child: const Patlama(sekil: ParcacikSekli.yildiz)),
    ];
  }
}

class _ParkCizer extends CustomPainter {
  _ParkCizer(this.s);
  final _TahterevalliSahnesiState s;

  @override
  void paint(Canvas c, Size z) {
    final w = z.width, h = z.height, t = s.zaman * s.canli;
    c.drawRect(Rect.fromLTWH(0, -2, w, h + 2), boya(zemin(s.widget.soru.oyun)));
    // Güneş
    c
      ..save()
      ..translate(w - 48, 42)
      ..scale(1 + .1 * s._gunes.x)
      ..rotate(t * .15 + s._gunes.x * .6);
    for (var i = 0; i < 10; i++) {
      c
        ..rotate(pi / 5)
        ..drawRRect(RRect.fromLTRBR(-3.5, -40, 3.5, -29, const Radius.circular(3)), boya(const Color(0xFFFFE08A)));
    }
    c
      ..restore()
      ..drawCircle(Offset(w - 48, 42), 25, boya(Renk.gunes));
    gozCiz(c, Offset(w - 56, 40), Offset(w - 41, 40), 2.8, kapali: kirp(t, 2), mutlu: s._gunes.x.abs() > .1 || s._bitti);
    for (var i = 0; i < 3; i++) {
      final x = (w * (.1 + i * .36) + t * (5 + i * 2)) % (w + 120) - 60, y = h * (.07 + .09 * (i.isOdd ? 1 : 0)), b = .8 + .2 * i;
      for (final (dx, dy, r) in const [(-22.0, 4.0, 13.0), (0.0, -3.0, 19.0), (22.0, 4.0, 14.0)]) {
        c.drawCircle(Offset(x + dx * b, y + dy * b), r * b, boya(const Color(0xCCFFFFFF)));
      }
    }
    // Tepeler
    c
      ..drawOval(Rect.fromLTWH(-w * .3, h * .55, w * 1.0, h * .8), boya(const Color(0xFF9CDDA6)))
      ..drawOval(Rect.fromLTWH(w * .35, h * .6, w * 1.0, h * .8), boya(const Color(0xFF83D191)))
      ..drawRect(Rect.fromLTWH(0, h * .84, w, h * .17), boya(const Color(0xFF6CCB7B)));
    for (final (x, b) in [(w * .07, 1.0), (w * .93, .85)]) {
      final y = h * .8, e = .03 * sin(t * 1.3 + x);
      c
        ..save()
        ..translate(x, y)
        ..rotate(e)
        ..drawRRect(RRect.fromLTRBR(-5 * b, -44 * b, 5 * b, 0, const Radius.circular(4)), boya(const Color(0xFFA8612F)))
        ..drawCircle(Offset(0, -62 * b), 27 * b, boya(Renk.yaprak))
        ..drawCircle(Offset(-9 * b, -69 * b), 9 * b, boya(const Color(0xFF5CC97C)))
        ..restore();
    }
    for (var i = 0; i < 7; i++) {
      final x = w * (.06 + i * .15), y = h * (.9 + .05 * (i % 2));
      for (var k = 0; k < 5; k++) {
        c.drawCircle(Offset(x, y) + kutup(k * 2 * pi / 5 + t * .2, 4.4), 3, boya(i.isEven ? Colors.white : const Color(0xFFFFC7D9)));
      }
      c.drawCircle(Offset(x, y), 2.7, boya(Renk.gunes));
    }
    s._sirala ? _basamaklar(c, z) : _tahta(c, z);
  }

  void _tahta(Canvas c, Size z) {
    final yari = min(min(z.width * .29, z.height * .8), 300.0), zeminY = z.height * .86, destek = min(z.height * .2, 96.0), m = Offset(z.width / 2, zeminY - destek);
    c
      ..drawOval(Rect.fromCenter(center: Offset(m.dx, zeminY + 10), width: yari * 1.5, height: 22), boya(const Color(0x331C2B5A)))
      ..drawPath(
          Path()
            ..moveTo(m.dx - 9, m.dy)
            ..lineTo(m.dx + 9, m.dy)
            ..lineTo(m.dx + destek * .5, zeminY + 12)
            ..lineTo(m.dx - destek * .5, zeminY + 12)
            ..close(),
          boya(Renk.nar))
      ..save()
      ..translate(m.dx, m.dy)
      ..rotate(s._egim.x);
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, 4), width: yari * 2.5, height: 18), const Radius.circular(9));
    c
      ..drawRRect(r.shift(const Offset(0, 6)), boya(const Color(0xFF8A4A1F)))
      ..drawRRect(r, boya(const Color(0xFFF2AE5F)));
    for (final y in const [-1.0, 1.0]) {
      c.drawLine(Offset(y * yari * .62, 0), Offset(y * yari * .62, -24), cizgi(Renk.gece, 7));
      c.drawLine(Offset(y * yari * .62 - 11, -24), Offset(y * yari * .62 + 11, -24), cizgi(Renk.gece, 7));
    }
    c
      ..restore()
      ..drawCircle(m + const Offset(0, 4), 10, boya(Renk.gunes))
      ..drawCircle(m + const Offset(0, 4), 4, boya(Renk.gunesKoyu));
  }

  void _basamaklar(Canvas c, Size z) {
    for (var k = 0; k < s._sayilar.length; k++) {
      final r = s.basamak(z, k), dolu = k < s._konan, sirada = k == s._konan && !s._bitti;
      c
        ..drawRect(r, boya(k.isEven ? const Color(0xFFF2AE5F) : const Color(0xFFEBA04C)))
        ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left - 2, r.top - 4, r.width + 4, 14), const Radius.circular(7)), boya(const Color(0xFFFFD79A)));
      if (!dolu) {
        final y = Rect.fromCenter(center: Offset(r.center.dx, r.top + r.width * .36), width: r.width * .8, height: min(r.width * .5, s._levhaBoy(z)));
        c
          ..drawRRect(RRect.fromRectAndRadius(y, const Radius.circular(14)), boya(const Color(0x40A8612F)))
          ..drawRRect(RRect.fromRectAndRadius(y.inflate(sirada ? 2 * sin(s.zaman * 4) * s.canli : 0), const Radius.circular(14)), cizgi(sirada ? Colors.white : const Color(0x55FFFFFF), 3));
      }
    }
  }

  @override
  bool shouldRepaint(_ParkCizer o) => true;
}
