// Simit dükkânı: çocuk fiyatı tam tutan paraları tezgâha koyar.

import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import '../karakterler/karakter.dart';
import 'dukkan_cizim.dart';
import 'pizza_dukkan_ortak.dart';
import 'sahne.dart';

class DukkanSahnesi extends Sahne {
  const DukkanSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<DukkanSahnesi> createState() => _DukkanSahnesiState();
}

/// Tezgâha en çok bu kadar para sığar
const _enCokPara = 20;

const _urunAdi = ['simit', 'poğaça', 'ayran', 'kitap', 'top'];

class _Para {
  _Para(this.deger, Offset p, double o)
      : p = Yay2(p, k: 120, c: 15),
        olcek = Yay(o, k: 220, c: 15),
        cevir = Yay(0, k: 42, c: 8.5, hassas: .01),
        ez = Yay(0, k: 420, c: 13);
  final int deger;
  final Yay2 p;
  final Yay olcek, cevir, ez;
  int? parmak;
  Offset tutma = Offset.zero;
  double yol = 0;
  bool ucuyor = false;

  /// Cüzdana ya da kasaya gidiyor: varınca silinir
  bool gidiyor = false;
  double egim = 0;

  void adim(double dt, bool az) {
    p.adim(dt, az);
    olcek.adim(dt, az);
    cevir.adim(dt, az);
    ez.adim(dt, az);
  }

  bool get durgun => p.durgun && olcek.durgun && cevir.durgun && ez.durgun;
}

class _Guvercin {
  double ucus = -1;
  final gaga = Yay(0, k: 260, c: 13);
  final zip = Yay(0, k: 260, c: 12);
}

class _DukkanSahnesiState extends State<DukkanSahnesi> with SingleTickerProviderStateMixin, TamamliSahne {
  late final Motor _m = Motor(this, adim: _adim, durgun: _durgun);
  final _yazi = YaziDeposu();
  final _zerre = Zerreler();
  late final Map<int, ui.Picture> _resim = {for (final d in _degerler) d: paraResmi(d, _yazi)};
  DukkanYer? _d;

  /// Tezgâhtakiler, konuş sırasıyla
  final List<_Para> _konan = [];

  /// Cüzdana dönen, kasaya giden ya da henüz konmamış olanlar
  final List<_Para> _yolda = [];
  final List<Rect> _gozler = [];
  double _cuzdanOlcek = 1;
  late final List<Yay> _goz = [for (final _ in _degerler) Yay(0, k: 300, c: 13)];

  final _kasaAci = Yay(0, k: 520, c: 7);
  final _kasaEz = Yay(0, k: 380, c: 12);
  final _cekmece = Yay(0, k: 210, c: 11);
  final _zil = Yay(.5, hedef: 0, k: 70, c: 1.7);
  final _dalga = Yay(0, k: 20, c: 5);
  final _etiket = Yay(.3, hedef: 0, k: 42, c: 1.5);
  final _saat = Yay(0, k: 34, c: 8, hassas: .01);
  final _tik = Yay(0, k: 900, c: 24);
  final _bak = Yay(0, k: 170, c: 12);
  final _ortu = Yay(0, k: 420, c: 11, hassas: .05);
  final _musteriEz = Yay(0, k: 300, c: 11);
  final _urunEz = Yay(0, k: 320, c: 9);
  final _urunZip = Yay(0, k: 190, c: 8);
  final _urunDon = Yay(0, k: 30, c: 5);
  final _kese = Yay(0, k: 260, c: 13);
  final _keseX = Yay(0, k: 90, c: 14);
  late final List<Yay> _yaylar = [_kasaAci, _kasaEz, _cekmece, _zil, _dalga, _etiket, _saat, _tik, _bak, _ortu, _musteriEz, _urunEz, _urunZip, _urunDon, _kese, _keseX];
  final _guvercinler = [_Guvercin(), _Guvercin()];

  bool _bitti = false, _dolu = false, _urunKesede = false, _isirildi = false;
  int _doluSira = 0, _yanlisSira = 0;

  /// Yanlıştan sonra kısa süre: 1 az, -1 fazla
  int _fark = 0;
  Ruh _ruh = Ruh.bosta;
  double _tus = 0;
  int _sonTik = 0;
  bool _canli = false;

  List<int> get _degerler => widget.soru.secenekler;
  int get _fiyat => widget.soru.a;
  int get _urunTur => widget.soru.b.clamp(0, 4);
  int get _toplam => _bitti ? _fiyat : _konan.fold(0, (t, p) => t + p.deger);

  @override
  int get konan => _toplam;

  @override
  String get ipucuYazi => widget.soru.paraIpucu([for (final p in _konan) p.deger], enCok: _enCokPara);

