// Sayı treni: örüntüdeki boş vagonu doğru sayıyla tamamla. Çizim tren_cizim.dart içindedir.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import 'sahne.dart';
import 'tren_hayvan.dart';
import 'tren_ortak.dart';

part 'tren_cizim.dart';

class TrenSahnesi extends Sahne {
  const TrenSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<TrenSahnesi> createState() => _TrenSahnesiState();
}

/// Lokomotifin [araclar] içindeki sırası: dizinin en önünde, sağdadır
const _loko = 5;

enum _Mod { evde, surukleniyor, gidiyor, donuyor, takili }

/// Yan hattaki aday vagon
class _Aday {
  _Aday(this.deger, this.yolcu);
  final int deger;
  final Hayvan yolcu;

  /// Rayın üstündeki orta noktası ve büyüklüğü (0 yan hattaki, 1 trendeki)
  Offset yer = Offset.zero;
  double boyut = 0, egim = 0;
  _Mod mod = _Mod.evde;
  double basla = 0;
  Offset cikis = Offset.zero;
  double cikisBoyut = 0;
  bool vinc = false;
  Offset parmak = Offset.zero;

  /// Sahneye sağdan yuvarlanarak girer
  final gelis = Yay(sertlik: 70, sonum: 11);
  final zip = Yay(sertlik: 320, sonum: 12);
  final bas = Yay(sertlik: 170, sonum: 14);
}

/// Yerleşim: her şey sahnenin eninden ve boyundan türetilir
class _Olcu {
  _Olcu(this.boy) {
    final w = boy.width, h = boy.height;
    u = min((w - 4) / 436, h * .0023);
    ray = h * .625;
    sol = (w - 436 * u) / 2 + 2 * u;
    serit = h - max(14, h * .04);
    final bosluk = max(44.0, h * .115);
    en = min(w * .275, h * .24);
    final tam = min(serit - ray - bosluk, en * 1.02);
    teker = min(en / 66 * .72, tam / 88);
    govde = tam - 22 * teker;
    kopekB = min(bosluk * .76, 84);
    kopekX = w * .11;
    kopekY = ray + bosluk * .87;
    hayvanB = min(ray * .125, w * .1);
  }
  final Size boy;
  late final double u, ray, sol, serit, en, teker, govde, kopekB, kopekX, kopekY, hayvanB;

  /// Ray hafifçe dalgalıdır
  double yol(double x) => ray + boy.height * .006 * sin(x / boy.width * 5.6 + .5);
  double yolAci(double x) => boy.height * .006 * 5.6 / boy.width * cos(x / boy.width * 5.6 + .5);
  double vagonX(int i) => sol + (33 + 69 * i) * u;
  double get lokoX => sol + 346 * u;
  double adayX(int i, int n) => boy.width * (i + .5) / n + (i - (n - 1) / 2) * -boy.width * .008;
  double get adayTam => govde + 22 * teker;
  Offset get degirmen => Offset(boy.width * .15, ray * .6);
  Offset get koyun => Offset(boy.width * .43, ray * .565);
  Offset get inek => Offset(boy.width * .65, ray * .56);
  Offset get sinyal => Offset(boy.width * .925, kopekY);
}

class _TrenSahnesiState extends State<TrenSahnesi> with SingleTickerProviderStateMixin, SahneDongusu {
  static const _varis = 1.5;
  static const _hopSuresi = .62;

  _Olcu? _o;
  final _r = Random();
  final _kamera = ValueNotifier(0.0);
  final _parca = Parcaciklar();

  late final List<_Aday> _adaylar;
  late final List<Hayvan> _yolcular;

  // Her araç için: vagon arası boşluk, esneme, yolcunun çıkışı, sayının nabzı
  final _kay = [for (var i = 0; i < 6; i++) Yay(sertlik: 240, sonum: 9)];
  final _zip = [for (var i = 0; i < 6; i++) Yay(sertlik: 300, sonum: 10)];
  final _bas = [for (var i = 0; i < 6; i++) Yay(sertlik: 190, sonum: 13)];
  final _nabiz = [for (var i = 0; i < 6; i++) Yay(sertlik: 260, sonum: 12)];
  final _koyunZip = Yay(sertlik: 260, sonum: 9), _inekZip = Yay(sertlik: 260, sonum: 9), _kopekZip = Yay(sertlik: 260, sonum: 9);
  final _yakin = Yay(sertlik: 200, sonum: 18);

