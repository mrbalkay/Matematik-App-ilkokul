import 'package:material_ui/material_ui.dart';

import 'sahne.dart';

class DukkanSahnesi extends Sahne {
  const DukkanSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<DukkanSahnesi> createState() => _DukkanSahnesiState();
}

class _DukkanSahnesiState extends State<DukkanSahnesi> {
  @override
  Widget build(BuildContext context) => const Placeholder();
}
