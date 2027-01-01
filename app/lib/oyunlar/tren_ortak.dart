// Tren ve roket sahnelerinin ortak altyapısı: tek saatli döngü, yaylar, parçacıklar, önbellekli yazı.

import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../cekirdek/tema.dart';
import '../karakterler/efektler.dart';

/// Sönümlü yay: dokunuş ve çarpmaların doğal yankısı. [x] hedefe doğru salınır.
class Yay {
  Yay({this.sertlik = 260, this.sonum = 13, this.x = 0, double? hedef}) : hedef = hedef ?? x;
  final double sertlik, sonum;
  double x, v = 0, hedef;

  void it(double hiz) => v = (v + hiz).clamp(-hiz.abs() * 2.5, hiz.abs() * 2.5);

  void adim(double dt) {
    v += (sertlik * (hedef - x) - sonum * v) * dt;
    x += v * dt;
    if (sakin) {
      x = hedef;
      v = 0;
    }
  }

  bool get sakin => (x - hedef).abs() < .0008 && v.abs() < .008;
}

class Parcacik {
  Parcacik(this.x, this.y, this.vx, this.vy, this.r, this.omur, this.renk, {this.buyume = 0, this.cekim = 0, this.surtunme = 0, this.sekil = ParcacikSekli.daire, this.saydam = 1});
  double x, y, vx, vy, r, yas = 0;
  final double omur, buyume, cekim, surtunme, saydam;
  final Color renk;
  final ParcacikSekli sekil;
}

/// Duman, kıvılcım, toz. Sayı sınırlıdır; en eskisi düşer.
class Parcaciklar {
  Parcaciklar([this.enCok = 130]);
  final int enCok;
  final _liste = <Parcacik>[];
  final _boya = Paint();

  bool get bos => _liste.isEmpty;

  void ekle(Parcacik p) {
    if (_liste.length >= enCok) _liste.removeAt(0);
    _liste.add(p);
  }

  /// Bir noktadan dört yana sıçrayan yıldız ve konfeti
  void sacil(Offset m, double olcek, {int adet = 14, List<Color> renkler = const [Renk.gunes, Color(0xFFFFFFFF), Renk.nar, Renk.yaprak, Renk.denizAcik], int tohum = 3}) {
    final r = Random(tohum);
    for (var i = 0; i < adet; i++) {
      final a = 2 * pi * (i + r.nextDouble()) / adet, h = olcek * (2.2 + 3 * r.nextDouble());
      ekle(Parcacik(m.dx, m.dy, cos(a) * h, sin(a) * h - olcek * 1.4, olcek * (.11 + .09 * r.nextDouble()), .7 + .4 * r.nextDouble(), renkler[i % renkler.length], cekim: olcek * 7, surtunme: 1.2, sekil: i.isEven ? ParcacikSekli.yildiz : ParcacikSekli.daire));
    }
  }

  void adim(double dt) {
    for (final p in _liste) {
      p.yas += dt;
      p
        ..vy += p.cekim * dt
        ..vx -= p.vx * p.surtunme * dt
        ..vy -= p.vy * p.surtunme * dt
        ..x += p.vx * dt
        ..y += p.vy * dt
        ..r += p.buyume * dt;
    }
    _liste.removeWhere((p) => p.yas >= p.omur);
  }

  void ciz(Canvas c) {
    for (final p in _liste) {
      final k = p.yas / p.omur;
      // Belirirken küçük, sönerken ufalan
      final r = p.r * (k < .15 ? .4 + 4 * k : 1) * (1 - pow(k, p.buyume > 0 ? 5 : 2));
      _boya.color = p.buyume > 0 ? p.renk.withValues(alpha: p.saydam) : p.renk.withValues(alpha: p.saydam * (1 - k * k));
      if (p.sekil == ParcacikSekli.daire) {
        c.drawCircle(Offset(p.x, p.y), r, _boya);
      } else {
        c
          ..save()
          ..translate(p.x, p.y)
          ..rotate(p.yas * 5 + p.vx)
          ..scale(r * 1.4);
        c
          ..drawPath(birimYildiz, _boya)
          ..restore();
      }
    }
  }
}

/// Merkezi sıfırda, yarıçapı 1 olan yumuşak köşeli yıldız
final birimYildiz = yildizYolu(Offset.zero, 1, ic: .56);
final _yildizDolgu = Paint()..color = Renk.gunes;
final _yildizKenar = Paint()
  ..color = Renk.gunes
  ..style = PaintingStyle.stroke
  ..strokeWidth = .24
  ..strokeJoin = StrokeJoin.round;
final _yildizParlak = Paint()..color = const Color(0xBFFFFFFF);

/// Onaylı ekrandaki parlak yıldız
void yildizCiz(Canvas c, Offset m, double r, {double aci = 0, double sx = 1, double sy = 1}) {
  if (r <= 0) return;
  c
    ..save()
    ..translate(m.dx, m.dy)
    ..rotate(aci)
    ..scale(r * sx, r * sy);
  c
    ..drawPath(birimYildiz, _yildizDolgu)
    ..drawPath(birimYildiz, _yildizKenar)
    ..translate(-.24, -.24)
    ..rotate(-.66)
    ..drawOval(const Rect.fromLTWH(-.2, -.11, .4, .22), _yildizParlak)
    ..restore();
}

final _boyalar = <Color, Paint>{};

/// Düz dolgu boyası (önbellekli; değiştirilmez)
Paint boya(Color r) => _boyalar[r] ??= Paint()..color = r;