  /// Kalanı aşmayan en büyük para; ipucunda parlar
  int? get _uygun {
    final kalan = _fiyat - _toplam, u = _degerler.where((d) => d <= kalan);
    return u.isEmpty ? null : u.reduce(max);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _m.az = hareketAz(context);
    if (_m.az) {
      _zil.otur(0);
      _etiket.otur(0);
      for (final g in _goz) {
        g.otur(1);
      }
    } else if (!_canli) {
      _canli = true;
      for (var i = 0; i < _goz.length; i++) {
        _m.sonra(.1 + i * .07, () => _goz[i].h = 1);
      }
      _urunZip.v = 190;
      _m.sonra(4, _kendiliginden);
    }
    if (_m.az) {
      for (final g in _goz) {
        g.otur(1);
      }
    }
    _m.uyandir();
  }

  @override
  void dispose() {
    _m.dispose();
    for (final r in _resim.values) {
      r.dispose();
    }
    _yazi.dispose();
    super.dispose();
  }

  /// Ara sıra kuşlar yem arar, kedi bakar
  int _sira = 0;
  void _kendiliginden() {
    if (_m.az) {
      _canli = false;
      return;
    }
    if (!_bitti) {
      switch (_sira++ % 3) {
        case 0:
          _gagala(_guvercinler[0], 3);
          _m.sonra(.5, () => _gagala(_guvercinler[1], 2));
        case 1:
          _bak.h = .55;
          _m.sonra(1.4, () => _bak.h = 0);
        default:
          _urunEz.v += 2.5;
          _etiket.v += .8;
      }
    }
    _m.sonra(3.4, _kendiliginden);
  }

  void _gagala(_Guvercin g, int kez) {
    for (var i = 0; i < kez; i++) {
      _m.sonra(i * .32, () => g.gaga.h = 1);
      _m.sonra(i * .32 + .15, () => g.gaga.h = 0);
    }
  }

  // ---- Yerleşim ----

  void _yerles(Size b) {
    if (_d?.b == b) return;
    final d = _d = DukkanYer(b, _degerler.length);
    _gozler.clear();
    final n = _degerler.length, sutun = (n / d.satir).ceil(), k = d.cuzdan.deflate(7), gw = k.width / sutun, gh = k.height / d.satir;
    for (var i = 0; i < n; i++) {
      _gozler.add(Rect.fromLTWH(k.left + (i % sutun) * gw, k.top + (i ~/ sutun) * gh, gw, gh));
    }
    final enB = _degerler.map(paraBoy).reduce((a, b) => Size(max(a.width, b.width), max(a.height, b.height)));
    _cuzdanOlcek = min(min(gw * .88 / enB.width, gh * .84 / enB.height), 2.0);
    for (final p in _yolda) {
      p.gidiyor = true;
    }
    _diz(aninda: true);
    _m.uyandir();
  }

  Offset _gozM(int deger) => _gozler[_degerler.indexOf(deger)].center - Offset(0, 2 * _cuzdanOlcek);

  /// Paraları büyükten küçüğe satırlara dizer; sığana kadar küçültür
  void _diz({bool aninda = false}) {
    final d = _d;
    if (d == null || _konan.isEmpty) return;
    final sirali = [..._konan]..sort((a, b) => b.deger != a.deger ? b.deger.compareTo(a.deger) : _konan.indexOf(a).compareTo(_konan.indexOf(b)));
    final alan = d.mat.deflate(12), enUst = (d.b.width / 390 * 1.35).clamp(1.2, 1.9);
    List<List<_Para>> satirlar = const [];
    var o = enUst;
    for (; o > .4; o -= .04) {
      satirlar = [];
      var x = double.infinity;
      for (final p in sirali) {
        final g = paraBoy(p.deger).width * o + 6;
        if (x + g - 6 > alan.width) {
          satirlar.add([]);
          x = 0;
        }
        satirlar.last.add(p);
        x += g;
      }
      final h = satirlar.fold(0.0, (t, s) => t + paraBoy(s.first.deger).height * o + 7) - 7;
      if (h <= alan.height) break;
    }
    final h = satirlar.fold(0.0, (t, s) => t + paraBoy(s.first.deger).height * o + 7) - 7;
    var y = alan.center.dy - h / 2;
    for (final s in satirlar) {
      final sh = paraBoy(s.first.deger).height * o, g = s.fold(0.0, (t, p) => t + paraBoy(p.deger).width * o + 6) - 6;
      var x = alan.center.dx - g / 2;
      for (final p in s) {
        final pg = paraBoy(p.deger).width * o;
        if (p.parmak == null) {
          final h = Offset(x + pg / 2, y + sh / 2);
          p.olcek.h = o;
          p.p.hedef = h;
          if (aninda) {
            p.p.otur(h);
            p.olcek.otur(o);
          }
        } else {
          p.olcek.h = o;
        }
        x += pg + 6;
      }
      y += sh + 7;
    }
  }

  // ---- Hareket adımı ----

