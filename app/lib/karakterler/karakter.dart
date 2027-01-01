// Hareketli, dokunulabilir karakterler.

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import 'karakter_cizim.dart';
import 'karakter_kukla.dart';
import 'karakter_poz.dart';

enum KarakterTuru {
  kedi('Mırnav'),
  kopek('Karabaş'),
  tavsan('Pamuk'),
  penguen('Paytak');

  const KarakterTuru(this.ad);
  final String ad;
}

/// Karakterin o anki hâli
enum Ruh { bosta, mutlu, dusunuyor, konusuyor, uykulu, dans }

enum Kiyafet {
  yok('Sade', 0),
  atki('Atkı', 0),
  kasif('Kâşif', 20),
  konduktor('Kondüktör', 30),
  asci('Aşçı', 40),
  astronot('Astronot', 60),
  kral('Taç', 80);

  const Kiyafet(this.ad, this.fiyat);
  final String ad;
  final int fiyat;
}

/// [boyut] genişliktir; yükseklik boyut * 1.15.
class Karakter extends StatefulWidget {
  const Karakter({super.key, this.tur = KarakterTuru.kedi, this.ruh = Ruh.bosta, this.kiyafet = Kiyafet.yok, this.boyut = 120, this.dokunulur = true, this.yatakta = false, this.onDokun});

  final KarakterTuru tur;
  final Ruh ruh;
  final Kiyafet kiyafet;
  final double boyut;

  /// false: dokunma algılamaz (düğme içindeyken)
  final bool dokunulur;

  /// Yorganın altında yatar: kuyruğu görünmez
  final bool yatakta;
  final VoidCallback? onDokun;

  @override
  State<Karakter> createState() => _KarakterState();
}

/// Aynı anda birçok karaktere dokunulsa da sesler üst üste binmez
DateTime _sonSes = DateTime(2000);

class _KarakterState extends State<Karakter> with SingleTickerProviderStateMixin {
  late Kukla _kukla = _kur();
  late final Ticker _saat = createTicker(_ilerle);
  Duration _onceki = Duration.zero;
  double _birikim = 0;
  bool _izliyor = false;
  bool _basili = false;

  Kukla _kur() => Kukla(widget.tur, widget.kiyafet, widget.ruh)..yatakta = widget.yatakta;

