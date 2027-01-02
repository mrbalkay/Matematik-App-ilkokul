// Dolap: karakter seçilir, kıyafet denenir ve yıldızla alınır.

import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import '../karakterler/cikartma.dart';
import '../karakterler/cikartma_cizim.dart';
import '../karakterler/efektler.dart';
import '../karakterler/karakter.dart';
import '../oyunlar/oyun_ekrani.dart';
import 'dolap_cizim.dart';
import 'muzik_dugmesi.dart';

class DolapEkrani extends StatefulWidget {
  const DolapEkrani({super.key});

  @override
  State<DolapEkrani> createState() => _DolapEkraniState();
}

class _DolapEkraniState extends State<DolapEkrani> with TickerProviderStateMixin {
  late final _bos = AnimationController(vsync: this, duration: cikartmaDongusu);

  static const _adlar = {
    Kiyafet.yok: 'Sade',
    Kiyafet.atki: 'Atkı',
    Kiyafet.kasif: 'Kâşif şapkası',
    Kiyafet.konduktor: 'Kondüktör şapkası',
    Kiyafet.asci: 'Aşçı şapkası',
    Kiyafet.astronot: 'Astronot giysisi',
    Kiyafet.kral: 'Taç',
  };

  /// 0..0.5 kapanır, 0.5..1 açılır. Giriş yarıdan başlar: perde açılır.
  late final _perde = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
  late final _giy = AnimationController(vsync: this, duration: const Duration(milliseconds: 520), value: 1);
  late final _don = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100), value: 1);
  late final _ode = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000), value: 1);
  late final _hayir = AnimationController(vsync: this, duration: const Duration(milliseconds: 520), value: 1);

  late final Durum _durum = context.read<Durum>();
  late KarakterTuru _gorunen = _durum.profil?.tur ?? KarakterTuru.kedi;

  /// Alınmadan denenen kıyafet; yoksa null
  Kiyafet? _deneme;
  String _mesaj = 'Bugün ne giyelim? Askılara dokun.';
  Ruh _ruh = Ruh.bosta;
  Timer? _ruhSure, _sevinc;
  int _patlama = 0;
  bool _basladi = false, _az = false;

  @override
  void initState() {
    super.initState();
    _perde.addListener(() {
      final t = _durum.profil?.tur;
      if (_perde.value >= .5 && t != null && t != _gorunen) setState(() => _gorunen = t);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _az = hareketAz(context);
    _az ? _bos.value = 0 : (_bos.isAnimating ? null : _bos.repeat());
    if (_basladi) return;
    _basladi = true;
    _az ? _perde.value = 1 : _perde.forward(from: .5);
  }

  @override
  void dispose() {
    _ruhSure?.cancel();
    _sevinc?.cancel();
    for (final c in [_bos, _perde, _giy, _don, _ode, _hayir]) {
      c.dispose();
    }
    Ses.sus();
    super.dispose();
  }

  void _soyle(String m, Ruh r) {
    Ses.konus(m);
    _ruhSure?.cancel();
    setState(() {
      _mesaj = m;
      _ruh = r;
    });
    _ruhSure = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _ruh = Ruh.bosta);
    });
  }

  void _turSec(KarakterTuru t) {
    Ses.cal(switch (t) {
      KarakterTuru.kedi => Efekt.miyav,
      KarakterTuru.kopek => Efekt.hav,
      KarakterTuru.penguen => Efekt.cikcik,
      KarakterTuru.tavsan => Efekt.hop,
    });
    if (t == _durum.profil?.tur) return _giy.forward(from: 0).ignore();
    _durum.turSec(t);
    if (_az) {
      setState(() => _gorunen = t);
    } else {
      // Yarıda yeniden seçilirse perde bulunduğu açıklıktan kapanır
      final v = _perde.value;
      if (v >= .5) _perde.forward(from: 1 - v);
    }
    _soyle('Merhaba! Ben ${t.ad}.', Ruh.mutlu);
  }

  void _kiyafetSec(Kiyafet k) {
    final p = _durum.profil;
    if (p == null) return;
    HapticFeedback.lightImpact();
    Ses.cal(Efekt.hop);
    _giy.forward(from: 0);
    if (p.dolap.contains(k)) {
      _durum.kiyafetAl(k);
      _deneme = null;
      _soyle(k == Kiyafet.yok ? 'Sade hâlim de çok güzel!' : '${_adlar[k]} bana çok yakıştı!', Ruh.mutlu);
      return;
    }
    _deneme = k;
    final eksik = k.fiyat - p.yildiz;
    _soyle(eksik > 0 ? 'Ne güzel! $eksik yıldız daha topla, senin olsun.' : 'Çok güzel! İstersen alalım.', Ruh.mutlu);
  }

  void _al() {
    final k = _deneme, p = _durum.profil;
    if (k == null || p == null) return;
    final eksik = k.fiyat - p.yildiz;
    if (!_durum.kiyafetAl(k)) {
      Ses.cal(Efekt.hop, ses: .5);
      _hayir.forward(from: 0);
      _soyle('$eksik yıldız daha topla, senin olsun.', Ruh.dusunuyor);
      return;
    }
    HapticFeedback.mediumImpact();
    _deneme = null;
    Ses.cal(Efekt.para);
    _soyle('Yaşasın! ${_adlar[k]} artık senin.', Ruh.mutlu);
    if (_az) return _kutla();
    _ode.forward(from: 0);
    _sevinc?.cancel();
    _sevinc = Timer(const Duration(milliseconds: 620), _kutla);
  }

  void _kutla() {
    if (!mounted) return;
    Ses.cal(Efekt.kutlama);
    setState(() => _patlama++);
    if (!_az) _don.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final d = context.watch<Durum>(), p = d.profil;
    final giyili = p?.kiyafet ?? Kiyafet.yok, gosterilen = _deneme ?? giyili;
    return Scaffold(
      backgroundColor: const Color(0xFFFFEFCB),
      body: LayoutBuilder(builder: (context, k) {
        final w = k.maxWidth, h = k.maxHeight, kisa = h < 720, genis = w > 600, b = MediaQuery.paddingOf(context);
        final alt = (genis ? 120.0 : (kisa ? 76.0 : 92.0)) + b.bottom, ray = genis ? 284.0 : (kisa ? 176.0 : 208.0), turler = genis ? 160.0 : (kisa ? 82.0 : 104.0);
        final sahne = h - alt - ray - turler, sacak = b.top + 30;
        // Karakter: saçağın altı ile zemin arasına, şapka ve dik kulak payıyla sığar
        final zemin = sahne - (kisa ? 20 : 30), boy = min(zemin - sacak - (kisa ? 54 : 44), (genis ? 420 : 300) * 1.0), en = boy / 1.15;
        final ayna = Rect.fromCenter(center: Offset(w / 2, zemin - boy * .53), width: min(en * 1.16, w * .62), height: boy * 1.02);
        return Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: sahne,
              child: ClipRect(
                child: Stack(
                  children: [
                    Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: SahneCizer(ayna: ayna, zemin: zemin)))),
                    Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: SahneIsikCizer(_bos, ayna)))),
                    if (_patlama > 0) Positioned(left: w / 2 - en * .9, top: zemin - boy * .5 - en * .9, child: Patlama(key: ValueKey(_patlama), boyut: en * 1.8, sekil: ParcacikSekli.yildiz, adet: 26, tohum: _patlama)),
                    Positioned(left: (w - en) / 2, width: en, bottom: sahne - zemin - 2, height: boy, child: _karakter(gosterilen, en)),
                    Positioned.fill(child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: PerdeCizer(kapali: _perde, bos: _bos, ust: sacak, alt: zemin + 2))))),
                  ],
                ),
              ),
            ),
            Positioned(
              left: genis ? 40 : 12,
              right: genis ? 40 : 12,
              top: sahne,
              height: turler,
              child: Row(
                children: [
                  for (final t in KarakterTuru.values)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: genis ? 8 : 4, vertical: kisa ? 5 : 9),
                        child: _TurDugmesi(t, key: ValueKey('tur_${t.name}'), secili: p?.tur == t, onTap: () => _turSec(t)),
                      ),
                    ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: sahne + turler,
              height: ray,
              child: _Askilar(giyili: giyili, secili: gosterilen, dolap: p?.dolap ?? const {}, yildiz: p?.yildiz ?? 0, onSec: _kiyafetSec),
            ),
            Positioned(left: 0, right: 0, bottom: 0, height: alt, child: _altBolum(p, kisa, genis, b.bottom)),
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(child: CustomPaint(painter: OdemeCizer(_ode, Offset(w - 90, b.top + 30), Offset(w / 2, zemin - boy * .5)))),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              top: b.top + 8,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ZiplayanDugme(etiket: 'Haritaya dön', kalinlik: 4, dolgu: EdgeInsets.zero, onTap: () => Navigator.of(context).maybePop(), child: const Icon(Icons.arrow_back_ios_new_rounded, color: Renk.murekkep)),
                  const Spacer(),
                  const MuzikDugmesi(),
                  const SizedBox(width: 8),
                  AnimatedBuilder(
                    animation: _hayir,
                    builder: (_, c) => Transform.scale(scale: 1 + .16 * tumsek(_hayir.value, 0, 1), child: c),
                    child: YildizRozeti(p?.yildiz ?? 0),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _karakter(Kiyafet kiyafet, double en) => AnimatedBuilder(
        animation: Listenable.merge([_giy, _don]),
        builder: (_, c) {
          final d = _don.value, g = yay(_giy.value, 0, 1, 2) * (_az ? .03 : .11), ez = tumsek(d, 0, .14) * .12 + tumsek(d, .78, .94) * .1;
          var x = cos(2 * pi * 2 * yum(d, .1, .82));
          if (x.abs() < .06) x = .06;
          return Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.translationValues(0, -en * .16 * tumsek(d, .12, .82), 0)..scaleByDouble(x * (1 + g + ez), 1 - g - ez, 1, 1),
            child: c,
          );
        },
        child: Karakter(
          tur: _gorunen,
          ruh: _ruh,
          kiyafet: kiyafet,
          boyut: en,
          onDokun: () {
            _giy.forward(from: 0);
            _soyle('Hihi, gıdıklandım!', Ruh.mutlu);
          },
        ),
      );

  Widget _altBolum(Profil? p, bool kisa, bool genis, double bosluk) {
    final k = _deneme, yeter = k != null && (p?.yildiz ?? 0) >= k.fiyat, punto = genis ? 27.0 : (kisa ? 17.0 : 19.0);
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(genis ? 40 : 20, 0, genis ? 40 : 16, bosluk),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOutBack,
                transitionBuilder: (c, a) => ScaleTransition(scale: a, alignment: Alignment.centerLeft, child: c),
                layoutBuilder: (c, o) => Stack(alignment: Alignment.centerLeft, children: [?c]),
                child: Text(_mesaj, key: ValueKey(_mesaj), maxLines: 3, overflow: TextOverflow.ellipsis, style: yazi(punto, kalinlik: FontWeight.w700, satir: 1.18)),
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutBack,
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: k == null
                ? const SizedBox.shrink()
                : Padding(
                    key: ValueKey(k),
                    padding: const EdgeInsets.only(left: 12),
                    child: AnimatedBuilder(
                      animation: _hayir,
                      builder: (_, c) => Transform.translate(offset: Offset(12 * yay(_hayir.value, 0, 1, 3), 0), child: c),
                      child: ZiplayanDugme(
                        key: const ValueKey('kiyafet_al'),
                        etiket: '${_adlar[k]} al, ${k.fiyat} yıldız',
                        renk: yeter ? Renk.gunes : const Color(0xFFE6F0F8),
                        altRenk: yeter ? Renk.gunesKoyu : const Color(0xFFBFD0E2),
                        yaricap: 32,
                        dolgu: EdgeInsets.symmetric(horizontal: genis ? 32 : 18, vertical: kisa ? 9 : 12),
                        onTap: _al,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Al', style: yazi(genis ? 30 : 23)),
                            const SizedBox(width: 8),
                            Icon(Icons.star_rounded, color: yeter ? Colors.white : Renk.gunes, size: genis ? 36 : 28),
                            const SizedBox(width: 2),
                            Text('${k.fiyat}', style: yazi(genis ? 30 : 23)),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Karakter seçme düğmesi
class _TurDugmesi extends StatefulWidget {
  const _TurDugmesi(this.tur, {super.key, required this.secili, required this.onTap});
  final KarakterTuru tur;
  final bool secili;
  final VoidCallback onTap;

  @override
  State<_TurDugmesi> createState() => _TurDugmesiState();
}

class _TurDugmesiState extends State<_TurDugmesi> {
  bool _basili = false;

  void _bas(bool v) {
    if (mounted && v != _basili) setState(() => _basili = v);
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: widget.secili,
        label: widget.tur.ad,
        excludeSemantics: true,
        onTap: widget.onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _bas(true),
          onTapCancel: () => _bas(false),
          onTapUp: (_) => _bas(false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _basili ? .9 : 1,
            duration: const Duration(milliseconds: 260),
            curve: _basili ? Curves.easeOut : Curves.elasticOut,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              decoration: BoxDecoration(
                color: widget.secili ? Renk.gunes : Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [BoxShadow(color: widget.secili ? Renk.gunesKoyu : const Color(0xFFEBD7A4), offset: const Offset(0, 4))],
              ),
              child: LayoutBuilder(builder: (_, k) {
                final p = k.maxHeight > 110 ? 22.0 : 15.0, b = min((k.maxHeight - p * 1.2 - 8) / 1.15, k.maxWidth * .8);
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Karakter(tur: widget.tur, boyut: b, dokunulur: false, ruh: widget.secili ? Ruh.mutlu : Ruh.bosta),
                    const SizedBox(height: 2),
                    FittedBox(fit: BoxFit.scaleDown, child: Text(widget.tur.ad, maxLines: 1, style: yazi(p))),
                  ],
                );
              }),
            ),
          ),
        ),
      );
}