  bool _durgun() => _zerre.bos && _tus <= 0 && _yolda.isEmpty && _konan.every((p) => p.durgun) && _yaylar.every((y) => y.durgun) && _goz.every((y) => y.durgun) && _guvercinler.every((g) => g.ucus < 0 && g.gaga.durgun && g.zip.durgun);

  void _adim(double dt) {
    final az = _m.az;
    for (final y in _yaylar) {
      y.adim(dt, az);
    }
    for (final y in _goz) {
      y.adim(dt, az);
    }
    _zerre.adim(dt);
    if (_tus > 0) _tus = max(0, _tus - dt * 2);
    if (!az && _m.t.floor() != _sonTik) {
      _sonTik = _m.t.floor();
      _tik.h += pi / 30;
    }
    for (final g in _guvercinler) {
      g.gaga.adim(dt, az);
      g.zip.adim(dt, az);
      if (g.ucus >= 0) {
        g.ucus += dt / 2.8;
        if (g.ucus >= 1) {
          g.ucus = -1;
          g.zip.v += 3;
        }
      }
    }
    final d = _d;
    if (d == null) return;
    for (final p in _konan) {
      p.adim(dt, az);
      if (p.ucuyor && (p.p.p - p.p.hedef).distance < 5) {
        p
          ..ucuyor = false
          ..ez.v += 5;
        _ortu.v += 24;
      }
    }
    for (final p in _yolda) {
      p.adim(dt, az);
    }
    _yolda.removeWhere((p) {
      final vardi = p.gidiyor && (p.p.p - p.p.hedef).distance < 9;
      if (vardi) {
        final i = _degerler.indexOf(p.deger);
        if (_bitti) {
          _kasaEz.v += 1.2;
        } else {
          _goz[i].v += 3;
        }
      }
      return vardi;
    });
  }

  // ---- Oyun kuralları ----

  void _degisti() {
    _fark = 0;
    _kasaEz.v += 1.6;
    _tus = 1;
    _diz();
    setState(() {});
    const KonanDegisti().dispatch(context);
  }

  bool _koy(_Para p) {
    if (_bitti) return false;
    if (_konan.length >= _enCokPara) {
      _ortu.v += 320;
      final no = ++_doluSira;
      setState(() => _dolu = true);
      _m.sonra(2.4, () {
        if (mounted && no == _doluSira) setState(() => _dolu = false);
      });
      return false;
    }
    _konan.add(p);
    p
      ..ucuyor = true
      ..gidiyor = false
      ..p.sertlik(120, 15)
      ..cevir.x = -2 * pi
      ..cevir.h = 0;
    if (_m.az) p.cevir.otur(0);
    p.p.it(Offset(0, _m.az ? 0 : -260));
    Ses.cal(Efekt.para, ses: .6);
    _degisti();
    return true;
  }

  void _dondur(_Para p) {
    p
      ..gidiyor = true
      ..parmak = null
      ..p.sertlik(140, 17)
      ..p.hedef = _gozM(p.deger)
      ..olcek.h = _cuzdanOlcek;
    if (!_yolda.contains(p)) _yolda.add(p);
  }

  /// Cüzdandaki paraya dokununca
  void _ekle(int deger) {
    if (_bitti) return;
    _m.uyandir();
    _goz[_degerler.indexOf(deger)].v -= 4;
    _koy(_Para(deger, _gozM(deger), _cuzdanOlcek));
  }

  /// Tezgâhtaki paraya dokununca cüzdana döner
  void _geriAl(_Para p) {
    if (_bitti || !_konan.remove(p)) return;
    _m.uyandir();
    if (!_m.az) p.cevir.v += 16;
    Ses.cal(Efekt.hop, ses: .4);
    _dondur(p);
    _dolu = false;
    _degisti();
  }

  void _tamam() {
    if (_bitti) return;
    _m.uyandir();
    if (_konan.isEmpty) {
      // Boş tezgâh bir deneme sayılmaz: paralar zıplayıp kendini gösterir
      for (var i = 0; i < _goz.length; i++) {
        _m.sonra(i * .06, () => _goz[i].v += 5);
      }
      _ortu.v += 260;
      return;
    }
    final dogru = _toplam == _fiyat;
    if (dogru) {
      _kutla();
    } else {
      // Kasa başını "olmadı" der gibi sallar
      _kasaAci.v += 2.6;
      final no = ++_yanlisSira;
      setState(() {
        _fark = (_fiyat - _toplam).sign;
        _ruh = Ruh.dusunuyor;
      });
      _m.sonra(3, () {
        if (mounted && no == _yanlisSira && !_bitti) {
          setState(() {
            _fark = 0;
            _ruh = Ruh.bosta;
          });
        }
      });
    }
    widget.onYanit(dogru);
  }

  /// Kesenin müşterinin yanında konduğu yer
  double get _keseYeri => _d!.musteri.center.dx + _d!.musteriG * .5 + _d!.urunB * .3;