  bool _kilit = false;
  bool _geldi = false;
  double? _dogruAn, _kalkis, _ipucuAn;
  double _degirmenAci = .4, _degirmenHiz = .7, _sinyalAn = -9, _duman = 0, _bakis = 2;
  double _koyunSen = -9, _inekSen = -9, _kopekSen = -9;

  int get _bosluk => widget.soru.a.clamp(0, widget.soru.dizi.length - 1);

  @override
  void initState() {
    super.initState();
    final surucu = hayvanOlarak(widget.tur);
    final h = Hayvan.values.where((e) => e != surucu).toList()..shuffle(_r);
    _yolcular = [...h.take(5), surucu];
    _adaylar = [for (final (i, d) in widget.soru.secenekler.indexed) _Aday(d, d == widget.soru.cevap ? _yolcular[_bosluk] : h[(_bosluk + 1 + i) % h.length])];
    if (widget.ipucu) _ipucuAn = .8;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (az) _geldi = true;
  }

  @override
  void didUpdateWidget(TrenSahnesi eski) {
    super.didUpdateWidget(eski);
    if (widget.ipucu && !eski.ipucu) {
      _ipucuAn = t + .9;
      uyandir();
    }
  }

  @override
  void dispose() {
    _kamera.dispose();
    super.dispose();
  }

  void _yerlestir(Size s) {
    if (_o?.boy == s) return;
    final ilk = _o == null;
    _o = _Olcu(s);
    for (final (i, a) in _adaylar.indexed) {
      if (a.mod == _Mod.evde) a.yer = _ev(i);
      if (ilk && !az) a.gelis.x = s.width * (1.1 + .12 * i);
    }
  }

  Offset _ev(int i) => Offset(_o!.adayX(i, _adaylar.length), _o!.serit);

  // ---- Tren hareketi ----

  /// Aracın durduğu yerden uzaklığı. Öndekiler önce hızlanır, arkadakiler bağlantı boşluğu kadar geciker.
  double trenKayma(int i) {
    final gec = (_loko - i) * .045, w = _o!.boy.width;
    if (_kalkis case final k? when t > k) {
      return max(0, pow(max(0, t - k - gec) / 1.02, 2.2) * w * 1.15) + _kay[i].x * _o!.u;
    }
    if (!_geldi) {
      final p = oran(t, gec, _varis);
      return -w * 1.12 * pow(1 - p, 2.6) + _kay[i].x * _o!.u;
    }
    return _kay[i].x * _o!.u;
  }

  bool get _yolda => !_geldi || (_kalkis != null && t > _kalkis!);

  Offset get _hedef {
    final x = _o!.vagonX(_bosluk) + trenKayma(_bosluk);
    return Offset(x, _o!.yol(x));
  }

  Offset get _baca => Offset(_o!.lokoX + 56 * _o!.u + trenKayma(_loko), _o!.ray - 122 * _o!.u);

  void _puf({double guc = 1, Color renk = Colors.white, int adet = 1}) {
    if (_o == null) return;
    final u = _o!.u, b = _baca;
    for (var i = 0; i < adet; i++) {
      _parca.ekle(Parcacik(b.dx + (_r.nextDouble() - .5) * 8 * u, b.dy, (-26 - 22 * _r.nextDouble()) * u * (.6 + guc * .4), (-46 - 26 * _r.nextDouble()) * u * (.6 + guc * .4), (7 + 4 * _r.nextDouble()) * u * guc, 1.3 + .5 * _r.nextDouble(), renk, buyume: 9 * u * guc, surtunme: .9, saydam: .92));
    }
    _zip[_loko].it(-1.3 * guc);
  }

