// Sayı ya da saat seçenekleri: sahnenin altında duran büyük düğmeler.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';

class SecenekSirasi extends StatefulWidget {
  const SecenekSirasi({super.key, required this.secenekler, required this.cevap, required this.onYanit, this.yaz, required this.boy});
  final List<int> secenekler;
  final int cevap;
  final ValueChanged<bool> onYanit;
  final String Function(int)? yaz;

  /// Düğme yüksekliği
  final double boy;

  @override
  State<SecenekSirasi> createState() => _SecenekSirasiState();
}

class _SecenekSirasiState extends State<SecenekSirasi> with SingleTickerProviderStateMixin {
  late final _sallan = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));
  final _yanlis = <int>{};
  int? _son;
  bool _bitti = false;

  @override
  void dispose() {
    _sallan.dispose();
    super.dispose();
  }

  void _sec(int i) {
    if (_bitti || _yanlis.contains(i)) return;
    final dogru = widget.secenekler[i] == widget.cevap;
    setState(() {
      _son = i;
      dogru ? _bitti = true : _yanlis.add(i);
    });
    if (!dogru && !hareketAz(context)) _sallan.forward(from: 0);
    if (dogru) Ses.cal(Efekt.pat, ses: .6);
    widget.onYanit(dogru);
  }

  @override
  Widget build(BuildContext context) {
    final yaz = widget.yaz ?? (n) => '$n';
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final (i, n) in widget.secenekler.indexed)
          Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: AnimatedBuilder(
                animation: _sallan,
                builder: (_, c) => Transform.translate(offset: Offset(_son == i && !_bitti ? 9 * sin(_sallan.value * 6 * pi) * (1 - _sallan.value) : 0, 0), child: c),
                child: AnimatedScale(
                  scale: _bitti && _son == i ? 1.12 : 1,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.elasticOut,
                  child: AnimatedOpacity(
                    opacity: _yanlis.contains(i) || (_bitti && _son != i) ? .42 : 1,
                    duration: const Duration(milliseconds: 250),
                    child: SizedBox(
                      height: widget.boy,
                      width: 124,
                      child: ZiplayanDugme(
                        key: ValueKey('secenek_$i'),
                        etiket: yaz(n),
                        sesli: false,
                        dolgu: const EdgeInsets.symmetric(horizontal: 6),
                        renk: _bitti && _son == i ? Renk.dogru : (_yanlis.contains(i) ? Renk.yanlis : Colors.white),
                        onTap: () => _sec(i),
                        child: FittedBox(child: Text(yaz(n), style: yazi(widget.boy * .5, satir: 1))),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
