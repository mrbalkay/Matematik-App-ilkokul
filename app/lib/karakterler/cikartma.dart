import 'package:material_ui/material_ui.dart';

/// Çıkartma çizimi. Kimlikler: durum.dart tumCikartmalar. [kazanildi] false: gri silüet.
class Cikartma extends StatelessWidget {
  const Cikartma(this.id, {super.key, this.boyut = 72, this.kazanildi = true});
  final String id;
  final double boyut;
  final bool kazanildi;

  static String ad(String id) => id;

  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: boyut, child: const Placeholder());
}