/// Askıların sarkaç hareketi: kaydırma ve dokunma iter, yay geri çeker.
class _Sarkac extends ChangeNotifier {
  final aci = List.filled(Kiyafet.values.length, 0.0);
  final _hiz = List.filled(Kiyafet.values.length, 0.0);
  double _zaman = 0;

  void it(int i, double v) => _hiz[i] = (_hiz[i] + v).clamp(-5.0, 5.0);

  void hepsiniIt(double v) {
    for (var i = 0; i < aci.length; i++) {
      // Komşular azıcık farklı ağırlıkta: hep birlikte değil, art arda sallanırlar
      it(i, v * (.8 + (i * 37 % 10) * .05));
    }
  }

  void ilerle(double dt) {
    _zaman += dt;
    for (var i = 0; i < aci.length; i++) {
      final hedef = .035 * sin(_zaman * 1.7 + i * 1.1);
      _hiz[i] += (-52 * (aci[i] - hedef) - 3.2 * _hiz[i]) * dt;
      aci[i] = (aci[i] + _hiz[i] * dt).clamp(-.6, .6);
    }
    notifyListeners();
  }
}

class _Askilar extends StatefulWidget {
  const _Askilar({required this.giyili, required this.secili, required this.dolap, required this.yildiz, required this.onSec});
  final Kiyafet giyili, secili;
  final Set<Kiyafet> dolap;
  final int yildiz;
  final ValueChanged<Kiyafet> onSec;