final _cizgiler = <(Color, double), Paint>{};

Paint cizgi(Color r, double k) => _cizgiler[(r, k)] ??= Paint()
  ..color = r
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..strokeWidth = k;

/// Sahne boyunca yaşayan yazı önbelleği. Yazı 40 puntoda bir kez yerleştirilir, çizerken ölçeklenir.
class YaziKalemi {
  static const _punto = 40.0;
  final _hazir = <(String, Color), TextPainter>{};

  TextPainter _al(String s, Color renk) => _hazir[(s, renk)] ??= TextPainter(text: TextSpan(text: s, style: yazi(_punto, renk: renk, satir: 1)), textDirection: TextDirection.ltr)..layout();

  /// [m] noktasına ortalar. [enCok] genişliğini aşarsa önce %12'ye kadar daraltır, sonra küçültür.
  void ciz(Canvas c, String s, Offset m, double boy, Color renk, {double? enCok, double olcek = 1}) {
    final t = _al(s, renk);
    var sy = boy / _punto, sx = sy;
    if (enCok != null && t.width * sx > enCok) {
      sx = enCok / t.width;
      sy = min(sy, sx / .88);
    }
    c
      ..save()
      ..translate(m.dx, m.dy)
      ..scale(sx * olcek, sy * olcek);
    // Baloo2'nin rakamları satır kutusunda yukarıda kalır; göz ortasına indir
    t.paint(c, Offset(-t.width / 2, -t.height / 2 + _punto * .055));
    c.restore();
  }

  double genislik(String s, double boy) => _al(s, Renk.murekkep).width * boy / _punto;

  void birak() {
    for (final t in _hazir.values) {
      t.dispose();
    }
    _hazir.clear();
  }
}

/// Çizerleri tetikleyen bildirici
class Kare extends ChangeNotifier {
  void bildir() => notifyListeners();
}

/// Tek Ticker ile çalışan sahne döngüsü. Zamanlanmış işler de bu saatle yürür: ayrıca Timer yoktur.
mixin SahneDongusu<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  final kare = Kare();
  final kalem = YaziKalemi();
  final _isler = <(double, VoidCallback)>[];
  late final Ticker _ticker = createTicker(_tik);
  Duration _son = Duration.zero;

  /// Sahnenin yaşı (saniye)
  double t = 0;

  /// Kendiliğinden hareketlerin saati: hareket azaltılınca durur
  double bos = 0;
  bool az = false;

  /// Sahnenin bir adımı; dt en çok 1/60
  void adim(double dt);

  /// Hareket azaltılmışken saat yalnızca bu true iken döner
  bool get suruyor;

  void sonra(double sn, VoidCallback is_) {
    _isler.add((t + sn, is_));
    uyandir();
  }

  void uyandir() {
    if (!mounted || _ticker.isActive) return;
    _son = Duration.zero;
    _ticker.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    az = hareketAz(context);
    uyandir();
  }

  void _tik(Duration gecen) {
    var dt = ((gecen - _son).inMicroseconds / 1e6).clamp(0.0, 4.0);
    _son = gecen;
    while (dt > 1e-6 && mounted) {
      final a = min(dt, 1 / 60);
      dt -= a;
      t += a;
      if (!az) bos += a;
      for (var i = 0; i < _isler.length;) {
        if (_isler[i].$1 <= t) {
          _isler.removeAt(i).$2();
        } else {
          i++;
        }
      }
      if (!mounted) return;
      adim(a);
    }
    kare.bildir();
    if (az && _isler.isEmpty && !suruyor) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _isler.clear();
    kare.dispose();
    kalem.birak();
    super.dispose();
  }
}

double ara(double a, double b, double t) => a + (b - a) * t;
double oran(double t, double bas, double sure) => ((t - bas) / sure).clamp(0.0, 1.0);

/// Çizim katmanının üstündeki görünmez dokunma alanı
class DokunmaAlani extends StatelessWidget {
  const DokunmaAlani({super.key, required this.alan, required this.etiket, required this.onTap, this.onBas, this.onBirak, this.surukle, this.acik = true, this.ipucu});
  final Rect alan;
  final String etiket;
  final String? ipucu;
  final VoidCallback onTap;
  final VoidCallback? onBas, onBirak;
  final SurukleIsleri? surukle;
  final bool acik;

  @override
  Widget build(BuildContext context) {
    // En küçük dokunma alanı 48
    final r = Rect.fromCenter(center: alan.center, width: max(48, alan.width), height: max(48, alan.height));
    final s = surukle;
    return Positioned.fromRect(
      rect: r,
      child: Semantics(
        button: true,
        enabled: acik,
        label: etiket,
        hint: ipucu,
        onTap: acik ? onTap : null,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: acik && onBas != null ? (_) => onBas!() : null,
          onTapUp: onBirak == null ? null : (_) => onBirak!(),
          onTapCancel: onBirak,
          onTap: acik ? onTap : null,
          onPanStart: acik && s != null ? (d) => s.basla(d.globalPosition) : null,
          onPanUpdate: acik && s != null ? (d) => s.tasi(d.globalPosition) : null,
          onPanEnd: s == null ? null : (_) => s.birak(),
          onPanCancel: s?.birak,
        ),
      ),
    );
  }
}

class SurukleIsleri {
  const SurukleIsleri({required this.basla, required this.tasi, required this.birak});
  final ValueChanged<Offset> basla, tasi;
  final VoidCallback birak;
}