  void _dusTozu(Offset m, double u) {
    for (var i = 0; i < 8; i++) {
      final y = i.isEven ? 1.0 : -1.0;
      _parca.ekle(Parcacik(m.dx + y * 24 * u, m.dy - 3 * u, y * (40 + 60 * _r.nextDouble()) * u, -(10 + 40 * _r.nextDouble()) * u, (5 + 3 * _r.nextDouble()) * u, .5 + .25 * _r.nextDouble(), const Color(0xFFFFE3A6), buyume: 7 * u, surtunme: 3, saydam: .85));
    }
  }

  @override
  bool get suruyor =>
      _ipucuAn != null && t < _ipucuAn! + .2 ||
      _adaylar.any((a) => a.mod == _Mod.gidiyor || a.mod == _Mod.donuyor || a.mod == _Mod.surukleniyor || !a.zip.sakin || !a.bas.sakin) ||
      [..._kay, ..._zip, ..._bas, ..._nabiz, _koyunZip, _inekZip, _kopekZip, _yakin].any((y) => !y.sakin) ||
      (_dogruAn != null && t < _dogruAn! + 1) ||
      t - _sinyalAn < 1.6 ||
      !_parca.bos;

  @override
  void adim(double dt) {
    final o = _o;
    if (o == null) return;
    for (var i = 0; i < 6; i++) {
      _kay[i].adim(dt);
      _zip[i].adim(dt);
      _bas[i].adim(dt);
      _nabiz[i].adim(dt);
    }
    for (final y in [_koyunZip, _inekZip, _kopekZip, _yakin]) {
      y.adim(dt);
    }
    _parca.adim(dt);

    if (!_geldi && t >= _varis + .24) {
      // Fren: vagonlar sırayla öndekine dayanır
      _geldi = true;
      for (var i = 0; i < 6; i++) {
        sonra((_loko - i) * .05, () {
          _kay[i].it(i == _loko ? -60 : 75);
          _zip[i].it(-2.2);
        });
      }
      _sinyalAn = -9;
      _puf(guc: 1.2, adet: 3);
      Ses.cal(Efekt.dus, ses: .35);
    }
    final yolda = _yolda;
    if (!az) {
      _duman -= dt;
      if (_duman <= 0) {
        _duman = yolda ? .11 : 1.05 + _r.nextDouble() * .5;
        _puf(guc: yolda ? 1.15 : .85);
      }
      _degirmenAci += _degirmenHiz * dt;
      _degirmenHiz += (.7 + (yolda ? 1.6 : 0) - _degirmenHiz) * dt * .7;
      // Boş dururken sırayla bir yolcu dışarı bakar
      _bakis -= dt;
      if (_bakis <= 0 && !_kilit && _geldi) {
        _bakis = 1.5 + _r.nextDouble() * 1.4;
        if (_ipucuAn == null && _r.nextBool()) {
          final i = _r.nextInt(5);
          if (i != _bosluk) _goster(i, .52, 1.2);
        } else if (_adaylar.isNotEmpty) {
          final a = _adaylar[_r.nextInt(_adaylar.length)];
          if (a.mod == _Mod.evde) {
            a.bas.hedef = .46;
            a.zip.it(-1.5);
            sonra(1.1, () => a.bas.hedef = 0);
          }
        }
      }
    }
    final w = o.boy.width;
    final k = !_geldi ? -pow(1 - oran(t, 0, _varis), 2).toDouble() : (_kalkis != null && t > _kalkis! ? oran(t, _kalkis!, 1.3) * oran(t, _kalkis!, 1.3) : 0.0);
    if (k != _kamera.value) _kamera.value = k;

    for (final (i, a) in _adaylar.indexed) {
      a.gelis.adim(dt);
      a.zip.adim(dt);
      a.bas.adim(dt);
      switch (a.mod) {
        case _Mod.evde:
          a
            ..yer = _ev(i) + Offset(a.gelis.x, 0)
            ..boyut = 0
            ..egim += (0 - a.egim) * min(1, dt * 12);
        case _Mod.surukleniyor:
          final once = a.yer;
          a.yer += (a.parmak - a.yer) * min(1, dt * 22);
          final hiz = (a.yer.dx - once.dx) / dt;
          a.egim += ((hiz / w * .22).clamp(-.35, .35) - a.egim) * min(1, dt * 10);
          final y = _yakinlik(a);
          _yakin.hedef = y > .35 ? 1 : 0;
          a.boyut += (ara(.15, .9, y) - a.boyut) * min(1, dt * 12);
        case _Mod.gidiyor:
          final sure = a.vinc ? .56 : .2, k = oran(t, a.basla, sure);
          final h = _hedef;
          final y = Curves.easeInOutCubic.transform(k), kalk = a.vinc ? sin(pi * min(1, k * 1.04)) * o.boy.height * .09 : 0.0;
          a
            ..yer = Offset(ara(a.cikis.dx, h.dx, Curves.easeInOutSine.transform(k)), ara(a.cikis.dy, h.dy, y) - kalk)
            ..boyut = ara(a.cikisBoyut, 1, y)
            ..egim = a.vinc ? sin(k * pi * 3) * .1 * (1 - k) : a.egim * (1 - k);
          if (k >= 1) _yerlesti(i);
        case _Mod.donuyor:
          final k = oran(t, a.basla, .62), e = _ev(i);
          a
            ..yer = Offset(ara(a.cikis.dx, e.dx, k), ara(a.cikis.dy, e.dy, Curves.easeInQuad.transform(k)) - sin(pi * k) * o.boy.height * .1)
            ..boyut = 1 - k
            ..egim = (e.dx < a.cikis.dx ? -1 : 1) * sin(pi * k) * .4;
          if (k >= 1) {
            a.mod = _Mod.evde;
            a.egim = 0;
            a.zip.it(-3.4);
            _dusTozu(e, o.teker);
          }
        case _Mod.takili:
          a
            ..yer = _hedef
            ..boyut = 1
            ..egim = 0;
      }
    }
  }

