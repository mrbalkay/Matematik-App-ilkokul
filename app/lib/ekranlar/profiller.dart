// Açılış ekranı: "Kim oynuyor?". Hiç çocuk yoksa Mırnav karşılar.

import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import '../karakterler/karakter.dart';
import '../uygulama.dart';
import 'ebeveyn.dart';
import 'ebeveyn_kapi.dart';
import 'harita.dart';
import 'harita_balon.dart';
import 'harita_cizim.dart';
import 'muzik_dugmesi.dart';
import 'profiller_ekle.dart';
import 'profiller_zemin.dart';

const profilRenkleri = [Renk.denizAcik, Color(0xFFFF9C8B), Color(0xFFA99CF0), Color(0xFF9BE07A)];

Efekt karakterSesi(KarakterTuru t) => switch (t) {
  KarakterTuru.kedi => Efekt.miyav,
  KarakterTuru.kopek => Efekt.hav,
  KarakterTuru.penguen => Efekt.cikcik,
  KarakterTuru.tavsan => Efekt.hop,
};

class ProfillerEkrani extends StatefulWidget {
  const ProfillerEkrani({super.key});

  @override
  State<ProfillerEkrani> createState() => _ProfillerEkraniState();
}

class _ProfillerEkraniState extends State<ProfillerEkrani> {
  String? _giden;
  Timer? _gecis, _canlandir, _selam;
  bool _selamVerildi = false;

