// Renkler, yazı biçimleri ve ortak düğmeler. Onaylanan ekranlardaki palet.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'ses.dart';

abstract final class Renk {
  static const murekkep = Color(0xFF1C2B5A);
  static const deniz = Color(0xFF17A9C4);
  static const denizAcik = Color(0xFF7FDCEB);
  static const gunes = Color(0xFFFFC928);
  static const gunesKoyu = Color(0xFFD99A00);
  static const nar = Color(0xFFF2503B);
  static const narKoyu = Color(0xFFC93A27);
  static const yaprak = Color(0xFF35B05A);
  static const yaprakKoyu = Color(0xFF268645);
  static const gece = Color(0xFF5A48C8);
  static const geceKoyu = Color(0xFF2D2380);
  static const turuncu = Color(0xFFF08A2C);
  static const golge = Color(0xFFD9E6F2);
  static const dogru = Color(0xFF8BE0A0);
  static const yanlis = Color(0xFFFFD0C7);
}

ThemeData uygulamaTemasi() => ThemeData(
      useMaterial3: true,
      fontFamily: 'Baloo2',
      colorScheme: ColorScheme.fromSeed(seedColor: Renk.deniz, brightness: Brightness.light),
      scaffoldBackgroundColor: const Color(0xFFD9EEF4),
      textTheme: const TextTheme().apply(bodyColor: Renk.murekkep, displayColor: Renk.murekkep),
    );

/// Uygulamanın yazı biçimi: [boy] punto, varsayılan kalınlık 800
TextStyle yazi(double boy, {FontWeight kalinlik = FontWeight.w800, Color renk = Renk.murekkep, double satir = 1.12}) =>
    TextStyle(fontFamily: 'Baloo2', fontSize: boy, fontWeight: kalinlik, color: renk, height: satir);

/// Cihazda "hareketi azalt" açık mı? Açıksa sürekli (kendiliğinden) hareketler çalıştırılmaz.
/// Android bunu disableAnimations, iOS reduceMotion ile bildirir.
bool hareketAz(BuildContext context) => MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context);

/// Basınca ezilip zıplayan, altı kalın çocuk düğmesi. En küçük dokunma yüksekliği 48.
class ZiplayanDugme extends StatefulWidget {
  const ZiplayanDugme({
    super.key,
    required this.child,
    required this.onTap,
    this.renk = Colors.white,
    this.altRenk,
    this.yaricap = 28,
    this.dolgu = const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    this.kalinlik = 6,
    this.etiket,
    this.sesli = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color renk;
  final Color? altRenk;
  final double yaricap;
  final EdgeInsets dolgu;
  final double kalinlik;

  /// Ekran okuyucu etiketi (yalnızca simge içeren düğmelerde zorunlu)
  final String? etiket;
  final bool sesli;

  @override
  State<ZiplayanDugme> createState() => _ZiplayanDugmeState();
}

class _ZiplayanDugmeState extends State<ZiplayanDugme> {
  bool _basili = false;

  void _bas(bool v) {
    if (mounted && _basili != v) setState(() => _basili = v);
  }

  @override
  Widget build(BuildContext context) {
    final acik = widget.onTap != null;
    final alt = widget.altRenk ?? Color.lerp(widget.renk, Renk.murekkep, .25)!;
    return Semantics(
      button: true,
      enabled: acik,
      label: widget.etiket,
      excludeSemantics: widget.etiket != null,
      onTap: widget.etiket != null ? widget.onTap : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: acik ? (_) => _bas(true) : null,
        onTapCancel: () => _bas(false),
        onTapUp: (_) => _bas(false),
        onTap: acik
            ? () {
                HapticFeedback.lightImpact();
                if (widget.sesli) Ses.cal(Efekt.dokun);
                widget.onTap!();
              }
            : null,
        child: AnimatedScale(
          scale: _basili ? .95 : 1,
          duration: const Duration(milliseconds: 220),
          curve: _basili ? Curves.easeOut : Curves.elasticOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            margin: EdgeInsets.only(top: _basili ? widget.kalinlik * .7 : 0, bottom: _basili ? widget.kalinlik * .3 : widget.kalinlik),
            padding: widget.dolgu,
            decoration: BoxDecoration(
              color: widget.renk,
              borderRadius: BorderRadius.circular(widget.yaricap),
              boxShadow: [BoxShadow(color: alt, offset: Offset(0, _basili ? widget.kalinlik * .3 : widget.kalinlik))],
            ),
            child: Center(widthFactor: 1, heightFactor: 1, child: widget.child),
          ),
        ),
      ),
    );
  }
}