  void _kutla() {
    final d = _d!;
    _bitti = true;
    _dolu = false;
    _fark = 0;
    setState(() => _ruh = Ruh.mutlu);
    for (final p in [..._konan, ..._yolda]) {
      p.parmak = null;
    }
    _yolda.removeWhere((p) => !p.gidiyor);
    _diz();
    _cekmece.h = 1;
    _kasaEz.v += 3.5;
    _zil.v += 5;
    _dalga.v += 5;
    _tus = 1;
    Ses.cal(Efekt.para);
    _zerre.sac(d.kasa.center - Offset(0, d.kasa.height * .3), 16, Zerre.yildiz, hiz: d.b.width * .6, boy: 6 * d.b.width / 390, renkler: const [Renk.gunes, Colors.white, Renk.denizAcik], yayilma: pi * 1.2);
    // Paralar sırayla çekmeceye girer
    final ara = min(.07, .55 / _konan.length);
    for (var i = 0; i < _konan.length; i++) {
      final p = _konan[i];
      _m.sonra(.3 + i * ara, () {
        _konan.remove(p);
        p
          ..gidiyor = true
          ..p.sertlik(120, 16)
          ..p.hedef = Offset(d.kasa.center.dx, d.kasa.bottom + d.kasa.height * .12)
          ..olcek.h = .35
          ..cevir.v += _m.az ? 0 : 10;
        _yolda.add(p);
      });
    }
    // Ürün zıplayıp keseye girer, kese müşteriye gider
    _m.sonra(.3, () {
      _urunEz.v += 5;
      _kese.h = 1;
    });
    _m.sonra(.42, () {
      _urunKesede = true;
      _urunZip.v += d.urunB * 14;
      if (_urunTur == 4) _urunDon.h = 2 * pi;
      Ses.cal(Efekt.hop, ses: .5);
    });
    _m.sonra(.95, () {
      _keseX.h = 1;
      _urunEz.v += 4;
    });
    _m.sonra(1.3, () {
      if (mounted) setState(() => _ruh = Ruh.dans);
      _musteriEz.v += 3.5;
      final m = Offset(_keseYeri, d.urun.dy - d.urunB * .75);
      _zerre.sac(m, 12, Zerre.yildiz, hiz: d.b.width * .5, boy: 5 * d.b.width / 390, renkler: const [Renk.gunes, Renk.nar, Colors.white]);
      if (_urunTur < 3) {
        _isirildi = true;
        Ses.cal(Efekt.yut, ses: .6);
        _zerre.sac(m, 10, Zerre.kirinti, hiz: d.b.width * .4, boy: 4 * d.b.width / 390);
      }
    });
    _m.sonra(1.5, () => _gagala(_guvercinler[0], 3));
  }

  // ---- Dokunma ----

  _Para? _bulKonan(Offset o) {
    _Para? en;
    var enU = double.infinity;
    for (final p in _konan) {
      if (p.parmak != null) continue;
      final b = paraBoy(p.deger) * p.olcek.h, r = Rect.fromCenter(center: p.p.hedef, width: max(b.width, 48), height: max(b.height, 44));
      final u = (o - p.p.hedef).distance;
      if (r.contains(o) && u < enU) {
        en = p;
        enU = u;
      }
    }
    return en;
  }

  int _bulGoz(Offset o) => _gozler.indexWhere((r) => r.contains(o));

  void _indi(PointerDownEvent e) {
    if (_bitti) return;
    final o = e.localPosition, k = _bulKonan(o);
    if (k != null) {
      _m.uyandir();
      k
        ..parmak = e.pointer
        ..tutma = k.p.p - o
        ..yol = 0
        ..ez.v += 3
        ..p.sertlik(420, 28);
      return;
    }
    final i = _bulGoz(o);
    if (i < 0) return;
    _m.uyandir();
    _goz[i].v -= 3;
    final d = _degerler[i], p = _Para(d, _gozM(d), _cuzdanOlcek);
    p
      ..parmak = e.pointer
      ..tutma = p.p.p - o
      ..p.sertlik(420, 28);
    _yolda.add(p);
  }

  _Para? _tutulan(int parmak) {
    for (final p in _konan.followedBy(_yolda)) {
      if (p.parmak == parmak) return p;
    }
    return null;
  }

  void _gitti(PointerMoveEvent e) {
    final p = _tutulan(e.pointer);
    if (p == null) return;
    _m.uyandir();
    p.yol += e.delta.distance;
    if (p.yol < 10) return;
    p.p.hedef = e.localPosition + p.tutma;
  }

  void _birakti(PointerEvent e) {
    final p = _tutulan(e.pointer), d = _d!;
    if (p == null) return;
    _m.uyandir();
    p.parmak = null;
    final tap = p.yol < 12, iptal = e is! PointerUpEvent, asagida = e.localPosition.dy > d.cuzdan.top - 2;
    if (_yolda.contains(p)) {
      if (!iptal && !p.gidiyor && (tap || !asagida)) {
        _yolda.remove(p);
        if (_koy(p)) return;
      }
      _dondur(p);
      return;
    }
    if (!_konan.contains(p)) return;
    p.p.sertlik(120, 15);
    if (!iptal && (tap || asagida)) {
      _geriAl(p);
    } else {
      p.ucuyor = true;
      _diz();
    }
  }