  /// Her birkaç saniyede bir başka kartın karakteri numara yapar
  int _sira = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final onde = ModalRoute.isCurrentOf(context) ?? true, calis = !hareketAz(context) && onde;
    if (!onde) {
      _selam?.cancel();
      _selam = null;
    } else if (!_selamVerildi) {
      // Uygulama açılırken seslendirmenin hazırlanmasına zaman tanır
      _selam ??= Timer(const Duration(milliseconds: 1200), _selamla);
    }
    if (!calis) {
      _canlandir?.cancel();
      _canlandir = null;
    } else {
      _canlandir ??= Timer.periodic(const Duration(milliseconds: 2400), (_) {
        if (mounted) setState(() => _sira++);
      });
    }
  }

  @override
  void dispose() {
    _gecis?.cancel();
    _canlandir?.cancel();
    _selam?.cancel();
    super.dispose();
  }

  void _selamla() {
    _selamVerildi = true;
    Ses.konus(context.read<Durum>().profiller.isEmpty ? 'Merhaba! Ben Mırnav. Hadi birlikte oynayalım!' : 'Kim oynuyor?');
  }

  void _sec(Profil p) {
    if (_giden != null) return;
    _selam?.cancel();
    _selamVerildi = true;
    setState(() => _giden = p.id);
    Ses.cal(karakterSesi(p.tur));
    _gecis = Timer(Duration(milliseconds: hareketAz(context) ? 200 : 680), () async {
      if (!mounted) return;
      if (ModalRoute.isCurrentOf(context) == false) {
        setState(() => _giden = null);
        return;
      }
      context.read<Durum>().profilSec(p.id);
      final d = Navigator.of(context).push(gecis<void>(const HaritaEkrani()));
      await d;
      if (mounted) setState(() => _giden = null);
    });
  }

  void _ac(Widget e) {
    if (_giden != null || ModalRoute.isCurrentOf(context) == false) return;
    Ses.sus();
    unawaited(Navigator.of(context).push(gecis<void>(e)));
  }

  /// İlk çocuk serbestçe eklenir. Sonrakiler kapıdan geçer: yeni profil sıfırdan süre kazandırır.
  Future<void> _cocukEkle() async {
    if (_giden != null || ModalRoute.isCurrentOf(context) == false) return;
    if (context.read<Durum>().profiller.isNotEmpty) {
      Ses.sus();
      if (!await ebeveynKapisiAc(context) || !mounted) return;
    }
    _ac(const CocukEkleEkrani());
  }

  Ruh _ruh(int i, int n, Profil p) {
    if (_giden == p.id) return Ruh.mutlu;
    if (_sira % max(2, n) == i && _sira > 0) return const [Ruh.mutlu, Ruh.dans, Ruh.konusuyor][_sira % 3];
    // Kalabalıkta biri şekerleme yapar
    return n >= 3 && i == n - 1 ? Ruh.uykulu : Ruh.bosta;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.watch<Durum>().profiller;
    return Scaffold(
      backgroundColor: Renk.gunes,
      body: GunesZemin(
        rakamlar: l.isEmpty,
        merkez: l.isEmpty ? .5 : .42,
        builder: (context, saat) => SafeArea(
          child: LayoutBuilder(
            builder: (context, k) {
              final w = k.maxWidth, h = k.maxHeight, o = (w / 390).clamp(.9, 1.5);
              return Column(
                children: [
                  Expanded(child: l.isEmpty ? _karsilama(saat, w, h - 84 * o, o) : _kartlar(l, saat, w, h - 84 * o, o)),
                  SizedBox(
                    height: 84 * o,
                    child: Stack(
                      children: [
                        Align(
                          alignment: const Alignment(0, -.1),
                          child: ZiplayanDugme(
                            key: const ValueKey('ebeveyn_bolumu'),
                            yaricap: 28,
                            kalinlik: 5,
                            altRenk: const Color(0xFF1B6634),
                            dolgu: const EdgeInsets.symmetric(horizontal: 26, vertical: 10),
                            onTap: () => _ac(const EbeveynEkrani()),
                            child: Text('Ebeveyn bölümü', style: yazi(19)),
                          ),
                        ),
                        const Positioned(right: 16, top: 0, bottom: 0, child: Align(alignment: Alignment(0, -.1), child: MuzikDugmesi())),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _karsilama(ZeminSaati saat, double w, double h, double o) {
    final bas = min(54.0, h * .078) * (o > 1 ? 1.25 : 1), kar = min(w * .5, h * .31);
    final ruh = const [Ruh.mutlu, Ruh.konusuyor, Ruh.bosta, Ruh.mutlu, Ruh.dans][_sira % 5];
    return Column(
      children: [
        SizedBox(height: h * .045),
        DalgaliBaslik(const ['Matematik', 'Maceram'], saat, boy: bas),
        const Spacer(flex: 2),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: min(w - 60, 330 * o)),
          child: KonusmaBalonu('Merhaba! Ben Mırnav.\nHadi birlikte oynayalım!', boy: 19 * (o > 1 ? 1.2 : 1)),
        ),
        const SizedBox(height: 4),
        Karakter(tur: KarakterTuru.kedi, kiyafet: Kiyafet.atki, ruh: ruh, boyut: kar, onDokun: _selamla),
        const Spacer(),
        _Nabiz(
          saat: saat,
          child: ZiplayanDugme(
            key: const ValueKey('cocuk_ekle'),
            renk: Renk.nar,
            altRenk: Renk.narKoyu,
            yaricap: 34,
            kalinlik: 7,
            dolgu: EdgeInsets.symmetric(horizontal: 40 * (o > 1 ? 1.3 : 1), vertical: 14),
            onTap: _cocukEkle,
            child: Text('Haydi başla!', style: yazi(26 * (o > 1 ? 1.3 : 1), renk: Colors.white)),
          ),
        ),
        const Spacer(flex: 2),
        SizedBox(height: 30 * o),
      ],
    );
  }

  Widget _kartlar(List<Profil> l, ZeminSaati saat, double w, double h, double o) {
    final ekle = l.length < enCokProfil, n = l.length + (ekle ? 1 : 0), satir = (n / 2).ceil();
    final bas = (h < 560 ? 36.0 : 42.0) * (o > 1 ? 1.25 : 1);
    final izgaraW = min(w - 48, 620.0), kw = (izgaraW - 18) / 2;
    // Tepelerdeki çiçek ve koyuna yer kalsın
    final bosluk = h - bas * 1.3 - h * .05 - 34 * o, kh = min(kw * 1.37, (bosluk - 22 * satir) / satir);
    return Column(
      children: [
        SizedBox(height: h * .04),
        DalgaliBaslik(const ['Kim oynuyor?'], saat, boy: bas),
        Expanded(
          child: Align(
            alignment: Alignment(0, satir == 1 ? -.15 : -.4),
            child: SizedBox(
              width: izgaraW,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 18,
                runSpacing: 22,
                children: [
                  for (var i = 0; i < l.length; i++)
                    _Kart(
                      key: ValueKey('profil_${l[i].id}'),
                      etiket: '${l[i].ad}, ${l[i].sinif}. sınıf. Oyna',
                      sira: i,
                      genislik: kw,
                      boy: kh,
                      renk: profilRenkleri[i % 4],
                      saat: saat,
                      zipliyor: _giden == l[i].id,
                      onTap: () => _sec(l[i]),
                      ust: Karakter(tur: l[i].tur, kiyafet: l[i].kiyafet, ruh: _ruh(i, l.length, l[i]), boyut: min(kw * .68, (kh - 62 - 30 * o) / 1.15), dokunulur: false),
                      ad: l[i].ad,
                      adBoy: 26 * (o > 1 ? 1.35 : 1),
                      alt: '${l[i].sinif}. sınıf',
                    ),
                  if (ekle)
                    _Kart(
                      key: const ValueKey('cocuk_ekle'),
                      etiket: 'Çocuk ekle',
                      sira: l.length,
                      genislik: kw,
                      boy: kh,
                      renk: Colors.white,
                      saat: saat,
                      zipliyor: false,
                      onTap: _cocukEkle,
                      ust: _Arti(saat, kw * .4),
                      ad: 'Çocuk ekle',
                      adBoy: 21,
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Dikkat çekmek için ara sıra hafifçe büyüyen sarmalayıcı
class _Nabiz extends StatelessWidget {
  const _Nabiz({required this.saat, required this.child});
  final ZeminSaati saat;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: saat,
    builder: (_, c) {
      final k = .035 * sin((saat.t - 10) * 3.2);
      return Transform.scale(scaleX: 1 + k, scaleY: 1 - k * .5, child: c);
    },
    child: child,
  );
}

class _Arti extends StatelessWidget {
  const _Arti(this.saat, this.boy);
  final ZeminSaati saat;
  final double boy;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(boy), painter: _ArtiCizer(saat));
}

class _ArtiCizer extends CustomPainter {
  _ArtiCizer(this.s) : super(repaint: s);
  final ZeminSaati s;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 64, t = s.t - 10, d = yumusak(((t % 4) - 3).clamp(0.0, 1.0));
    canvas.grup(
      () {
        canvas
          ..da(0, 0, 30, Renk.yaprak)
          ..y('M12-27.500a30 30 0 0 1-24 55 36 36 0 0 0 24-55z', Renk.yaprakKoyu)
          ..grup(() => canvas.hat('M0-14v28M-14 0h28', Colors.white, 7.5), a: d * pi / 2);
      },
      x: size.width / 2,
      y: size.height / 2,
      sx: k * (1 + .05 * sin(t * 2.6)),
    );
  }

  @override
  bool shouldRepaint(_ArtiCizer o) => false;
}

class _Kart extends StatefulWidget {
  const _Kart({
    super.key,
    required this.etiket,
    required this.sira,
    required this.genislik,
    required this.boy,
    required this.renk,
    required this.saat,
    required this.zipliyor,
    required this.onTap,
    required this.ust,
    required this.ad,
    this.alt,
    this.adBoy = 26,
  });
  final String etiket, ad;
  final String? alt;
  final int sira;
  final double genislik, boy, adBoy;
  final Color renk;
  final ZeminSaati saat;
  final bool zipliyor;
  final VoidCallback onTap;
  final Widget ust;

  @override
  State<_Kart> createState() => _KartState();
}

class _KartState extends State<_Kart> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000), value: 1);
  late final double _dogus = widget.saat.simdi;

  @override
  void didUpdateWidget(_Kart o) {
    super.didUpdateWidget(o);
    if (widget.zipliyor && !o.zipliyor && !hareketAz(context)) unawaited(_c.forward(from: 0));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final az = hareketAz(context);
    return AnimatedBuilder(
      animation: widget.saat,
      builder: (_, child) {
        final v = az ? 1.0 : ((widget.saat.simdi - _dogus - .15 - widget.sira * .09) / .5).clamp(0.0, 1.0);
        final t = widget.saat.t + widget.sira * 1.9;
        return Transform.rotate(
          angle: az ? 0 : .012 * sin(t * 1.3),
          child: Transform.scale(scale: max(.001, Curves.easeOutBack.transform(v)), child: child),
        );
      },
      child: SizedBox(
        width: widget.genislik,
        height: widget.boy,
        child: ZiplayanDugme(
          etiket: widget.etiket,
          onTap: widget.onTap,
          renk: widget.renk,
          altRenk: Color.lerp(widget.renk, const Color(0xFF7A5A1E), .42),
          yaricap: 32,
          kalinlik: 8,
          dolgu: const EdgeInsets.fromLTRB(10, 10, 10, 8),
          // Büyük yazı ayarında içerik kartı taşırmaz, küçülür
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _c,
                  builder: (_, child) {
                    final y = _c.value < 1 ? _c.value : -1.0;
                    // Önce çömelir, sonra sıçrar
                    final cok = y >= 0 && y < .14 ? .16 * sin(pi * y / .14) : 0.0, e = cok + .16 * sal(y - .14);
                    return Transform(alignment: Alignment.bottomCenter, transform: Matrix4.translationValues(0, zipla(y - .14, 46), 0)..scaleByDouble(1 + e, 1 - e, 1, 1), child: child);
                  },
                  child: widget.ust,
                ),
                const SizedBox(height: 4),
                // Uzun ad yalnızca kendisi küçülür, karakteri küçültmez
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: widget.genislik - 24),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(widget.ad, maxLines: 1, style: yazi(widget.adBoy)),
                  ),
                ),
                if (widget.alt != null) Text(widget.alt!, style: yazi(widget.adBoy * .66, kalinlik: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