  final List<Duration> _dokunuslar = [];
  final Stopwatch _sayac = Stopwatch()..start();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _kukla.durakla(hareketAz(context));
    _izle();
    _uyandir();
  }

  @override
  void didUpdateWidget(Karakter e) {
    super.didUpdateWidget(e);
    if (e.tur != widget.tur) {
      _kukla.dispose();
      _kukla = _kur()..durakla(hareketAz(context));
    } else {
      _kukla
        ..kiyafet = widget.kiyafet
        ..ruh = widget.ruh;
      if (e.kiyafet != widget.kiyafet) _kukla.yenile();
    }
    _izle();
    _uyandir();
  }

  @override
  void dispose() {
    if (_izliyor) GestureBinding.instance.pointerRouter.removeGlobalRoute(_isaretci);
    _saat.dispose();
    _kukla.dispose();
    super.dispose();
  }

  /// Parmak ekranın neresinde olursa olsun gözler onu izler
  void _izle() {
    final istenen = widget.dokunulur && !_kukla.duragan;
    if (istenen == _izliyor) return;
    _izliyor = istenen;
    final y = GestureBinding.instance.pointerRouter;
    istenen ? y.addGlobalRoute(_isaretci) : y.removeGlobalRoute(_isaretci);
  }

  void _isaretci(PointerEvent e) {
    if (e is! PointerDownEvent && e is! PointerMoveEvent && e is! PointerHoverEvent) return;
    final k = context.findRenderObject();
    if (k is! RenderBox || !k.attached || !k.hasSize) return;
    final f = k.globalToLocal(e.position) - Offset(widget.boyut * .5, widget.boyut * .5);
    final d = f.distance;
    if (!d.isFinite) return;
    // Yakındaki küçük hareket de belli olur, uzakta doyuma ulaşır
    final g = d / (d + widget.boyut * .45) * 1.25, o = d < 1 ? Offset.zero : f / d * g;
    _kukla.bak(o.dx.clamp(-1, 1), o.dy.clamp(-1, 1));
    if (e is PointerDownEvent) _kukla.dikizle();
  }

  void _uyandir() {
    if (_kukla.dinleniyor || _saat.isActive) return;
    _onceki = Duration.zero;
    _saat.start();
  }

  void _ilerle(Duration t) {
    final dt = (t - _onceki).inMicroseconds / 1e6;
    _onceki = t;
    // Küçük karakterlerde saniyede 30 kare yeter
    _birikim += dt;
    if (widget.boyut < 72 && _birikim < .03) return;
    final adim = _birikim;
    _birikim = 0;
    _kukla.ilerle(adim);
    if (_kukla.dinleniyor) _saat.stop();
  }

  void _ses() {
    final simdi = DateTime.now();
    if (simdi.difference(_sonSes).inMilliseconds < 700) return;
    _sonSes = simdi;
    Ses.cal(
      switch (widget.tur) {
        KarakterTuru.kedi => Efekt.miyav,
        KarakterTuru.kopek => Efekt.hav,
        _ => Efekt.cikcik,
      },
      ses: .6,
    );
  }

  void _dokun(Offset yer) {
    widget.onDokun?.call();
    if (!mounted) return;
    HapticFeedback.lightImpact();
    final simdi = _sayac.elapsed;
    _dokunuslar
      ..removeWhere((d) => simdi - d > const Duration(milliseconds: 1500))
      ..add(simdi);
    // Takla sürerken yeni dokunuş onu bölmez
    if (_kukla.tepki == Tepki.taklaAt) return;
    if (_dokunuslar.length >= 5) {
      _dokunuslar.clear();
      _kukla.tepkiVer(Tepki.taklaAt);
      Ses.cal(Efekt.hop, ses: .6);
    } else {
      _kukla.tepkiVer(_bolge(yer));
      _ses();
    }
    _uyandir();
  }

  /// Dokunulan yerin karşılığı, çizimin 200 x 230 alanında
  Tepki _bolge(Offset yer) {
    final o = widget.boyut / 200, x = yer.dx / o, y = yer.dy / o - 8;
    if ((x - 100).abs() < 19 && (y - 110).abs() < 17) return Tepki.hapsu;
    if (y > 184 || (y > 130 && (x < 44 || (x > 148 && y < 140)))) return x < 100 ? Tepki.cakSol : Tepki.cakSag;
    if (x > 150 && y > 138) return Tepki.kuyruk;
    return y < 142 ? Tepki.sev : Tepki.kikir;
  }

  void _oksa(bool v) {
    if (v == _basili || !mounted) return;
    _basili = v;
    _kukla.oksa(v);
    if (v) {
      HapticFeedback.selectionClick();
      _ses();
    }
    _uyandir();
  }

  @override
  Widget build(BuildContext context) {
    final cizim = RepaintBoundary(
      child: CustomPaint(size: Size(widget.boyut, widget.boyut * 1.15), painter: KarakterCizer(_kukla)),
    );
    final kutu = SizedBox(width: widget.boyut, height: widget.boyut * 1.15, child: cizim);
    if (!widget.dokunulur) return kutu;
    final bas = Offset(widget.boyut * .5, widget.boyut * .35);
    return Semantics(
      button: true,
      label: '${widget.tur.ad}, sevmek için dokun',
      onTap: () => _dokun(bas),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => _dokun(d.localPosition),
        onLongPressStart: (_) => _oksa(true),
        onLongPressEnd: (_) => _oksa(false),
        onLongPressCancel: () => _oksa(false),
        child: kutu,
      ),
    );
  }
}