  void _kusUcur(int i) {
    final g = _guvercinler[i];
    if (g.ucus >= 0) return;
    _m.uyandir();
    Ses.cal(Efekt.cikcik, ses: .6);
    if (_m.az) {
      g.zip.v += 1;
      g.gaga.h = 1;
      _m.sonra(.3, () => g.gaga.h = 0);
    } else {
      g.ucus = 0;
      final m = _d!.guvercinler[min(i, _d!.guvercinler.length - 1)];
      _zerre.sac(m - Offset(0, _d!.guvercinB * .5), 5, Zerre.un, hiz: 90, boy: 5, renkler: const [Colors.white, Color(0xFFB9C9E6)]);
    }
  }

  void _urunDokun() {
    if (_bitti) return;
    _m.uyandir();
    final d = _d!;
    _urunEz.v += 7;
    _urunZip.v += d.urunB * (_urunTur == 4 ? 12 : 6);
    if (_urunTur == 4) _urunDon.h += pi;
    Ses.cal(Efekt.hop, ses: .5);
    if (_urunTur < 2) {
      // Susam ve kırıntı dökülür, kuşlar yemlenir
      _zerre.sac(d.urun - Offset(0, d.urunB * .4), 9, Zerre.kirinti, hiz: d.b.width * .4, boy: 3.5 * d.b.width / 390, renkler: const [Color(0xFFFFF0C2), Color(0xFFD98B3A)]);
      _m.sonra(.3, () {
        for (final g in _guvercinler) {
          _gagala(g, 4);
        }
      });
    }
  }

  void _dokun(Yay y, double v, Efekt e) {
    _m.uyandir();
    y.v += v;
    Ses.cal(e, ses: .5);
  }

  void _kediDokun() {
    _m.uyandir();
    Ses.cal(Efekt.miyav, ses: .6);
    _bak.h = 1;
    _m.sonra(1.8, () => _bak.h = 0);
  }

  // ---- Kurulum ----

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
        _yerles(k.biggest);
        final d = _d!;
        final urunAd = _urunAdi[_urunTur];
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: DukkanZemin(d, on: false)))),
            Positioned.fill(child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _ArkaCizer(this))))),
            Dokunus(alan: Rect.fromLTWH(0, 0, d.b.width, d.tente), etiket: 'Tente', onTap: () => _dokun(_dalga, 7, Efekt.hop)),
            Dokunus(alan: Rect.fromCircle(center: d.saat, radius: d.saatR), etiket: 'Duvar saati', onTap: () {
              _saat.h += 2 * pi;
              _dokun(_saat, 2, Efekt.dokun);
            }),
            Dokunus(
              alan: Rect.fromCenter(center: d.kedi - Offset(0, d.urunB * .3), width: 48, height: d.urunB * .7),
              anahtar: const ValueKey('kedi'),
              etiket: 'Tezgâhın arkasındaki kedi',
              onTap: _kediDokun,
            ),
            Positioned.fromRect(
              rect: d.musteri,
              child: AnimatedBuilder(
                animation: _m,
                child: RepaintBoundary(child: Karakter(tur: widget.tur, kiyafet: widget.kiyafet, ruh: _ruh, boyut: d.musteriG, onDokun: () => _dokun(_musteriEz, 2, Efekt.dokun))),
                builder: (_, c) => Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.diagonal3Values(1 + _musteriEz.x * .3, 1 - _musteriEz.x * .3, 1),
                  child: c,
                ),
              ),
            ),
            Positioned.fill(child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: DukkanZemin(d, on: true))))),
            Dokunus(alan: Rect.fromCenter(center: d.zil + Offset(0, d.tente * .5 + 14), width: 48, height: 52), anahtar: const ValueKey('zil'), etiket: 'Kapı zili', onTap: () => _dokun(_zil, 7, Efekt.yildiz)),
            Dokunus(
              alan: Rect.fromLTRB(d.etiketX - d.etiketYazi * 2, d.tente, d.etiketX + d.etiketYazi * 2, d.tente + 10 + d.etiketYazi * 1.6),
              etiket: 'Fiyat etiketi, $_fiyat lira',
              onTap: () => _dokun(_etiket, 2.4, Efekt.dokun),
            ),
            Dokunus(
              alan: d.kasa,
              anahtar: const ValueKey('kasa'),
              etiket: 'Yazar kasa, toplam $_toplam lira${_fark == 0 ? '' : (_fark > 0 ? ', az' : ', fazla')}${_ipucuVar && _uygun != null ? ', kalan ${_fiyat - _toplam}' : ''}',
              onTap: () {
                _tus = 1;
                _dokun(_kasaEz, 3, Efekt.dokun);
              },
            ),
            Dokunus(alan: Rect.fromLTWH(d.urun.dx - d.urunB * .5, d.urun.dy - d.urunB, d.urunB, d.urunB), anahtar: const ValueKey('urun'), etiket: 'Ürün: $urunAd', onTap: _urunDokun),
            for (final (i, g) in d.guvercinler.indexed)
              Dokunus(
                alan: Rect.fromLTWH(g.dx - d.guvercinB / 2, g.dy - d.guvercinB, d.guvercinB, d.guvercinB),
                anahtar: ValueKey('guvercin_$i'),
                etiket: 'Güvercin',
                enAz: d.guvercinler.length > 1 ? d.guvercinB : 48,
                onTap: () => _kusUcur(i),
              ),
            Positioned.fromRect(
              rect: d.tamam,
              child: Girisli(gecikme: .3, tetik: _yanlisSira, child: TamamCagrisi(tetik: tamamCagri, child: SizedBox.expand(child: TamamDugmesi(hazir: _konan.isNotEmpty || _bitti, boy: d.tamam.height - 6, onTap: _tamam)))),
            ),
            Positioned.fill(
              child: Listener(
                onPointerDown: _indi,
                onPointerMove: _gitti,
                onPointerUp: _birakti,
                onPointerCancel: _birakti,
                child: RepaintBoundary(child: CustomPaint(painter: _OnCizer(this))),
              ),
            ),
            for (final (i, v) in _degerler.indexed)
              Dokunus(alan: _gozler[i].deflate(2), anahtar: ValueKey('para_$v'), gecirgen: true, etiket: '$v lira, tezgâha koy', onTap: () => _ekle(v)),
            for (final (i, p) in _konan.indexed)
              Dokunus(
                alan: Rect.fromCenter(center: p.p.hedef, width: paraBoy(p.deger).width * p.olcek.h, height: paraBoy(p.deger).height * p.olcek.h),
                enAz: 24,
                anahtar: ValueKey('konan_$i'),
                gecirgen: true,
                etiket: 'Tezgâhta ${p.deger} lira, geri al',
                onTap: () => _geriAl(p),
              ),
          ],
        );
      });

  bool get _ipucuVar => widget.ipucu && !_bitti;
}

