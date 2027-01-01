// Dünya seçici: dört dünyanın hareketli kartları.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/mufredat.dart';
import '../cekirdek/tema.dart';
import 'harita_cizim.dart';
import 'harita_duraklar.dart';
import 'harita_zemin.dart';

/// Seçilen sınıfı döndürür; vazgeçilirse null
Future<int?> dunyaSec(BuildContext context, int secili) => showGeneralDialog<int>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Kapat',
  barrierColor: const Color(0xB31C2B5A),
  transitionDuration: const Duration(milliseconds: 380),
  pageBuilder: (context, _, _) => _Secici(secili),
  transitionBuilder: (context, a, _, child) {
    final solma = FadeTransition(
      opacity: CurvedAnimation(parent: a, curve: const Interval(0, .6)),
      child: child,
    );
    return hareketAz(context)
        ? solma
        : ScaleTransition(
            scale: Tween(begin: .7, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
            child: solma,
          );
  },
);

class _Secici extends StatefulWidget {
  const _Secici(this.secili);
  final int secili;

  @override
  State<_Secici> createState() => _SeciciState();
}

class _SeciciState extends State<_Secici> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 60));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    hareketAz(context) ? _c.stop() : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, k) {
        final w = min(k.maxWidth - 32, 620.0), kw = (w - 16) / 2, kh = min(kw * 1.22, (k.maxHeight - 150) / 2);
        return Center(
          child: Material(
            type: MaterialType.transparency,
            child: SizedBox(
              width: w,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Hangi dünyaya gidelim?',
                    textAlign: TextAlign.center,
                    style: yazi(28, renk: Colors.white),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      for (final d in dunyalar)
                        SizedBox(
                          width: kw,
                          height: kh,
                          child: ZiplayanDugme(
                            key: ValueKey('dunya_${d.sinif}'),
                            etiket: '${d.sinif}. sınıf, ${d.ad}${d.sinif == widget.secili ? ', şu an buradasın' : ''}',
                            dolgu: EdgeInsets.zero,
                            yaricap: 30,
                            kalinlik: 7,
                            renk: gokRengi(d.sinif),
                            altRenk: Color.lerp(zeminRengi(d.sinif), Renk.murekkep, .35),
                            onTap: () => Navigator.of(context).pop(d.sinif),
                            child: _Kart(d, _c, d.sinif == widget.secili),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _Kart extends StatelessWidget {
  const _Kart(this.d, this.saat, this.secili);
  final Dunya d;
  final Animation<double> saat;
  final bool secili;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) => _ciz(max(1, k.maxWidth / 190)));

  Widget _ciz(double b) => ClipRRect(
    borderRadius: BorderRadius.circular(30),
    child: Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _KartCizer(d.sinif, saat))),
        Padding(
          padding: EdgeInsets.fromLTRB(14 * b, 13 * b, 10, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${d.sinif}. sınıf',
                style: yazi(16 * b, kalinlik: FontWeight.w700, renk: yaziRengi(d.sinif)),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(d.ad, style: yazi(23 * b, renk: yaziRengi(d.sinif), satir: 1.05)),
              ),
            ],
          ),
        ),
        if (secili)
          const Positioned(
            right: 9,
            top: 9,
            child: DecoratedBox(
              decoration: BoxDecoration(color: Renk.yaprak, shape: BoxShape.circle),
              child: Padding(
                padding: EdgeInsets.all(3),
                child: Icon(Icons.check_rounded, color: Colors.white, size: 18),
              ),
            ),
          ),
      ],
    ),
  );
}

class _KartCizer extends CustomPainter {
  _KartCizer(this.sinif, this.a) : super(repaint: a);
  final int sinif;
  final Animation<double> a;

  @override
  void paint(Canvas canvas, Size size) {
    final t = 10 + a.value * 60, s = size.width / 170, h = size.height / s;
    canvas
      ..scale(s)
      ..translate(0, h);
    switch (sinif) {
      case 1:
        canvas
          ..y('M0-62q22-10 43 0t43 0 43 0 43 0v62H0z', Renk.deniz)
          ..grup(
            () => durakCiz(canvas, ada: dunyalar[0].adalar[0], sira: 0, t: t, tepki: -1, acilma: 1),
            x: 85,
            y: -36 + 1.5 * sin(t * 1.5),
            sx: .72,
          );
      case 2:
        canvas
          ..da(96, -84, 34, const Color(0xFFFFD960))
          ..y('M0-34L44-98 78-50 118-106 170-34z', const Color(0xFFE77A6B))
          ..y('M0-40h170v40H0z', const Color(0xFFF7B733))
          ..y('M0-20h170v4H0z', const Color(0xFF7A4420))
          ..grup(
            () {
              vagon(canvas, t * 3, const Color(0xFF2A9FE8), const Color(0xFF1579B8));
              canvas.grup(() => vagon(canvas, t * 3, Renk.yaprak, Renk.yaprakKoyu), x: 52);
              canvas.grup(() => lokomotif(canvas, t * 3), x: 106, y: .6 * sin(t * 12));
            },
            x: 34 + 5 * sin(t * .8),
            y: -20,
            sx: .9,
          );
      case 3:
        for (final (x, y, r) in const [(24.0, -108.0, 5.0), (120.0, -124.0, 6.0), (152.0, -60.0, 4.5)]) {
          canvas.yildiz(x, y, r * (1 + .15 * sin(t * 2 + x)));
        }
        canvas
          ..y('M0-34q48-26 96-6t74-8v48H0z', Renk.gece)
          ..da(52, -76, 24, const Color(0xFFFF9A3D))
          ..y('M62-98a24 24 0 0 1-22 43 28 28 0 0 0 22-43z', const Color(0xFFD96F17))
          ..grup(() => canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 76, height: 13), kalem(Renk.gunes, 4)), x: 52, y: -74, a: -.28 + .06 * sin(t))
          ..grup(() => roketCiz(canvas, t, alev: .8), x: 118, y: -32 + 4 * sin(t * 1.6), a: .24, sx: .88);
      default:
        canvas
          ..y('M0-88h32v-26h32v38h26v-58h38v42h42V0H0z', const Color(0xFFF26E58))
          ..y('M12-70h40v70h-40zM64-96h42v96h-42zM118-76h42v76h-42z', Renk.murekkep);
        for (final (x, y) in const [(20.0, -60.0), (36.0, -60.0), (20.0, -42.0), (36.0, -42.0), (71.0, -72.0), (89.0, -72.0), (71.0, -54.0), (89.0, -54.0), (71.0, -36.0), (126.0, -66.0), (142.0, -66.0), (126.0, -48.0), (142.0, -48.0)]) {
          canvas.kutu(x, y, 9, 10, 2, sin(t * .9 + x * y) > -.5 ? Renk.gunes : const Color(0xFF3A4A80));
        }
        canvas
          ..y('M0-20h170v20H0z', Renk.gunes)
          ..grup(() => disli(canvas, 25, t * .6, Renk.yaprak, Colors.white), x: 85, y: -100);
    }
  }

  @override
  bool shouldRepaint(_KartCizer o) => o.sinif != sinif;
}
