// Macera haritası: dört sınıf dört dünya, her dünyada altı durak.

import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/mufredat.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import '../karakterler/karakter.dart';
import '../oyunlar/oyun_ekrani.dart' show YildizRozeti;
import '../uygulama.dart';
import 'cikartmalar.dart';
import 'dolap.dart';
import 'ebeveyn.dart';
import 'gunluk_sure.dart';
import 'harita_balon.dart';
import 'harita_cizim.dart';
import 'harita_duraklar.dart';
import 'harita_motor.dart';
import 'harita_secici.dart';
import 'harita_surprizler.dart';
import 'harita_zemin.dart';
import 'muzik_dugmesi.dart';
import 'profiller.dart';
import 'sure_doldu.dart';
import 'uyelik.dart';

const _gokBoy = 152.0, _navBoy = 80.0;

class HaritaEkrani extends StatefulWidget {
  const HaritaEkrani({super.key});

  @override
  State<HaritaEkrani> createState() => _HaritaEkraniState();
}

class _HaritaEkraniState extends State<HaritaEkrani> {
  late final PageController _sayfalar;
  late int _sayfa;

  /// Yolculuk sürerken dünya değiştirilemez
  final _mesgul = ValueNotifier(false);

  /// "Harita" düğmesi: bulunulan durağa döndürür
  final _basaDon = ValueNotifier(0);
  /// İlk girişte karakter bir kez oyuna çağırır
  final _davet = ValueNotifier(0);
  Timer? _davetSure;
  bool _cikiyor = false;