/// Müşterinin arkasında yaşayanlar
class _ArkaCizer extends CustomPainter {
  _ArkaCizer(this.s) : super(repaint: s._m);
  final _DukkanSahnesiState s;

  @override
  void paint(Canvas c, Size b) {
    final d = s._d!, t = s._m.ct;
    if (d.pencere case final p?) {
      pencereCiz(c, p, t);
      _kuslar(c, d, t);
    }
    saatCiz(c, d.saat, d.saatR, tik: s._tik.x, cevir: s._saat.x, sarkac: sin(t * pi) * .22, sarkacli: d.saat.dy + d.saatR * 2 < d.kasa.top);
    sakliKediCiz(c, d.kedi, d.urunB * .72, t, s._bak.x);
    tenteCiz(c, b.width, d.tente, t, s._dalga.x);
  }

  void _kuslar(Canvas c, DukkanYer d, double t) => _kusCiz(c, s, d, t);

  @override
  bool shouldRepaint(_ArkaCizer o) => true;
}

void _kusCiz(Canvas c, _DukkanSahnesiState s, DukkanYer d, double t) {
  for (final (i, ev) in d.guvercinler.indexed) {
    final g = s._guvercinler[i], sola = i == 1;
    if (g.ucus < 0) {
      // Kuşların başı kesik kesik oynar
      final bas = (sin(t * 2.3 + i * 2) * 2).roundToDouble() * .5;
      guvercinCiz(c, ev - Offset(0, max(0, g.zip.x) * d.guvercinB * .5), d.guvercinB, gaga: g.gaga.x, ucuyor: false, kanat: 0, bas: bas, sola: sola);
      continue;
    }
    // Sağ üste kaçar, soldan geri süzülür
    final u = g.ucus, w = d.b.width, yon = sola ? -1.0 : 1.0;
    final Offset o;
    if (u < .5) {
      final k = Curves.easeIn.transform(u * 2);
      o = Offset(yon * k * w * 1.05, -sin(k * pi * .5) * d.tezgahY * .5 - sin(u * 2 * pi) * 20);
    } else {
      final k = 1 - Curves.easeOut.transform((u - .5) * 2);
      o = Offset(-yon * k * w * 1.05, -k * d.tezgahY * .4);
    }
    guvercinCiz(c, ev + o, d.guvercinB, gaga: 0, ucuyor: true, kanat: sin(s._m.t * 26), bas: 0, sola: sola);
  }
}

/// Tezgâh üstündekiler: etiket, ürün, kasa, paralar
class _OnCizer extends CustomPainter {
  _OnCizer(this.s) : super(repaint: s._m);
  final _DukkanSahnesiState s;