  double _yakinlik(_Aday a) {
    final h = _hedef, d = a.yer - h;
    final x = d.dx / (80 * _o!.u), y = d.dy / (78 * _o!.u);
    return (1.25 - sqrt(x * x + y * y)).clamp(0.0, 1.0);
  }

  // ---- Etkileşim ----

  bool get _mesgul => _kilit || _adaylar.any((a) => a.mod == _Mod.gidiyor || a.mod == _Mod.surukleniyor);

  void _bastir(_Aday a) {
    if (_mesgul || a.mod != _Mod.evde) return;
    a.zip.it(-2.4);
    uyandir();
  }

  void _adayDokun(int i) {
    final a = _adaylar[i];
    if (_mesgul || a.mod != _Mod.evde || _o == null) return;
    Ses.cal(Efekt.hop, ses: .6);
    a
      ..mod = _Mod.gidiyor
      ..vinc = true
      ..basla = t
      ..cikis = a.yer
      ..cikisBoyut = 0;
    a.zip.it(3);
    _yakin.hedef = 1;
    uyandir();
  }

  void _tut(int i, Offset p) {
    final a = _adaylar[i];
    if (_mesgul || a.mod != _Mod.evde || _o == null) return;
    Ses.cal(Efekt.dokun, ses: .6);
    a
      ..mod = _Mod.surukleniyor
      ..vinc = false;
    a.zip.it(3);
    a.bas.hedef = .6;
    _tasi(i, p);
    uyandir();
  }

  void _tasi(int i, Offset genel) {
    final a = _adaylar[i], kutu = context.findRenderObject();
    if (a.mod != _Mod.surukleniyor || kutu is! RenderBox) return;
    final o = _o!, p = kutu.globalToLocal(genel);
    // Vagon parmağın biraz üstünde durur ki sayısı görünsün
    a.parmak = Offset(p.dx.clamp(o.en * .3, o.boy.width - o.en * .3), (p.dy + o.adayTam * .3).clamp(o.adayTam * .8, o.boy.height));
  }

  void _birak(int i) {
    final a = _adaylar[i];
    if (a.mod != _Mod.surukleniyor) return;
    a.yer = Offset.lerp(a.yer, a.parmak, .7)!;
    a.bas.hedef = 0;
    final tam = _yakinlik(a) > .12;
    a
      ..basla = t
      ..cikis = a.yer
      ..cikisBoyut = a.boyut
      ..mod = tam ? _Mod.gidiyor : _Mod.donuyor;
    if (!tam) _yakin.hedef = 0;
    uyandir();
  }

