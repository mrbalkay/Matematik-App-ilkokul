import 'package:material_ui/material_ui.dart';

import 'sahne.dart';

class RoketSahnesi extends Sahne {
  const RoketSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<RoketSahnesi> createState() => _RoketSahnesiState();
}

class _RoketSahnesiState extends State<RoketSahnesi> {
  @override
  Widget build(BuildContext context) => const Placeholder();
}
