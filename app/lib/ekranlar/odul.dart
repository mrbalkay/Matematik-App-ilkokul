// Tur sonu: yıldızlar uçar, karakter dans eder, hediye kutusundan yeni çıkartma çıkar.

import 'dart:async';
import 'dart:math';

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
import '../oyunlar/oyun_ekrani.dart' show YildizRozeti;
import '../uygulama.dart';
import 'gunluk_sure.dart';
import 'muzik_dugmesi.dart';
import 'odul_cizim.dart';

class OdulEkrani extends StatefulWidget {
  const OdulEkrani({super.key, required this.sonuc});
  final TurSonucu sonuc;

  @override
  State<OdulEkrani> createState() => _OdulEkraniState();
}

class _OdulEkraniState extends State<OdulEkrani> with TickerProviderStateMixin {
  late final _bos = AnimationController(vsync: this, duration: cikartmaDongusu);
  late final _akis = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));
  late final _ac = AnimationController(vsync: this, duration: const Duration(milliseconds: 2300));
  late final _zipla = AnimationController(vsync: this, duration: const Duration(milliseconds: 620), value: 1);
  late final _dokunus = [for (var i = 0; i < 3; i++) AnimationController(vsync: this, duration: const Duration(milliseconds: 800), value: 1)];

  late final Profil? _profil = context.read<Durum>().profil;
  late final int _toplam = _profil?.yildiz ?? 0;
  late final int _kazanc = widget.sonuc.yildiz * 5;
  late final _sayac = ValueNotifier(max(0, _toplam - _kazanc));
  Timer? _kendiliginden;
  bool _basladi = false, _az = false, _cikiyor = false;
  int _konan = 0, _patlama = 0;
  Ruh _ruh = Ruh.mutlu;

  @override
  void initState() {
    super.initState();
    _akis.addListener(_akisIzle);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _az = hareketAz(context);
    if (_az) {
      _bos.value = 0;
      _akis.duration = const Duration(milliseconds: 900);
      _ac.duration = const Duration(milliseconds: 600);
    } else if (!_bos.isAnimating) {
      _bos.repeat();
    }
    if (_basladi) return;
    _basladi = true;
    Ses.cal(Efekt.kutlama);
    final c = widget.sonuc.cikartma, a = widget.sonuc.acilanAda;
    Ses.konus('Bravo ${_profil?.ad ?? ''}! $_kazanc yıldız kazandın.${c == null ? '' : ' Bir de hediyen var, kutuya dokun.'}${a == null ? '' : ' Yeni ada açıldı: ${a.ad}.'}');
    _akis.forward();
    if (c != null) _kendiliginden = Timer(const Duration(milliseconds: 8500), _kutuyuAc);
  }

  /// Yıldız yerine konunca ses, karakter zıplar; küçük yıldızlar vardıkça sayaç artar
  void _akisIzle() {
    final t = _akis.value;
    while (_konan < widget.sonuc.yildiz && t >= yildizVaris(_konan)) {
      _konan++;
      Ses.cal(Efekt.yildiz);
      if (!_az) {
        HapticFeedback.lightImpact();
        _zipla.forward(from: 0);
      }
    }
    var n = 0;
    while (n < _kazanc && t >= YildizlarCizer.kucukVaris(n)) {
      n++;
    }
    _sayac.value = max(_sayac.value, min(_toplam, _toplam - _kazanc + n));
    if (t >= 1 && _ruh != Ruh.dans) setState(() => _ruh = Ruh.dans);
  }

  void _kutuyuAc() {
    if (!mounted || _ac.value > 0) return;
    _kendiliginden?.cancel();
    HapticFeedback.mediumImpact();
    Ses.cal(Efekt.pat);
    _ac.forward(from: 0.001);
    Ses.konus('Yeni çıkartma: ${Cikartma.ad(widget.sonuc.cikartma!)}');
    setState(() {});
  }

  void _karaktereDokun() {
    _zipla.forward(from: 0);
    setState(() {
      _patlama++;
      if (_akis.isCompleted) _ruh = _ruh == Ruh.dans ? Ruh.mutlu : Ruh.dans;
    });
  }

  void _yildizaDokun(int i) {
    HapticFeedback.selectionClick();
    if (_dokunus[i].isAnimating) return;
    Ses.cal(i < widget.sonuc.yildiz ? Efekt.yildiz : Efekt.hop);
    _dokunus[i].forward(from: 0);
  }

  void _don() {
    if (_cikiyor) return;
    _cikiyor = true;
    Ses.sus();
    unawaited(Navigator.of(context).maybePop().then((oldu) {
      if (!oldu) _cikiyor = false;
    }));
  }

  void _tekrar() {
    if (_cikiyor) return;
    _cikiyor = true;
    Ses.sus();
    unawaited(Navigator.of(context).pushReplacement(gecis<void>(context.read<Durum>().oyunEkrani(widget.sonuc.ada))));
  }

  @override
  void dispose() {
    _kendiliginden?.cancel();
    for (final c in [_bos, _akis, _ac, _zipla, ..._dokunus]) {
      c.dispose();
    }
    _sayac.dispose();
    // Düğmeyle çıkışta zaten susturuldu; burada yeni ekranın konuşması kesilmesin
    if (!_cikiyor) Ses.sus();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Renk.gece,
        body: LayoutBuilder(builder: (context, k) {
          final w = k.maxWidth, h = k.maxHeight, bosluk = MediaQuery.paddingOf(context);
          final kisa = h < 720, genis = w > 600;
          final baslik = genis ? 68.0 : (kisa ? 40.0 : 48.0), alan = genis ? 230.0 : (kisa ? 96.0 : 146.0);
          final ust = bosluk.top + 56, yildizUst = ust + baslik * 1.15, ara = genis ? 190.0 : w * .264;
          final yerler = [Offset(w / 2 - ara, yildizUst + alan * .62), Offset(w / 2, yildizUst + alan * .45), Offset(w / 2 + ara, yildizUst + alan * .62)];
          final yaricap = [alan * .27, alan * .37, alan * .27];
          final altBosluk = max(bosluk.bottom, kisa ? 12.0 : 22.0);
          return Stack(
            children: [
              Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: IsinCizer(_bos, Offset(w / 2, yildizUst + alan + 120))))),
              const Positioned.fill(child: ExcludeSemantics(child: KonfetiYagmuru())),
              Positioned.fill(
                top: ust,
                bottom: altBosluk,
                child: Column(
                  children: [
                    SizedBox(height: baslik * 1.15, child: _Baslik('Bravo ${_profil?.ad ?? ''}!', baslik, _akis, _bos, _az)),
                    SizedBox(height: alan),
                    Expanded(child: _karakter(genis)),
                    _kart(w, kisa, genis),
                  ],
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: YildizlarCizer(akis: _akis, bos: _bos, dokunus: _dokunus, sayi: widget.sonuc.yildiz, yerler: yerler, yaricap: yaricap, cikis: Offset(w / 2, yildizUst + alan + 150), sayac: Offset(w - 46 - 12.0 * '$_toplam'.length, bosluk.top + 30), az: _az),
                    ),
                  ),
                ),
              ),
              for (var i = 0; i < 3; i++)
                Positioned.fromRect(
                  rect: Rect.fromCircle(center: yerler[i], radius: max(24, yaricap[i] * 1.05)),
                  child: Semantics(
                    button: true,
                    label: i < widget.sonuc.yildiz ? '${i + 1}. yıldız, kazandın' : '${i + 1}. yıldız, seni bekliyor',
                    onTap: () => _yildizaDokun(i),
                    child: GestureDetector(key: ValueKey('yildiz_$i'), behavior: HitTestBehavior.opaque, excludeFromSemantics: true, onTap: () => _yildizaDokun(i)),
                  ),
                ),
              Positioned(top: bosluk.top + 8, left: 16, child: const MuzikDugmesi()),
              Positioned(top: bosluk.top + 8, right: 16, child: ValueListenableBuilder(valueListenable: _sayac, builder: (_, n, _) => YildizRozeti(n))),
            ],
          );
        }),
      );

  Widget _karakter(bool genis) => LayoutBuilder(builder: (context, k) {
        final boy = min(k.maxHeight * .93, (genis ? 400 : 290) * 1.15), en = min(boy / 1.15, k.maxWidth * .7);
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Positioned(bottom: k.maxHeight * .03, child: Container(width: en * 1.12, height: en * .16, decoration: const ShapeDecoration(color: Color(0xFF43339E), shape: OvalBorder()))),
            if (_patlama > 0)
              Positioned(
                bottom: en * .1,
                child: Patlama(key: ValueKey(_patlama), boyut: en * 1.5, tohum: _patlama, sekil: ParcacikSekli.values[_patlama % 3]),
              ),
            Padding(
              padding: EdgeInsets.only(bottom: k.maxHeight * .03 + en * .03),
              child: AnimatedBuilder(
                animation: Listenable.merge([_zipla, _akis]),
                builder: (_, c) {
                  final z = _zipla.value, gir = _az ? 1.0 : Curves.easeOutBack.transform((_akis.value / .12).clamp(0, 1));
                  final y = _az ? 0.0 : tumsek(z, .15, .7) * en * .11, e = tumsek(z, 0, .18) * .1 - tumsek(z, .2, .5) * .05 + tumsek(z, .68, .95) * .08;
                  return Transform(
                    alignment: Alignment.bottomCenter,
                    transform: Matrix4.translationValues(0, -y, 0)..scaleByDouble((1 + e) * max(.01, gir), (1 - e) * max(.01, gir), 1, 1),
                    child: c,
                  );
                },
                child: Karakter(
                  tur: _profil?.tur ?? KarakterTuru.kedi,
                  // Üç yıldızda süssüz karakter kutlama tacını takar
                  kiyafet: _profil?.kiyafet == Kiyafet.yok && widget.sonuc.yildiz == 3 ? Kiyafet.kral : _profil?.kiyafet ?? Kiyafet.yok,
                  ruh: _ruh,
                  boyut: en,
                  onDokun: _karaktereDokun,
                ),
              ),
            ),
          ],
        );
      });

  Widget _kart(double w, bool kisa, bool genis) {
    final ada = widget.sonuc.acilanAda, punto = genis ? 25.0 : (kisa ? 19.0 : 21.0);
    final don = ZiplayanDugme(key: const ValueKey('odul_don'), renk: Renk.gunes, altRenk: Renk.gunesKoyu, yaricap: 32, dolgu: EdgeInsets.symmetric(horizontal: 10, vertical: kisa ? 11 : 15), onTap: _don, child: _dugmeYazi('Haritaya dön', genis ? 26 : (kisa ? 20 : 23)));
    final tekrar = ZiplayanDugme(key: const ValueKey('odul_tekrar'), renk: const Color(0xFFE6F0F8), altRenk: const Color(0xFFBFD0E2), yaricap: 32, dolgu: EdgeInsets.symmetric(horizontal: 10, vertical: kisa ? 11 : 15), onTap: _tekrar, child: _dugmeYazi('Tekrar oyna', genis ? 26 : (kisa ? 20 : 23)));
    return AnimatedBuilder(
      animation: _akis,
      builder: (_, c) => Transform.translate(offset: Offset(0, _az ? 0 : 340 * (1 - Curves.easeOutBack.transform((_akis.value / .16).clamp(0, 1)))), child: c),
      child: Container(
        width: min(w - 40, 600),
        padding: EdgeInsets.all(kisa ? 14 : 18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(34)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _hediye(genis ? 130 : (kisa ? 82 : 96), punto),
            if (ada != null) ...[
              SizedBox(height: kisa ? 8 : 12),
              _AcilanAda(ad: ada.ad, akis: _akis, bos: _bos, punto: punto - 2, az: _az),
            ],
            SizedBox(height: kisa ? 10 : 16),
            Row(
              children: [
                Expanded(child: tekrar),
                const SizedBox(width: 12),
                Expanded(child: don),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Widget _dugmeYazi(String s, double p) => FittedBox(fit: BoxFit.scaleDown, child: Text(s, maxLines: 1, style: yazi(p)));

  Widget _hediye(double b, double punto) {
    final c = widget.sonuc.cikartma, acildi = _ac.value > 0;
    final (ust, alt) = c == null
        ? (widget.sonuc.yildiz == 3 ? 'Hepsi senin!' : 'Güzel çalıştın!', '$_kazanc yıldız topladın.')
        : acildi
            ? ('Yeni çıkartma kazandın:', Cikartma.ad(c))
            : ('Sana bir hediye var!', 'Kutuya dokun ve aç.');
    return Row(
      children: [
        if (c == null)
          SizedBox.square(dimension: b, child: RepaintBoundary(child: CustomPaint(painter: _YildizRozetCizer(_bos))))
        else
          Semantics(
            button: !acildi,
            label: acildi ? Cikartma.ad(c) : 'Hediye kutusu, açmak için dokun',
            onTap: acildi ? null : _kutuyuAc,
            child: GestureDetector(
              key: const ValueKey('hediye'),
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: () {
                if (!acildi) return _kutuyuAc();
                // Açıldıktan sonra dokunmak çıkartmayı bir daha yapıştırır
                if (_ac.isCompleted) {
                  Ses.cal(Efekt.hop);
                  _ac.forward(from: _az ? .7 : .6);
                }
              },
              child: SizedBox.square(
                dimension: b,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    if (acildi) Positioned(left: -b * .6, top: -b * .9, child: Patlama(boyut: b * 2.2, adet: 26, tohum: 7)),
                    Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: HediyeCizer(id: c, ac: _ac, bos: _bos, az: _az)))),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(width: 16),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            switchInCurve: const Interval(.3, 1, curve: Curves.easeOutBack),
            transitionBuilder: (w, a) => ScaleTransition(scale: a, alignment: Alignment.centerLeft, child: w),
            layoutBuilder: (c, o) => Stack(alignment: Alignment.centerLeft, children: [...o, ?c]),
            child: Semantics(
              key: ValueKey(ust),
              liveRegion: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(ust, style: yazi(acildi || c == null ? punto - 2 : punto, kalinlik: acildi ? FontWeight.w600 : FontWeight.w800))),
                  const SizedBox(height: 2),
                  Text(alt, style: yazi(acildi ? punto + 3 : punto - 2, kalinlik: acildi ? FontWeight.w800 : FontWeight.w600)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Harfleri tek tek zıplayarak gelen, sonra hafif dalgalanan başlık
class _Baslik extends StatelessWidget {
  const _Baslik(this.metin, this.punto, this.akis, this.bos, this.az);
  final String metin;
  final double punto;
  final Animation<double> akis, bos;
  final bool az;

  @override
  Widget build(BuildContext context) {
    final harf = metin.characters.toList();
    return Semantics(
      header: true,
      label: metin,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: Listenable.merge([akis, bos]),
              builder: (_, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (i, h) in harf.indexed)
                    Builder(builder: (_) {
                      final v = az ? 1.0 : ((akis.value - i * .007) / .12).clamp(0.0, 1.0), s = Curves.easeOutBack.transform(v);
                      final y = az ? 0.0 : (1 - s) * punto * .9 - punto * .035 * sin(2 * pi * (bos.value * 6 - i * .09));
                      return Transform(
                        alignment: Alignment.bottomCenter,
                        transform: Matrix4.translationValues(0, y, 0)..scaleByDouble(max(.01, s), max(.01, s), 1, 1),
                        child: Text(h, style: yazi(punto, renk: Colors.white, satir: 1.05)),
                      );
                    }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Yeni ada açıldı" satırı
class _AcilanAda extends StatelessWidget {
  const _AcilanAda({required this.ad, required this.akis, required this.bos, required this.punto, required this.az});
  final String ad;
  final Animation<double> akis, bos;
  final double punto;
  final bool az;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: akis,
        builder: (_, c) => Transform.scale(scale: az ? 1 : max(.01, Curves.elasticOut.transform(((akis.value - .16) / .3).clamp(0, 1))), child: c),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 4, 14, 4),
          decoration: BoxDecoration(color: const Color(0xFFD9F4E0), borderRadius: BorderRadius.circular(22)),
          child: Row(
            children: [
              SizedBox.square(dimension: punto * 2.3, child: RepaintBoundary(child: CustomPaint(painter: AdaciktaBayrak(bos)))),
              const SizedBox(width: 10),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    TextSpan(text: 'Yeni ada açıldı: ', style: yazi(punto, kalinlik: FontWeight.w600), children: [TextSpan(text: ad, style: yazi(punto))]),
                    maxLines: 1,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

/// Çıkartma kazanılmayan turda kartta duran sevinçli yıldız
class _YildizRozetCizer extends CustomPainter {
  _YildizRozetCizer(this.bos) : super(repaint: bos);
  final Animation<double> bos;

  @override
  void paint(Canvas canvas, Size size) {
    final u = bos.value, b = size.width, v = (u * 6) % 1;
    canvas.drawCircle(Offset(b / 2, b / 2), b * .47, Paint()..color = const Color(0xFFFFE9A8));
    final z = tumsek(v, .2, .6), e = tumsek(v, .05, .2) + tumsek(v, .58, .75);
    parlakYildiz(canvas, Offset(b / 2, b * (.53 - .09 * z + .03 * e)), b * .29, sx: 1 + .1 * e, sy: 1 - .1 * e, aci: .1 * sin(2 * pi * u * 6));
    for (var i = 0; i < 3; i++) {
      final a = 2 * pi * (u + i / 3);
      parlakYildiz(canvas, Offset(b / 2 + b * .42 * cos(a), b / 2 + b * .42 * sin(a)), b * .07, aci: a * 3, renk: [Renk.nar, Renk.deniz, Renk.yaprak][i], isik: false);
    }
  }

  @override
  bool shouldRepaint(_YildizRozetCizer o) => false;
}
