import 'package:material_ui/material_ui.dart';

import 'sahne.dart';

class BalonSahnesi extends Sahne {
  const BalonSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<BalonSahnesi> createState() => _BalonSahnesiState();
}

class _BalonSahnesiState extends State<BalonSahnesi> {
  @override
  Widget build(BuildContext context) => const Placeholder();
}