  static final _boya = Paint();
  static final _halka = Paint()..style = PaintingStyle.stroke;
  static final _golge = Paint()..color = Renk.murekkep.withValues(alpha: .2);

  @override
  bool? hitTest(Offset p) => s._d != null && !s._bitti && (s._bulKonan(p) != null || s._bulGoz(p) >= 0);

  @override
  void paint(Canvas c, Size b) {
    final d = s._d!, t = s._m.ct;
    zilCiz(c, d.zil, max(30, d.tente * .72), s._zil.x * .5 + sin(t * 1.3) * .03);
    etiketCiz(c, Offset(d.etiketX, d.tente * .86), d.etiketYazi, d.tente * .3, s._etiket.x * .6 + sin(t * 1.5) * .035, '${s._fiyat} lira', s._yazi);
    _urun(c, d);
    _kasa(c, d);
    if (d.pencere == null) _kusCiz(c, s, d, t);
    _ortu(c, d);
    _cuzdan(c, d, t);
    for (final p in s._konan) {
      if (!p.ucuyor && p.parmak == null) _para(c, p);
    }
    for (final p in s._konan) {
      if (p.ucuyor && p.parmak == null) _para(c, p);
    }
    for (final p in s._yolda.followedBy(s._konan)) {
      if (p.parmak != null || s._yolda.contains(p)) _para(c, p);
    }
    s._zerre.ciz(c);
    if (s._dolu) _hap(c, d, 'Tezgâh doldu, birini geri al');
  }

  void _urun(Canvas c, DukkanYer d) {
    final b = d.urunB, zip = max(0.0, s._urunZip.x), e = s._urunEz.x * .3, tur = s._urunTur;
    // Kese müşterinin yanına zıplayarak gider: gülen yüzü kapanmasın
    final kx = s._keseX.x, yer = Offset(d.urun.dx + (s._keseYeri - d.urun.dx) * kx, d.urun.dy - sin(kx.clamp(0, 1) * pi) * b * .5 + 4 * kx);
    if (tur < 2) {
      final m = d.urun - Offset(0, b * .02);
      c
        ..drawOval(Rect.fromCenter(center: m + Offset(0, b * .05), width: b * 1.24, height: b * .24), _golge)
        ..drawOval(Rect.fromCenter(center: m + Offset(0, b * .02), width: b * 1.22, height: b * .22), _boya..color = const Color(0xFFD3DFEA))
        ..drawOval(Rect.fromCenter(center: m, width: b * 1.22, height: b * .2), _boya..color = Colors.white);
    } else {
      c.drawOval(Rect.fromCenter(center: d.urun, width: b * .8 * (1 - (zip / b * .5).clamp(0, .6)), height: b * .12), _golge);
    }
    final ko = s._kese.x * .92;
    void yerlestir(double o, double ust) => c
      ..save()
      ..translate(yer.dx, yer.dy - ust)
      ..scale(o * (1 + e), o * (1 - e));
    if (ko > .02) {
      yerlestir(ko, 0);
      keseCiz(c, b, on: false);
      c.restore();
    }
    final kese = s._urunKesede;
    yerlestir(kese ? .8 : 1, zip + (kese ? b * .2 : 0));
    urunCiz(c, tur, b, donus: s._urunDon.x, isirik: s._isirildi && tur < 2);
    c.restore();
    if (ko > .02) {
      yerlestir(ko, 0);
      keseCiz(c, b, on: true);
      c.restore();
    }
  }

  void _kasa(Canvas c, DukkanYer d) {
    final r = d.kasa, e = s._kasaEz.x * .14, top = s._toplam, uyar = s._fark != 0, ipucu = s._ipucuVar, kalan = s._fiyat - top;
    c
      ..drawOval(Rect.fromCenter(center: Offset(r.center.dx, r.bottom), width: r.width * 1.08, height: r.height * .12), _golge)
      ..save()
      ..translate(r.center.dx, r.bottom)
      ..rotate(s._kasaAci.x)
      ..scale(1 + e, 1 - e)
      ..translate(-r.center.dx, -r.bottom);
    kasaCiz(
      c,
      r,
      cekmece: s._cekmece.x.clamp(0, 1.15),
      tus: s._tus,
      ekran: (c) {
        const sari = Color(0xFFFFE27A);
        final fazla = uyar ? s._fark < 0 : kalan < 0;
        if (s._bitti) {
          s._yazi.ciz(c, 'tamam', const Offset(60, 12), 12.5, renk: Renk.dogru);
        } else if (uyar || (ipucu && kalan < 0)) {
          // Yalnız renk değil: ok ve yazı
          final y = s._yazi.al(fazla ? 'fazla' : 'az', 14.5, renk: const Color(0xFFFFB3A6)), bas = 60 - (y.width + 15) / 2, yon = fazla ? 1.0 : -1.0;
          c.drawPath(Path()..addPolygon([Offset(bas, 12 - yon * 4.5), Offset(bas + 11, 12 - yon * 4.5), Offset(bas + 5.5, 12 + yon * 5)], true), _boya..color = const Color(0xFFFF8F7E));
          s._yazi.ciz(c, fazla ? 'fazla' : 'az', Offset(bas + 15 + y.width / 2, 12), 14.5, renk: const Color(0xFFFFB3A6));
        } else if (ipucu) {
          s._yazi.ciz(c, 'kalan: $kalan', const Offset(60, 12), 14.5, renk: Renk.denizAcik);
        } else {
          s._yazi.ciz(c, 'toplam', const Offset(60, 11.5), 12, renk: const Color(0xFFB9AEF5));
        }
        s._yazi.ciz(c, '$top lira', const Offset(60, 28.5), 21, renk: sari);
      },
    );
    c.restore();
  }