  @override
  void initState() {
    super.initState();
    _sayfa = (context.read<Durum>().profil?.sinif ?? 1).clamp(1, 4) - 1;
    _sayfalar = PageController(initialPage: _sayfa);
    _davetSure = Timer(const Duration(milliseconds: 900), () => _davet.value++);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = context.watch<Durum>().profil;
    if (p == null) {
      // Son profil silindiyse profillere dönülür
      if (!_cikiyor && ModalRoute.isCurrentOf(context) != false) {
        _cikiyor = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _profillere();
        });
      }
    } else if (p.sinif - 1 != _sayfa) {
      _sayfa = (p.sinif - 1).clamp(0, 3);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _sayfalar.hasClients && _sayfalar.page?.round() != _sayfa) _sayfalar.jumpToPage(_sayfa);
      });
    }
  }

  @override
  void dispose() {
    _davetSure?.cancel();
    _davet.dispose();
    _sayfalar.dispose();
    _mesgul.dispose();
    _basaDon.dispose();
    super.dispose();
  }

  void _profillere() {
    final n = Navigator.of(context);
    n.canPop() ? n.pop() : unawaited(n.pushReplacement(gecis<void>(const ProfillerEkrani())));
  }

  void _sayfaDegisti(int i) {
    if (i == _sayfa) return;
    setState(() => _sayfa = i);
    context.read<Durum>().sinifDegistir(i + 1);
    Ses.konus('${i + 1}. sınıf. ${dunyalar[i].ad}');
  }

  void _gec(int i) {
    if (_mesgul.value || i < 0 || i > 3) return;
    hareketAz(context) ? _sayfalar.jumpToPage(i) : unawaited(_sayfalar.animateToPage(i, duration: const Duration(milliseconds: 520), curve: Curves.easeInOutCubic));
  }

  Future<void> _sec() async {
    if (_mesgul.value) return;
    final s = await dunyaSec(context, _sayfa + 1);
    if (s != null && mounted) _sayfalar.jumpToPage(s - 1);
  }

  void _ac(Widget ekran) {
    if (_mesgul.value || ModalRoute.isCurrentOf(context) == false) return;
    unawaited(Navigator.of(context).push(gecis<void>(ekran)));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<Durum>().profil;
    final kenar = MediaQuery.paddingOf(context);
    if (p == null) return Scaffold(backgroundColor: gokRengi(1));
    return Scaffold(
      backgroundColor: zeminRengi(_sayfa + 1),
      body: Stack(
        children: [
          Positioned.fill(
            child: ValueListenableBuilder(
              valueListenable: _mesgul,
              builder: (_, mesgul, _) => PageView.builder(
                controller: _sayfalar,
                physics: mesgul ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
                itemCount: 4,
                onPageChanged: _sayfaDegisti,
                itemBuilder: (_, i) => DunyaSayfasi(key: ValueKey('${p.id}-${i + 1}'), sinif: i + 1, mesgul: _mesgul, basaDon: _basaDon, davet: _davet, ustBosluk: kenar.top, altBosluk: kenar.bottom + _navBoy, onSec: _sec, onKomsu: (yon) => _gec(i + yon)),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            top: kenar.top + 8,
            child: Row(
              children: [
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: _ProfilRozeti(p, _profillere)),
                ),
                const SizedBox(width: 8),
                const MuzikDugmesi(),
                const SizedBox(width: 8),
                YildizRozeti(p.yildiz),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _AltGezinme(bosluk: kenar.bottom, onHarita: () => _basaDon.value++, onCikartma: () => _ac(const CikartmalarEkrani()), onDolap: () => _ac(const DolapEkrani()), onEbeveyn: () => _ac(const EbeveynEkrani())),
          ),
        ],
      ),
    );
  }
}

class _ProfilRozeti extends StatelessWidget {
  const _ProfilRozeti(this.p, this.onTap);
  final Profil p;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ZiplayanDugme(
    key: const ValueKey('profil_rozeti'),
    etiket: '${p.ad}. Oyuncu değiştir',
    onTap: onTap,
    kalinlik: 4,
    yaricap: 26,
    dolgu: const EdgeInsets.fromLTRB(6, 4, 16, 4),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipOval(
          child: Container(
            width: 40,
            height: 40,
            color: Renk.gunes,
            child: OverflowBox(
              alignment: const Alignment(0, -.6),
              maxWidth: 60,
              maxHeight: 60,
              child: Karakter(tur: p.tur, kiyafet: p.kiyafet, boyut: 41, dokunulur: false),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(p.ad, maxLines: 1, overflow: TextOverflow.ellipsis, style: yazi(20)),
        ),
      ],
    ),
  );
}

// ------------------------------------------------------------------ Dünya sayfası

class DunyaSayfasi extends StatefulWidget {
  const DunyaSayfasi({super.key, required this.sinif, required this.mesgul, required this.basaDon, required this.davet, required this.ustBosluk, required this.altBosluk, required this.onSec, required this.onKomsu});
  final int sinif;
  final ValueNotifier<bool> mesgul;
  final ValueNotifier<int> basaDon, davet;
  final double ustBosluk, altBosluk;
  final VoidCallback onSec;
  final ValueChanged<int> onKomsu;

  @override
  State<DunyaSayfasi> createState() => DunyaSayfasiState();
}

class DunyaSayfasiState extends State<DunyaSayfasi> with SingleTickerProviderStateMixin {
  late final Ticker _saat = createTicker(_tik);
  Duration _son = Duration.zero;
  late final List<Ada> _adalar = dunyaBul(widget.sinif).adalar;
  final _motorlar = <Motor>[];
  Motor? _motor;
  ScrollController? _kaydirma;

  /// Haritada gösterilen açık duraklar; oyundan dönünce farkı canlandırılır
  Set<String>? _acik;
  bool _onde = true;
  bool _sevinc = false;
  Timer? _balonSure, _yolBekle;
  /// Durak, metin, sıra numarası, ebeveyn düğmesi var mı
  (int, String, int, bool)? _balon;
  late List<Surpriz> _gokteki;

  @visibleForTesting
  Motor get motor => _motor!;
  @visibleForTesting
  double get kaydirma => _kaydirma!.offset;

  bool get _mesgul => widget.mesgul.value;

  @override
  void initState() {
    super.initState();
    widget.basaDon.addListener(_basaDon);
    widget.davet.addListener(_ilkDavet);
    _gokteki = [for (var i = 0; i < 2; i++) widget.sinif == 3 ? Surpriz('Parlak yıldız', Offset.zero, _gokYildizi, r: 30, ses: Efekt.yildiz, sure: 1.3) : Surpriz('Bulut', Offset.zero, _gokBulutu, r: 38, ses: Efekt.pat, sure: 1.6)];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final d = context.watch<Durum>();
    _acik ??= {
      for (final a in _adalar)
        if (d.acikMi(a)) a.id,
    };
    final onde = ModalRoute.isCurrentOf(context) ?? true;
    final dondu = onde && !_onde;
    _onde = onde;
    _motor?.az = hareketAz(context);
    _uyandir();
    if (onde) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_onde) return;
        if (dondu) {
          _sevinc = false;
          widget.mesgul.value = false;
        }
        _esitle();
      });
    }
  }

  @override
  void dispose() {
    widget.basaDon.removeListener(_basaDon);
    widget.davet.removeListener(_ilkDavet);
    _balonSure?.cancel();
    _yolBekle?.cancel();
    _saat.dispose();
    _kaydirma?.dispose();
    for (final m in _motorlar) {
      m.dispose();
    }
    super.dispose();
  }

  // --- Saat
  void _uyandir() {
    if (mounted && !_saat.isActive && (_motor?.canli ?? false)) {
      _son = Duration.zero;
      unawaited(_saat.start());
    }
  }

  void _tik(Duration gecen) {
    // Uzun aralıklarda (arka plan, yavaş kare) hareketler sıçramasın
    final dt = min((gecen - _son).inMicroseconds / 1e6, .05);
    _son = gecen;
    final m = _motor;
    if (m == null) return;
    m.ilerle(dt);
    if (!m.canli) _saat.stop();
  }

  // --- Yerleşim
  void _kur(double w, double gorunen) {
    final eski = _motor;
    if (eski != null && eski.yer.genislik == w && eski.yer.gorunenBoy == gorunen) return;
    final d = context.read<Durum>();
    final yer = Yerlesim(w, gorunen, widget.sinif);
    final m = Motor(yer, surprizlerKur(yer), az: hareketAz(context), durak: eski?.durak ?? _sira(d.siradaki(widget.sinif)))..uyandir = _uyandir;
    if (eski != null) {
      m.simdi = 9;
      if (eski.yuruyor) widget.mesgul.value = false;
    }
    _motorlar.add(m);
    _motor = m;
    final ilk = _kaydirma == null;
    _kaydirma ??= ScrollController(initialScrollOffset: _hedefKaydirma(m.durak));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!ilk && _kaydirma!.hasClients) _kaydirma!.jumpTo(_hedefKaydirma(_motor!.durak));
      _uyandir();
    });
  }

  int _sira(Ada a) => max(0, _adalar.indexWhere((x) => x.id == a.id));

  double _hedefKaydirma(int i) {
    final y = _motor!.yer;
    return (y.duraklar[i].dy * y.s - y.gorunenBoy * .6).clamp(0.0, max(0.0, y.h * y.s - y.gorunenBoy));
  }

  void _kaydir(int i) {
    final k = _kaydirma;
    if (k == null || !k.hasClients) return;
    final h = _hedefKaydirma(i);
    if ((k.offset - h).abs() < 2) return;
    hareketAz(context) ? k.jumpTo(h) : unawaited(k.animateTo(h, duration: const Duration(milliseconds: 900), curve: Curves.easeInOutCubic));
  }

  /// Balonun tabanı haritanın altından ne kadar yukarıda. En üstteki adada düğmeli balon dışarı taşmaz, adanın üstüne iner
  double _balonAlt(Yerlesim y, int i, bool ebeveyn) =>
      min((y.h - y.duraklar[i].dy + (i == _motor!.durak ? 104 : 46)) * y.s, ebeveyn ? y.h * y.s - 196 : double.infinity);

  /// Düğmeli balon yüksektir: başlığın altında kalacaksa harita yalnızca gerektiği kadar iner, oynanacak ada görünür kalır
  void _balonuGoster(int i) {
    final k = _kaydirma, y = _motor!.yer;
    if (k == null || !k.hasClients) return;
    final ust = max(0.0, y.h * y.s - _balonAlt(y, i, true) - 196);
    if (k.offset <= ust) return;
    hareketAz(context) ? k.jumpTo(ust) : unawaited(k.animateTo(ust, duration: const Duration(milliseconds: 500), curve: Curves.easeInOutCubic));
  }

  void _basaDon() {
    if (!mounted || _mesgul || _motor == null) return;
    _kaydir(_motor!.durak);
    _motor!.durakTepki(_motor!.durak);
  }

  void _davetEt() {
    const metin = 'Hadi oynayalım! Sarı düğmeye dokun.';
    Ses.konus(metin);
    _balonAc(_motor!.durak, metin);
  }

  void _ilkDavet() {
    final d = context.read<Durum>();
    if (!_onde || _mesgul || _motor == null || _balon != null || d.profil?.sinif != widget.sinif) return;
    if (!d.acikMi(_adalar[_motor!.durak]) || d.sureDoldu) return;
    _davetEt();
  }

  // --- Durum değişikliklerini canlandır
  void _esitle() {
    final m = _motor;
    if (m == null || _mesgul) return;
    final d = context.read<Durum>();
    if (d.profil == null) return;
    final yeni = {
      for (final a in _adalar)
        if (d.acikMi(a)) a.id,
    };
    var n = 0;
    for (var i = 0; i < _adalar.length; i++) {
      if (yeni.contains(_adalar[i].id) && !_acik!.contains(_adalar[i].id)) m.acilis(i, .45 + .3 * n++);
    }
    if (n > 0 || yeni.length != _acik!.length) setState(() => _acik = yeni);
    final hedef = _sira(d.siradaki(widget.sinif));
    if (hedef != m.durak) {
      widget.mesgul.value = true;
      _yolBekle?.cancel();
      _yolBekle = Timer(Duration(milliseconds: 350 + n * 300), () {
        if (!mounted) return;
        if (!_onde) {
          widget.mesgul.value = false;
          return;
        }
        _kaydir(hedef);
        m.git(hedef, () {
          widget.mesgul.value = false;
          m.durakTepki(hedef);
        });
      });
    }
  }

  // --- Dokunma
  void _durakDokun(int i) {
    final m = _motor!, d = context.read<Durum>(), ada = _adalar[i];
    if (_mesgul || d.profil == null) return;
    HapticFeedback.lightImpact();
    m.durakTepki(i);
    if (!d.acikMi(ada)) {
      _kilitli(i, d);
      return;
    }
    _balonKapat();
    if (d.sureDoldu) {
      unawaited(Navigator.of(context).push(gecis<void>(const SureDolduEkrani())));
      return;
    }
    widget.mesgul.value = true;
    setState(() => _sevinc = true);
    _kaydir(i);
    m.git(i, () => _oyna(ada));
  }

  void _oyna(Ada ada) {
    if (!mounted) return;
    if (ModalRoute.isCurrentOf(context) == false) {
      widget.mesgul.value = false;
      return;
    }
    unawaited(Navigator.of(context).push(gecis<void>(context.read<Durum>().oyunEkrani(ada))));
  }

  void _kilitli(int i, Durum d) {
    Ses.cal(Efekt.dokun);
    final simdiki = d.siradaki(widget.sinif), durakAdi = const ['adasını', 'durağını', 'gezegenini', 'binasını'][widget.sinif - 1];
    final String metin;
    final uyelik = d.proGerekli(_adalar[i]);
    if (uyelik) {
      metin = 'Burası şimdilik kilitli. Şimdi ${simdiki.ad} oynayalım.';
    } else {
      metin = 'Önce ${_adalar[max(0, i - 1)].ad} $durakAdi bitir!';
    }
    Ses.konus(metin);
    _balonAc(i, metin, ebeveyn: uyelik);
    if (uyelik) _balonuGoster(i);
    // Çıkmaz sokak olmasın: oynanabilecek durak da kıpırdar
    _motor!.durakTepki(_sira(simdiki));
  }

  int _balonNo = 0;
  void _balonAc(int i, String metin, {bool ebeveyn = false}) {
    _balonSure?.cancel();
    setState(() => _balon = (i, metin, ++_balonNo, ebeveyn));
    _balonSure = Timer(Duration(milliseconds: ebeveyn ? 7000 : 3600), _balonKapat);
  }

  void _balonKapat() {
    _balonSure?.cancel();
    if (mounted && _balon != null) setState(() => _balon = null);
  }

  void _sahneDokun(Offset p) {
    final m = _motor!, v = p / m.yer.s;
    if (m.dokun(v) != null) return;
    for (var i = 0; i < _adalar.length; i++) {
      final o = v - m.yer.duraklar[i] - const Offset(0, -14);
      if ((o.dx / 92) * (o.dx / 92) + (o.dy / 58) * (o.dy / 58) < 1) {
        _durakDokun(i);
        return;
      }
    }
    // Boş yere dokunuş da yanıtsız kalmaz
    m.puf(
      v,
      renk: switch (widget.sinif) {
        1 => const Color(0xFFD9F6FF),
        2 => const Color(0xFFFFF0C4),
        3 => Renk.gunes,
        _ => Colors.white,
      },
      tur: widget.sinif == 1 ? PufTuru.damla : (widget.sinif == 3 ? PufTuru.yildiz : PufTuru.toz),
      adet: 6,
      boy: 24,
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = context.watch<Durum>(), p = d.profil;
    if (p == null) return const SizedBox();
    return LayoutBuilder(
      builder: (context, k) {
        final ustY = widget.ustBosluk + _gokBoy - 22, gorunen = max(120.0, k.maxHeight - ustY - widget.altBosluk + 22);
        _kur(k.maxWidth, gorunen);
        final m = _motor!, yer = m.yer, s = yer.s;
        final simdiki = _sira(d.siradaki(widget.sinif));
        final kb = 84 * s;
        return Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: ustY,
              height: gorunen,
              child: SingleChildScrollView(
                controller: _kaydirma,
                physics: const ClampingScrollPhysics(),
                child: SizedBox(
                  width: k.maxWidth,
                  height: yer.h * s,
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Positioned.fill(
                        child: RepaintBoundary(child: CustomPaint(painter: ZeminCizer(yer, _adalar.lastIndexWhere((a) => _acik!.contains(a.id))))),
                      ),
                      Positioned.fill(
                        child: GestureDetector(
                          excludeFromSemantics: true,
                          behavior: HitTestBehavior.opaque,
                          onTapUp: (t) => _sahneDokun(t.localPosition),
                          child: RepaintBoundary(child: CustomPaint(painter: SahneCizer(m, _kaydirma!, _adalar, [for (final a in _adalar) _acik!.contains(a.id)]))),
                        ),
                      ),
                      for (var i = _adalar.length - 1; i >= 0; i--)
                        Positioned(
                          // Ekran kenarına taşmayacak en geniş, ortalı alan
                          left: yer.duraklar[i].dx * s - _etiketYari(yer, i),
                          width: 2 * _etiketYari(yer, i),
                          top: (yer.duraklar[i].dy + (widget.sinif >= 3 ? 34 : 25)) * s,
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: _Etiket(
                              key: ValueKey('ada_${_adalar[i].id}'),
                              ada: _adalar[i],
                              sira: i,
                              motor: m,
                              yildiz: p.adalar[_adalar[i].id] ?? 0,
                              acik: _acik!.contains(_adalar[i].id),
                              simdiki: i == simdiki && _acik!.contains(_adalar[i].id),
                              onTap: () => _durakDokun(i),
                            ),
                          ),
                        ),
                      Positioned(
                        left: 0,
                        top: 0,
                        child: AnimatedBuilder(
                          animation: m,
                          builder: (_, child) {
                            final h = m.karakter;
                            return Transform(
                              transform: Matrix4.translationValues(h.p.dx * s, (h.p.dy - h.yukari) * s, 0)
                                ..rotateZ(h.egim)
                                ..scaleByDouble(1 + h.esne, 1 - h.esne, 1, 1)
                                ..translateByDouble(-kb / 2, -kb * 1.15 * .94, 0, 1),
                              child: child,
                            );
                          },
                          child: RepaintBoundary(
                            child: ValueListenableBuilder(
                              valueListenable: Ses.konusuyor,
                              builder: (_, konusuyor, _) => Karakter(
                                tur: p.tur,
                                kiyafet: p.kiyafet,
                                boyut: kb,
                                ruh: _sevinc ? Ruh.mutlu : (konusuyor ? Ruh.konusuyor : Ruh.bosta),
                                onDokun: () {
                                  if (!_mesgul) _davetEt();
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: RepaintBoundary(child: CustomPaint(painter: _PufCizer(m))),
                        ),
                      ),
                      if (_balon case (final i, final metin, final no, final ebeveyn)) _balonYeri(yer, i, metin, no, ebeveyn, k.maxWidth),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(left: 0, right: 0, top: 0, height: widget.ustBosluk + _gokBoy + 24, child: _gokyuzu(m, k.maxWidth)),
          ],
        );
      },
    );
  }

  double _etiketYari(Yerlesim y, int i) => min(130.0, min(y.duraklar[i].dx, y.w - y.duraklar[i].dx) - 5) * y.s;

  Widget _balonYeri(Yerlesim yer, int i, String metin, int no, bool ebeveyn, double w) {
    final s = yer.s, en = min(236.0 * max(1.0, s * .9), w - 24);
    final x = yer.duraklar[i].dx * s, sol = (x - en / 2).clamp(12.0, w - 12 - en);
    return Positioned(
      left: sol,
      width: en,
      bottom: _balonAlt(yer, i, ebeveyn),
      child: IgnorePointer(
        ignoring: !ebeveyn,
        child: Center(
          child: KonusmaBalonu(
            metin,
            key: ValueKey('balon_$no'),
            kuyruk: .5,
            // Çocuğa fiyat ya da satın alma sözü gösterilmez; düğme ebeveyn kapısına gider
            alt: ebeveyn
                ? ZiplayanDugme(
                    key: const ValueKey('kilitli_ebeveyn'),
                    renk: const Color(0xFFDDF1F6),
                    altRenk: const Color(0xFFA9D3DE),
                    kalinlik: 4,
                    yaricap: 20,
                    dolgu: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    onTap: () {
                      _balonKapat();
                      Ses.sus();
                      unawaited(uyelikKapidanAc(context));
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [const Icon(Icons.lock_rounded, size: 18, color: Renk.murekkep), const SizedBox(width: 6), Text('Büyükler için', style: yazi(16))],
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }

  Offset _gokYeri(int i, double w, double t) => Offset(w * (i == 0 ? .2 : .79) + 9 * sin((t - 10) * .25 + i * 2), widget.ustBosluk + _gokBoy - (i == 0 ? 15 : 24));

  Widget _gokyuzu(Motor m, double w) {
    final gok = gokRengi(widget.sinif), renk = yaziRengi(widget.sinif), dunya = dunyaBul(widget.sinif);
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.deferToChild,
            onTapUp: (t) {
              for (var i = 0; i < 2; i++) {
                if ((_gokYeri(i, w, m.t) - t.localPosition).distance < 40) m.oynat(_gokteki[i]);
              }
            },
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _GokCizer(m, gok, widget.sinif == 2 ? const Color(0xFFFFD3A6) : Color.lerp(gok, zeminRengi(widget.sinif), .45)!, widget.ustBosluk + _gokBoy, (c) {
                  for (var i = 0; i < 2; i++) {
                    final o = _gokYeri(i, w, m.t);
                    c.grup(() => _gokteki[i].ciz(c, m.t + i * 1.7, _gokteki[i].yas(m.simdi)), x: o.dx, y: o.dy, sx: i == 0 ? .92 : .78);
                  }
                }, (o) => [for (var i = 0; i < 2; i++) _anlam(Rect.fromCircle(center: _gokYeri(i, w, 10), radius: 26), _gokteki[i].etiket, () => m.oynat(_gokteki[i]))]),
              ),
            ),
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          top: widget.ustBosluk + 62,
          height: 60,
          child: Row(
            children: [
              _ok(-1, Icons.chevron_left_rounded, widget.sinif > 1),
              Expanded(
                child: Semantics(
                  button: true,
                  label: '${widget.sinif}. sınıf, ${dunya.ad}. Başka dünya seç',
                  excludeSemantics: true,
                  onTap: widget.onSec,
                  child: GestureDetector(
                    key: ValueKey('dunya_sec_${widget.sinif}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Ses.cal(Efekt.dokun);
                      widget.onSec();
                    },
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${widget.sinif}. sınıf',
                                style: yazi(16, kalinlik: FontWeight.w700, renk: renk),
                              ),
                              Icon(Icons.expand_more_rounded, size: 22, color: renk),
                            ],
                          ),
                          Text(dunya.ad, style: yazi(30, renk: renk, satir: 1.05)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _ok(1, Icons.chevron_right_rounded, widget.sinif < 4),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ok(int yon, IconData simge, bool var_) => SizedBox(
    width: 48,
    child: var_
        ? ZiplayanDugme(
            key: ValueKey(yon < 0 ? 'onceki_dunya' : 'sonraki_dunya'),
            etiket: '${widget.sinif + yon}. sınıf dünyasına geç',
            dolgu: EdgeInsets.zero,
            kalinlik: 4,
            onTap: () => widget.onKomsu(yon),
            child: Icon(simge, size: 32, color: Renk.murekkep),
          )
        : null,
  );
}

void _gokBulutu(Canvas c, double t, double y) {
  // Dokununca ezilir, damla bırakır
  if (y >= 0) {
    for (var i = 0; i < 5; i++) {
      final u = (y * 1.5 - i * .12).clamp(0.0, 1.0);
      if (u > 0 && u < 1) c.grup(() => c.y('M0-7q6 8 0 11-6-3 0-11z', const Color(0xFF2A9FE8)), x: -24.0 + i * 12, y: 16 + 44 * u * u, sx: 1 - u * .4);
    }
  }
  c.esnek(.03 * sin(t * 1.3) + .22 * sal(y), () {
    bulut(c);
    if (y >= 0) {
      goz(c, -7, 2, 2.6, 1);
      goz(c, 7, 2, 2.6, 1);
      c.hat('M-4 8q4 4 8 0', Renk.murekkep, 2.2);
    } else {
      c
        ..hat('M-10 3q3 3 6 0', const Color(0xFF8FB4D0), 2.2)
        ..hat('M4 3q3 3 6 0', const Color(0xFF8FB4D0), 2.2);
    }
  });
}

void _gokYildizi(Canvas c, double t, double y) => c.grup(
  () {
    c.yildiz(0, 0, 15);
    goz(c, -3.6, -.5, 2, kirp(t));
    goz(c, 3.6, -.5, 2, kirp(t));
    c.hat('M-2.500 4q2.500 2.500 5 0', Renk.murekkep, 1.7);
  },
  a: .15 * sin(t * 1.4) + 2 * pi * yumusak(oran(y, 1.1)),
  sx: 1 + .07 * sin(t * 2.3) + .35 * tepe(y, 1.1),
);

CustomPainterSemantics _anlam(Rect r, String etiket, VoidCallback onTap) => CustomPainterSemantics(
  rect: r,
  properties: SemanticsProperties(label: etiket, button: true, onTap: onTap, textDirection: TextDirection.ltr),
);

/// Haritanın canlı katmanı: su ışıltıları, sürprizler ve durak gövdeleri
class SahneCizer extends CustomPainter {
  SahneCizer(this.m, this.kaydirma, this.adalar, this.acik) : super(repaint: m);
  final Motor m;
  final ScrollController kaydirma;
  final List<Ada> adalar;
  final List<bool> acik;

  @override
  void paint(Canvas canvas, Size size) {
    final yer = m.yer, t = m.t, s = yer.s;
    final ust = (kaydirma.hasClients ? kaydirma.offset : 0) / s, alt = ust + yer.gorunenBoy / s;
    bool gorunur(double y) => y > ust - 110 && y < alt + 130;
    canvas
      ..save()
      ..scale(s);
    _isilti(canvas, yer, t, gorunur);
    for (final x in m.surprizler) {
      final p = x.yer(t);
      if (!gorunur(p.dy)) continue;
      canvas.grup(() => x.ciz(canvas, t, x.yas(m.simdi)), x: p.dx, y: p.dy);
    }
    for (var i = adalar.length - 1; i >= 0; i--) {
      final p = yer.duraklar[i] + m.durakKayma(i), o = m.girisOlcek(i);
      if (!gorunur(p.dy) || o <= .01) continue;
      final a = acik[i] ? (m.acilisYas(i) / .7).clamp(0.0, 1.0) : 0.0;
      final tepki = m.durakYas(i);
      canvas.grup(
        () {
          durakCiz(canvas, ada: adalar[i], sira: i, t: t, tepki: tepki, acilma: yumusak(a));
          if (a < 1) {
            canvas.grup(
              () => kilit(canvas, kontur: yer.sinif == 3, titreme: tepki >= 0 ? .55 * sal(tepki, hiz: 30, son: 3.5) : 0, acilma: a),
              x: 30,
              y: yer.zeminY - 16 - 70 * a * a,
              sx: 1.55 * (1 - a * a) + .01,
            );
          }
        },
        x: p.dx,
        y: p.dy,
        sx: o,
      );
    }
    canvas.restore();
  }

  void _isilti(Canvas c, Yerlesim yer, double t, bool Function(double) gorunur) {
    final r = Random(3);
    switch (yer.sinif) {
      case 1:
        for (var i = 0; i < 18; i++) {
          final x = r.nextDouble() * (yer.w + 20) - 30, y = 90 + (yer.h - 170) * (i + r.nextDouble() * .6) / 18, f = r.nextDouble() * 6;
          if (!gorunur(y)) continue;
          c.grup(() => c.hat('M0 0q9-8 18 0t18 0', Color.fromRGBO(255, 255, 255, .28 + .2 * sin(t * 1.3 + f)), 4), x: x + 9 * sin(t * .6 + f), y: y + 2 * sin(t * 1.1 + f));
        }
      case 2:
        // Rüzgârda uçuşan tohumlar
        for (var i = 0; i < 12; i++) {
          final h = 9 + r.nextDouble() * 10, f = r.nextDouble(), y0 = 110 + (yer.h - 200) * r.nextDouble();
          final x = ((t * h + f * (yer.w + 40)) % (yer.w + 40)) - 20, y = y0 + 12 * sin(t * .8 + f * 9);
          if (!gorunur(y)) continue;
          c.grup(() => c.y('M0 3q-5-5 0-10 5 5 0 10z', const Color(0xCCFFFFFF)), x: x, y: y, a: t * .7 + f * 6);
        }
      case 3:
        for (var i = 0; i < 22; i++) {
          final x = r.nextDouble() * yer.w, y = r.nextDouble() * (yer.h - 90), f = r.nextDouble() * 6;
          if (!gorunur(y)) continue;
          c.yildiz(x, y, 2.6 + 1.9 * sin(t * 1.8 + f), const Color(0xFFFFE48A));
        }
      default:
        for (var i = 0; i < 6; i++) {
          final h = 5 + r.nextDouble() * 6, f = r.nextDouble(), y = 60 + (yer.h - 260) * (i + .5) / 6;
          if (!gorunur(y)) continue;
          c.grup(() => c.y('M-32 20q-16-2-10-18 6-12 20-8 6-18 26-14 16 2 18 16 18-4 22 10 2 14-14 14z', const Color(0x59FFFFFF)), x: ((t * h + f * (yer.w + 120)) % (yer.w + 120)) - 60, y: y, sx: .5 + f * .3);
        }
    }
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (_) => [for (final x in m.surprizler) _anlam(Rect.fromCircle(center: x.ev * m.yer.s, radius: max(24, x.r * m.yer.s * .8)), x.etiket, () => m.oynat(x))];

  @override
  bool shouldRepaint(SahneCizer o) => true;

  @override
  bool shouldRebuildSemantics(SahneCizer oldDelegate) => oldDelegate.m != m;
}

class _PufCizer extends CustomPainter {
  _PufCizer(this.m) : super(repaint: m);
  final Motor m;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(m.yer.s);
    m.pufleriCiz(canvas);
  }

  @override
  bool shouldRepaint(_PufCizer o) => o.m != m;
}

class _GokCizer extends CustomPainter {
  _GokCizer(this.m, this.renk, this.arka, this.boy, this.ciz, this.anlam) : super(repaint: m);
  final Motor m;
  final Color renk, arka;
  final double boy;
  final void Function(Canvas) ciz;
  final List<CustomPainterSemantics> Function(Size) anlam;
  Path? _on;
  Size? _boyut;

  @override
  void paint(Canvas canvas, Size size) {
    if (_boyut != size) {
      _boyut = size;
      _on = gokYolu(size.width + 60, boy, 8);
    }
    // Arkadaki dalga hafifçe kayar
    canvas
      ..grup(() => canvas.drawPath(_on!, boya(arka)), x: -30 + 16 * sin(m.t * .5), y: 11)
      ..grup(() => canvas.drawPath(_on!, boya(renk)), x: -14 - 9 * sin(m.t * .4));
    ciz(canvas);
  }

  /// Yalnızca şeridin kendisi dokunma alır; altındaki harita serbest kalır
  @override
  bool? hitTest(Offset p) => p.dy < boy;

  @override
  SemanticsBuilderCallback get semanticsBuilder => anlam;

  @override
  bool shouldRepaint(_GokCizer o) => true;

  @override
  bool shouldRebuildSemantics(_GokCizer o) => o.m != m;
}

// ------------------------------------------------------------------ Durak etiketi

class _Etiket extends StatelessWidget {
  const _Etiket({super.key, required this.ada, required this.sira, required this.motor, required this.yildiz, required this.acik, required this.simdiki, required this.onTap});
  final Ada ada;
  final int sira, yildiz;
  final Motor motor;
  final bool acik, simdiki;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = motor.yer.s, k = s > 1 ? 1 + (s - 1) * .8 : 1.0;
    final durum = acik ? (yildiz > 0 ? '3 yıldızdan $yildiz yıldız. Oyna' : 'Oyna') : 'Kilitli';
    final ad = simdiki ? '${ada.ad}: oyna' : ada.ad;
    return AnimatedBuilder(
      animation: motor,
      builder: (_, child) {
        final y = motor.durakYas(sira), kay = motor.durakKayma(sira);
        final nabiz = simdiki && !motor.az && !motor.yuruyor ? .035 * (.5 + .5 * sin(motor.t * 3.4)) : 0.0;
        final o = motor.girisOlcek(sira) * (1 + nabiz + .1 * sal(y));
        return Transform.translate(
          offset: kay * s,
          child: Transform.rotate(
            angle: acik ? 0 : .09 * sal(y, hiz: 22),
            child: Transform.scale(scale: max(.001, o), child: child),
          ),
        );
      },
      child: Semantics(
        button: true,
        label: '${ada.ad}. $durum',
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: 48 * max(1, s * .9), minWidth: 84 * k),
            padding: EdgeInsets.symmetric(horizontal: 15 * k, vertical: 3 * k),
            decoration: BoxDecoration(
              color: simdiki ? Renk.gunes : Colors.white,
              borderRadius: BorderRadius.circular(24 * k),
              boxShadow: [BoxShadow(color: simdiki ? Renk.gunesKoyu : const Color(0x471C2B5A), offset: Offset(0, 4 * k))],
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(ad, maxLines: 1, style: yazi(18 * k, satir: 1.1)),
                  if (yildiz > 0)
                    _Yildizlar(yildiz, 20 * k, serit: simdiki)
                  else if (!acik)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.lock_rounded, size: 14 * k, color: const Color(0xFF5B678C)),
                        SizedBox(width: 3 * k),
                        Text(
                          'Kilitli',
                          style: yazi(13.5 * k, kalinlik: FontWeight.w700, renk: const Color(0xFF5B678C), satir: 1.15),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kazanılan yıldızlar; sayı artınca yenileri sırayla zıplayarak gelir
class _Yildizlar extends StatefulWidget {
  const _Yildizlar(this.sayi, this.boy, {required this.serit});
  final int sayi;
  final double boy;

  /// Sarı etikette yıldızlar seçilsin diye arkalarına beyaz şerit
  final bool serit;

  @override
  State<_Yildizlar> createState() => _YildizlarState();
}

class _YildizlarState extends State<_Yildizlar> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300), value: 1);
  int _eski = 0;

  @override
  void didUpdateWidget(_Yildizlar o) {
    super.didUpdateWidget(o);
    if (widget.sayi > o.sayi) {
      _eski = o.sayi;
      unawaited(_c.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(widget.boy * 3.2, widget.boy), painter: _YildizlarCizer(_c, widget.sayi, _eski, widget.serit));
}

class _YildizlarCizer extends CustomPainter {
  _YildizlarCizer(this.a, this.sayi, this.eski, this.serit) : super(repaint: a);
  final Animation<double> a;
  final int sayi, eski;
  final bool serit;

  @override
  void paint(Canvas canvas, Size size) {
    final b = size.height;
    if (serit) canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(-b * .15, 0, size.width + b * .15, b), Radius.circular(b / 2)), boya(Colors.white));
    for (var i = 0; i < 3; i++) {
      final x = size.width / 2 + (i - 1) * b * 1.06, y = b * .5;
      canvas.yildiz(x, y, b * .4, const Color(0xFFCBD5E4));
      if (i >= sayi) continue;
      final v = i < eski ? 1.0 : ((a.value - (i - eski) * .22) / .5).clamp(0.0, 1.0);
      if (v > 0) canvas.grup(() => canvas.yildiz(0, 0, b * .4), x: x, y: y, sx: Curves.easeOutBack.transform(v), a: (1 - v) * 2);
    }
  }

  @override
  bool shouldRepaint(_YildizlarCizer o) => o.sayi != sayi || o.eski != eski || o.serit != serit;
}

// ------------------------------------------------------------------ Alt gezinme

class _AltGezinme extends StatelessWidget {
  const _AltGezinme({required this.bosluk, required this.onHarita, required this.onCikartma, required this.onDolap, required this.onEbeveyn});
  final double bosluk;
  final VoidCallback onHarita, onCikartma, onDolap, onEbeveyn;

  @override
  Widget build(BuildContext context) => Container(
    height: _navBoy + bosluk,
    padding: EdgeInsets.fromLTRB(12, 8, 12, 8 + bosluk),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Row(
          children: [
            _GezDugme(
              'Harita',
              true,
              onHarita,
              (c) => c
                ..y('M-12-8l8-3 8 3 8-3v19l-8 3-8-3-8 3z', Renk.deniz)
                ..hat('M-4-10.500v18M4-7.500v18', Colors.white, 2),
            ),
            const SizedBox(width: 6),
            _GezDugme('Çıkartmalar', false, onCikartma, (c) => c.yildiz(0, 1, 11)),
            const SizedBox(width: 6),
            _GezDugme('Dolap', false, onDolap, (c) => c.y('M-5-10l5 4 5-4 8 6-4 6-3-2v11H-6V0l-3 2-4-6z', Renk.nar)),
            const SizedBox(width: 6),
            _GezDugme('Ebeveyn', false, onEbeveyn, (c) => c.grup(() => kilit(c), y: 1, sx: .95)),
          ],
        ),
      ),
    ),
  );
}

class _GezDugme extends StatefulWidget {
  const _GezDugme(this.ad, this.secili, this.onTap, this.ciz);
  final String ad;
  final bool secili;
  final VoidCallback onTap;
  final void Function(Canvas) ciz;

  @override
  State<_GezDugme> createState() => _GezDugmeState();
}

class _GezDugmeState extends State<_GezDugme> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900), value: 1);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      button: true,
      selected: widget.secili,
      label: widget.ad,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        key: ValueKey('gez_${widget.ad}'),
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => unawaited(_c.forward(from: 0)),
        onTap: () {
          HapticFeedback.lightImpact();
          Ses.cal(Efekt.dokun);
          widget.onTap();
        },
        child: DecoratedBox(
          decoration: BoxDecoration(color: widget.secili ? const Color(0xFFFFE9A8) : null, borderRadius: BorderRadius.circular(20)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CustomPaint(size: const Size(34, 30), painter: _SimgeCizer(_c, widget.ciz)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(widget.ad, style: yazi(15, kalinlik: FontWeight.w700, satir: 1.2)),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SimgeCizer extends CustomPainter {
  _SimgeCizer(this.a, this.ciz) : super(repaint: a);
  final Animation<double> a;
  final void Function(Canvas) ciz;

  @override
  void paint(Canvas canvas, Size size) {
    final y = a.value < 1 ? a.value * .9 : -1.0;
    canvas.grup(() => canvas.esnek(.25 * sal(y), () => ciz(canvas), dip: 12), x: size.width / 2, y: size.height / 2 + zipla(y, 9), a: .3 * sal(y, hiz: 10));
  }

  @override
  bool shouldRepaint(_SimgeCizer o) => false;
}
