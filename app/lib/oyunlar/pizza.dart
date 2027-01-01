import 'package:material_ui/material_ui.dart';

import 'sahne.dart';

class PizzaSahnesi extends Sahne {
  const PizzaSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<PizzaSahnesi> createState() => _PizzaSahnesiState();
}

class _PizzaSahnesiState extends State<PizzaSahnesi> {
  @override
  Widget build(BuildContext context) => const Placeholder();
}
