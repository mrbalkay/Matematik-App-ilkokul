import 'package:material_ui/material_ui.dart';

import 'sahne.dart';

class MeyveSahnesi extends Sahne {
  const MeyveSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<MeyveSahnesi> createState() => _MeyveSahnesiState();
}

class _MeyveSahnesiState extends State<MeyveSahnesi> {
  @override
  Widget build(BuildContext context) => const Placeholder();
}