  @override
  State<_Askilar> createState() => _AskilarState();
}

class _AskilarState extends State<_Askilar> with SingleTickerProviderStateMixin {
  final _sarkac = _Sarkac();
  late final Ticker _saat;
  ScrollController? _kaydir;
  Duration _once = Duration.zero;
  double _konum = 0, _en = 100;

  /// İki uçtaki pay: sallanan askının etiketi ekrandan taşmasın
  static const _pay = 38.0;

  @override
  void initState() {
    super.initState();
    _saat = createTicker((t) {
      // Takılan karelerde yay patlamasın
      _sarkac.ilerle(((t - _once).inMicroseconds / 1e6).clamp(0, 1 / 30));
      _once = t;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (hareketAz(context)) {
      _saat.stop();
    } else if (!_saat.isActive) {
      _once = Duration.zero;
      _saat.start();
      _sarkac.hepsiniIt(2.4);
    }
  }

  @override
  void dispose() {
    _saat.dispose();
    _sarkac.dispose();
    _kaydir?.dispose();
    super.dispose();
  }

  double _hedef(int i, double w) => max(0, min(Kiyafet.values.length * _en + 2 * _pay - w, _pay + (i + .5) * _en - w / 2));

  void _dokun(int i, double w) {
    _sarkac.it(i, i.isEven ? 2.8 : -2.8);
    if (i > 0) _sarkac.it(i - 1, -1.4);
    if (i + 1 < Kiyafet.values.length) _sarkac.it(i + 1, 1.4);
    widget.onSec(Kiyafet.values[i]);
    final c = _kaydir;
    if (c == null || !c.hasClients) return;
    final h = _hedef(i, w);
    hareketAz(context) ? c.jumpTo(h) : unawaited(c.animateTo(h, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
        final w = k.maxWidth, h = k.maxHeight, n = Kiyafet.values.length, genis = w > 600;
        // Telefonda sıranın sürdüğü belli olsun diye son askı yarım görünür
        _en = (w - _pay) / (genis ? 5.5 : 3.5);
        final c = _kaydir ??= ScrollController(initialScrollOffset: _konum = _hedef(widget.giyili.index, w));
        final gorsel = min(_en * .98, h * .56);
        return Stack(
          children: [
            Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: const RayCizer(17)))),
            NotificationListener<ScrollUpdateNotification>(
              onNotification: (b) {
                final d = b.metrics.pixels - _konum;
                _konum = b.metrics.pixels;
                if (_saat.isActive) _sarkac.hepsiniIt(d * .045);
                return false;
              },
              child: ListView.builder(
                controller: c,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: _pay),
                clipBehavior: Clip.none,
                itemExtent: _en,
                itemCount: n,
                itemBuilder: (_, i) => _aski(i, w, gorsel),
              ),
            ),
          ],
        );
      });

  Widget _aski(int i, double w, double gorsel) {
    final k = Kiyafet.values[i], secili = k == widget.secili, senin = widget.dolap.contains(k), giyili = k == widget.giyili, genis = w > 600;
    final durum = giyili ? 'üzerinde' : (senin ? 'senin' : '${k.fiyat} yıldız');
    final p = genis ? 20.0 : 16.0;
    return Semantics(
      button: true,
      selected: secili,
      label: '${k.ad}, $durum',
      excludeSemantics: true,
      onTap: () => _dokun(i, w),
      child: GestureDetector(
        key: ValueKey('aski_${k.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _dokun(i, w),
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _sarkac,
            builder: (_, c) => Transform.rotate(angle: _sarkac.aci[i], alignment: Alignment.topCenter, origin: const Offset(0, 14), child: c),
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: AnimatedScale(
                scale: secili ? 1 : .88,
                alignment: Alignment.topCenter,
                duration: const Duration(milliseconds: 420),
                curve: Curves.elasticOut,
                child: Column(
                  children: [
                    CustomPaint(size: Size.square(gorsel), painter: AskiCizer(k)),
                    CustomPaint(size: Size(2.5, genis ? 12 : 5), painter: const _Ip()),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: min(_en * .86, 130),
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: genis ? 6 : 3),
                      decoration: BoxDecoration(
                        color: giyili ? const Color(0xFFBDEBC8) : (secili ? Renk.gunes : Colors.white),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: giyili ? Renk.yaprak : (secili ? Renk.gunesKoyu : const Color(0xFFEBD7A4)), offset: const Offset(0, 3))],
                      ),
                      child: Column(
                        children: [
                          FittedBox(fit: BoxFit.scaleDown, child: Text(k.ad, maxLines: 1, style: yazi(p))),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (giyili) Icon(Icons.check_circle_rounded, size: p + 2, color: Renk.yaprakKoyu),
                                if (!senin) Icon(Icons.star_rounded, size: p + 5, color: secili ? Colors.white : const Color(0xFFF2B000)),
                                const SizedBox(width: 2),
                                Text(giyili ? 'Üzerinde' : (senin ? 'Senin' : '${k.fiyat}'), style: yazi(p - 1, kalinlik: FontWeight.w700)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ip extends CustomPainter {
  const _Ip();

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFA8612F));

  @override
  bool shouldRepaint(_Ip o) => false;
}
