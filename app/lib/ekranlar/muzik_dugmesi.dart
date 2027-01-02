// Her ekranda duran müzik düğmesi. Yalnızca müziği susturur: yönergeler ve efektler duyulmaya devam eder.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/tema.dart';

class MuzikDugmesi extends StatelessWidget {
  const MuzikDugmesi({super.key});

  @override
  Widget build(BuildContext context) {
    final (ses, acik) = context.select<Durum, (bool, bool)>((d) => (d.sesAcik, d.muzikAcik));
    // Ebeveyn bütün sesleri kapattıysa çocuğun açacağı bir şey yoktur
    if (!ses) return const SizedBox.square(dimension: 48);
    return ZiplayanDugme(
      key: const ValueKey('muzik'),
      etiket: acik ? 'Müziği kapat' : 'Müziği aç',
      renk: acik ? Colors.white : const Color(0xFFDDE5EE),
      altRenk: const Color(0xFFB9CBDD),
      kalinlik: 4,
      dolgu: EdgeInsets.zero,
      onTap: () => context.read<Durum>().muzikAyarla(!acik),
      child: Icon(acik ? Icons.music_note_rounded : Icons.music_off_rounded, size: 28, color: acik ? Renk.murekkep : const Color(0xFF5B6886)),
    );
  }
}