  void _yerlesti(int i) {
    final a = _adaylar[i], o = _o!, m = _hedef, dogru = a.deger == widget.soru.cevap;
    _yakin.hedef = 0;
    Ses.cal(Efekt.dus, ses: .7);
    // Çarpma iki yana dalga dalga yayılır
    for (var j = 0; j < 6; j++) {
      final d = (j - _bosluk).abs();
      if (d == 0) continue;
      sonra(d * .045, () {
        _kay[j].it((j < _bosluk ? -1 : 1) * (dogru ? 60 : 105) / d.toDouble());
        _zip[j].it(-2.6 / d);
      });
    }
    if (!dogru) {
      a
        ..mod = _Mod.donuyor
        ..basla = t
        ..cikis = m
        ..cikisBoyut = 1;
      sonra(.12, () => _puf(guc: .8, renk: const Color(0xFFB9AFC0), adet: 3));
      _kopekZip.it(-3);
      _kopekSen = t;
      widget.onYanit(false);
      return;
    }
    _kilit = true;
    a.mod = _Mod.takili;
    _dogruAn = t;
    _dusTozu(m, o.u);
    _zip[_bosluk].it(-4);
    _nabiz[_bosluk].it(5);
    _parca.sacil(m - Offset(0, 60 * o.u), 62 * o.u, adet: 18);
    for (var j = 0; j < 6; j++) {
      sonra(.22 + ((j - _bosluk).abs()) * .09, () {
        _bas[j].hedef = 1;
        _zip[j].it(2.2);
        _parca.sacil(Offset(o.vagonX(min(j, 4)) + (j == 5 ? 60 * o.u : 0), o.ray - 104 * o.u), 36 * o.u, adet: 6, tohum: j);
      });
    }
    sonra(.3, () {
      Ses.cal(Efekt.tren);
      _puf(guc: 1.7, adet: 5);
      _zip[_loko].it(4);
    });
    sonra(.35, () => _koyunZip.it(5));
    sonra(.5, () => _inekZip.it(4));
    sonra(.6, () => _kopekZip.it(5));
    sonra(.8, () => _koyunZip.it(5));
    if (!az) {
      _kalkis = t + 1.12;
      sonra(1.12, () {
        _sinyalAn = t;
        for (var j = 0; j < 6; j++) {
          sonra((_loko - j) * .045, () => _zip[j].it(-1.8));
        }
      });
    }
    widget.onYanit(true);
    setState(() {});
  }

  void _goster(int i, double ne, double sure) {
    _bas[i].hedef = ne;
    _zip[i].it(1.3);
    sonra(sure, () {
      if (!_kilit) _bas[i].hedef = 0;
    });
  }

  void _vagonDokun(int i) {
    _zip[i].it(-3.4);
    _nabiz[i].it(4.5);
    _goster(i, 1, 1.5);
    if (!_kilit) Ses.konus('${widget.soru.dizi[i]}');
    Ses.cal(switch (_yolcular[i]) { Hayvan.kedi => Efekt.miyav, Hayvan.kopek => Efekt.hav, Hayvan.civciv => Efekt.cikcik, _ => Efekt.hop }, ses: .5);
    uyandir();
  }

  void _lokoDokun() {
    Ses.cal(Efekt.tren, ses: .7);
    _puf(guc: 1.8, adet: 6);
    _zip[_loko].it(-4.5);
    _kay[_loko].it(40);
    _bas[_loko].it(6);
    sonra(.16, () => _puf(guc: 1.3, adet: 3));
    for (var i = 4; i >= 0; i--) {
      if (i != _bosluk || _kilit) sonra((5 - i) * .06, () => _zip[i].it(-1.6));
    }
    uyandir();
  }

