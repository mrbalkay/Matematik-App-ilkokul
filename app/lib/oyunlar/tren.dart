import 'package:material_ui/material_ui.dart';

import 'sahne.dart';

class TrenSahnesi extends Sahne {
  const TrenSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<TrenSahnesi> createState() => _TrenSahnesiState();
}

class _TrenSahnesiState extends State<TrenSahnesi> {
  @override
  Widget build(BuildContext context) => const Placeholder();
}
