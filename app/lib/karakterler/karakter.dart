// Hareketli, dokunulabilir karakterler.

import 'package:material_ui/material_ui.dart';

enum KarakterTuru {
  kedi('Mırnav'),
  kopek('Karabaş'),
  tavsan('Pamuk'),
  penguen('Paytak');

  const KarakterTuru(this.ad);
  final String ad;
}

/// Karakterin o anki hâli
enum Ruh { bosta, mutlu, dusunuyor, konusuyor, uykulu, dans }

enum Kiyafet {
  yok('Sade', 0),
  atki('Atkı', 0),
  kasif('Kâşif', 20),
  konduktor('Kondüktör', 30),
  asci('Aşçı', 40),
  astronot('Astronot', 60),
  kral('Taç', 80);

  const Kiyafet(this.ad, this.fiyat);
  final String ad;
  final int fiyat;
}

/// [boyut] genişliktir; yükseklik boyut * 1.15.
class Karakter extends StatefulWidget {
  const Karakter({super.key, this.tur = KarakterTuru.kedi, this.ruh = Ruh.bosta, this.kiyafet = Kiyafet.yok, this.boyut = 120, this.dokunulur = true, this.onDokun});

  final KarakterTuru tur;
  final Ruh ruh;
  final Kiyafet kiyafet;
  final double boyut;

  /// false: dokunma algılamaz (düğme içindeyken)
  final bool dokunulur;
  final VoidCallback? onDokun;

  @override
  State<Karakter> createState() => _KarakterState();
}

class _KarakterState extends State<Karakter> {
  @override
  Widget build(BuildContext context) => SizedBox(width: widget.boyut, height: widget.boyut * 1.15, child: const Placeholder());
}