  void _sevindir(Yay y, Efekt e, void Function() isle) {
    y.it(5.5);
    isle();
    Ses.cal(e, ses: .5);
    uyandir();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, k) {
          final s = k.biggest;
          if (s.width < 10 || s.height < 10) return const SizedBox.shrink();
          _yerlestir(s);
          final o = _o!, n = _adaylar.length, dizi = widget.soru.dizi;
          return Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              RepaintBoundary(child: CustomPaint(size: s, painter: _ArkaCizer(_kamera, o), isComplex: true)),
              RepaintBoundary(child: CustomPaint(size: s, painter: _TrenCizer(this))),
              DokunmaAlani(
                key: const ValueKey('degirmen'),
                alan: Rect.fromCenter(center: o.degirmen.translate(0, -o.ray * .18), width: o.ray * .26, height: o.ray * .36),
                etiket: 'Yel değirmeni',
                onTap: () {
                  _degirmenHiz = 9;
                  Ses.cal(Efekt.hop, ses: .4);
                  uyandir();
                },
              ),
              DokunmaAlani(key: const ValueKey('koyun'), alan: Rect.fromCenter(center: o.koyun.translate(0, -o.hayvanB * .5), width: o.hayvanB * 1.2, height: o.hayvanB), etiket: 'Koyun', onTap: () => _sevindir(_koyunZip, Efekt.hop, () => _koyunSen = t)),
              DokunmaAlani(key: const ValueKey('inek'), alan: Rect.fromCenter(center: o.inek.translate(0, -o.hayvanB * .5), width: o.hayvanB * 1.3, height: o.hayvanB), etiket: 'İnek', onTap: () => _sevindir(_inekZip, Efekt.hop, () => _inekSen = t)),
              for (var i = 0; i < 5 && i < dizi.length; i++)
                if (i != _bosluk || _kilit)
                  DokunmaAlani(
                    key: ValueKey('vagon_$i'),
                    alan: Rect.fromLTRB(o.vagonX(i) - 34 * o.u, o.ray - 92 * o.u, o.vagonX(i) + 34 * o.u, o.ray),
                    etiket: '${i + 1}. vagon: ${dizi[i]}',
                    onTap: () => _vagonDokun(i),
                  )
                else
                  Positioned(
                    left: o.vagonX(i) - 33 * o.u,
                    top: o.ray - 90 * o.u,
                    width: 66 * o.u,
                    height: 90 * o.u,
                    child: Semantics(label: '${i + 1}. vagon: boş'),
                  ),
              DokunmaAlani(key: const ValueKey('lokomotif'), alan: Rect.fromLTRB(o.lokoX - 2 * o.u, o.ray - 132 * o.u, o.lokoX + 82 * o.u, o.ray), etiket: 'Lokomotif, düdük çal', onTap: _lokoDokun),
              DokunmaAlani(
                key: const ValueKey('kopek'),
                alan: Rect.fromCenter(center: Offset(o.kopekX, o.kopekY - o.kopekB * .45), width: o.kopekB, height: o.kopekB * .9),
                etiket: 'Köpek',
                onTap: () => _sevindir(_kopekZip, Efekt.hav, () => _kopekSen = t),
              ),
              DokunmaAlani(
                key: const ValueKey('sinyal'),
                alan: Rect.fromCenter(center: o.sinyal.translate(0, -o.kopekB * .45), width: 48, height: o.kopekB * .9),
                etiket: 'Geçit ışığı',
                onTap: () {
                  _sinyalAn = t;
                  Ses.cal(Efekt.dokun, ses: .5);
                  uyandir();
                },
              ),
              for (var i = 0; i < n; i++)
                DokunmaAlani(
                  key: ValueKey('secenek_$i'),
                  alan: Rect.fromLTRB(o.boy.width * i / n + 3, o.serit - o.adayTam - 4, o.boy.width * (i + 1) / n - 3, o.boy.height),
                  etiket: 'Vagon ${_adaylar[i].deger}',
                  ipucu: 'Boş yere götürmek için dokun ya da sürükle',
                  acik: !_kilit,
                  onBas: () => _bastir(_adaylar[i]),
                  onTap: () => _adayDokun(i),
                  surukle: SurukleIsleri(basla: (p) => _tut(i, p), tasi: (p) => _tasi(i, p), birak: () => _birak(i)),
                ),
            ],
          );
        },
      );
}