  void _ortu(Canvas c, DukkanYer d) {
    if (s._konan.isNotEmpty || s._bitti) return;
    final boy = (d.b.width * .044).clamp(14.0, 28.0), m = d.mat.center + Offset(s._ortu.x, 0);
    // Boşken paranın geleceği yeri gösteren soluk halkalar
    _halka
      ..strokeWidth = 3
      ..color = const Color(0xFFEBC98D);
    final q = d.mat.height * .17;
    for (final x in const [-1.25, 0.0, 1.25]) {
      c.drawCircle(m + Offset(x * q * 2, -boy * .8), q, _halka);
    }
    s._yazi.ciz(c, 'Paraları buraya koy', m + Offset(0, q + boy * .35), boy, renk: const Color(0xFF8A5A2B));
  }

  void _cuzdan(Canvas c, DukkanYer d, double t) {
    final uygun = s._ipucuVar ? s._uygun : null;
    for (final (i, v) in s._degerler.indexed) {
      final g = s._goz[i].x, parlak = v == uygun;
      if (g < .03) continue;
      final m = s._gozM(v) + Offset(0, (1 - g) * 30), salla = parlak ? sin(t * 9) * .07 * (sin(t * 2.2) > 0 ? 1 : 0) : sin(t * 1.4 + i * 1.3) * .018;
      final o = s._cuzdanOlcek * g, b = paraBoy(v) * s._cuzdanOlcek;
      if (parlak) {
        final n = 5 + 2 * sin(t * 5), r = Rect.fromCenter(center: m + Offset(0, 1.5 * o), width: b.width + n * 2, height: b.height + n * 2);
        c.drawRRect(RRect.fromRectXY(r, madeni(v) ? r.width / 2 : 14, madeni(v) ? r.width / 2 : 14), _boya..color = Renk.gunes);
      }
      c
        ..save()
        ..translate(m.dx, m.dy)
        ..rotate(salla)
        ..scale(o);
      // Altta bir tane daha var: cüzdan tükenmez
      c
        ..save()
        ..translate(0, 5)
        ..drawPicture(s._resim[v]!)
        ..restore()
        ..drawPicture(s._resim[v]!)
        ..restore();
    }
  }

  void _para(Canvas c, _Para p) {
    final tutuk = p.parmak != null, o = p.olcek.x * (tutuk ? 1.1 : 1), kay = tutuk || p.ucuyor || p.gidiyor ? 0.0 : s._ortu.x, m = p.p.p + Offset(kay, 0);
    final don = cos(p.cevir.x).abs().clamp(.08, 1.0), e = p.ez.x * .3, b = paraBoy(p.deger) * o;
    if (tutuk || p.ucuyor) {
      final g = Rect.fromCenter(center: m + Offset(3, 12 * o), width: b.width, height: b.height * don);
      c.drawRRect(RRect.fromRectXY(g, madeni(p.deger) ? b.width : 9, madeni(p.deger) ? b.width : 9), _golge);
    }
    c
      ..save()
      ..translate(m.dx, m.dy)
      ..rotate((p.p.hiz.dx * .0006).clamp(-.3, .3))
      ..scale(o * (1 + e), o * don * (1 - e))
      ..drawPicture(s._resim[p.deger]!)
      ..restore();
  }

  void _hap(Canvas c, DukkanYer d, String metin) {
    final boy = (d.b.width * .04).clamp(14.0, 26.0), y = s._yazi.al(metin, boy), m = Offset(d.mat.center.dx, d.mat.top - boy * .7), k = Rect.fromCenter(center: m, width: y.width + boy * 1.5, height: boy * 1.8);
    c
      ..drawRRect(RRect.fromRectXY(k.shift(const Offset(0, 3)), boy, boy), _boya..color = Renk.murekkep)
      ..drawRRect(RRect.fromRectXY(k, boy, boy), _boya..color = Renk.gunes);
    s._yazi.ciz(c, metin, m, boy);
  }

  @override
  bool shouldRepaint(_OnCizer o) => true;
}
