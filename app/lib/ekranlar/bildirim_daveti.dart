// İlk turdan sonra: karakter "Seni oyuna çağırayım mı?" diye sorar. İzin ancak ebeveyn kapısından geçince istenir.

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cekirdek/bildirim_plan.dart';
import '../cekirdek/bildirimler.dart';
import '../cekirdek/durum.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import '../karakterler/karakter.dart';
import 'ebeveyn_kapi.dart';

Future<void> bildirimDavetiAc(BuildContext context, Bildirimler b) async {
  b.soruldu();
  final evet = await showDialog<bool>(context: context, barrierColor: Renk.murekkep.withValues(alpha: .6), builder: (_) => const _Davet());
  if (evet != true || !context.mounted) return;
  if (!await ebeveynKapisiAc(context) || !context.mounted) return;
  final oldu = await b.ac();
  if (!context.mounted) return;
  unawaited(showDialog<void>(context: context, barrierColor: Renk.murekkep.withValues(alpha: .6), builder: (_) => _Sonuc(oldu, b)));
}

class _Davet extends StatefulWidget {
  const _Davet();

  @override
  State<_Davet> createState() => _DavetState();
}

class _DavetState extends State<_Davet> {
  @override
  void initState() {
    super.initState();
    Ses.konus('Seni oyuna çağırayım mı? Bir büyüğüne sor.');
  }

  @override
  Widget build(BuildContext context) => _Kart(
        ruh: Ruh.konusuyor,
        baslik: 'Seni oyuna çağırayım mı?',
        metin: 'Gün içinde sana küçük bulmacalar gönderebilirim. Önce bir büyüğüne sor.',
        dugmeler: [
          ZiplayanDugme(key: const ValueKey('davet_evet'), renk: Renk.gunes, altRenk: Renk.gunesKoyu, onTap: () => Navigator.of(context).pop(true), child: _yazi('Büyüğüm yanımda')),
          ZiplayanDugme(key: const ValueKey('davet_hayir'), renk: const Color(0xFFDDF1F6), altRenk: const Color(0xFFA9D3DE), onTap: () => Navigator.of(context).pop(false), child: _yazi('Şimdi değil')),
        ],
      );
}

class _Sonuc extends StatelessWidget {
  const _Sonuc(this.oldu, this.b);
  final bool oldu;
  final Bildirimler b;

  @override
  Widget build(BuildContext context) => _Kart(
        ruh: oldu ? Ruh.mutlu : Ruh.bosta,
        baslik: oldu ? 'Anlaştık!' : 'Sorun değil!',
        metin: oldu
            ? 'Hafta içi ${b.saatler(haftaSonu: false).map(saatYazi).join(', ')} gibi haber veririm. Saatleri ebeveyn bölümünden değiştirebilirsiniz.'
            : 'Telefon izin vermedi. İsterseniz ebeveyn bölümündeki "Oyun hatırlatmaları"ndan açabilirsiniz.',
        dugmeler: [ZiplayanDugme(key: const ValueKey('davet_tamam'), renk: Renk.gunes, altRenk: Renk.gunesKoyu, onTap: () => Navigator.of(context).pop(), child: _yazi('Tamam'))],
      );
}

Widget _yazi(String s) => FittedBox(fit: BoxFit.scaleDown, child: Text(s, style: yazi(21)));

class _Kart extends StatelessWidget {
  const _Kart({required this.ruh, required this.baslik, required this.metin, required this.dugmeler});
  final Ruh ruh;
  final String baslik, metin;
  final List<Widget> dugmeler;

  @override
  Widget build(BuildContext context) {
    final p = context.select<Durum, Profil?>((d) => d.profil);
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Karakter(tur: p?.tur ?? KarakterTuru.kedi, kiyafet: p?.kiyafet ?? Kiyafet.yok, ruh: ruh, boyut: 130)),
              const SizedBox(height: 10),
              Semantics(header: true, child: Text(baslik, textAlign: TextAlign.center, style: yazi(26))),
              const SizedBox(height: 8),
              Text(metin, textAlign: TextAlign.center, style: yazi(18, kalinlik: FontWeight.w600, satir: 1.3)),
              const SizedBox(height: 18),
              for (final (i, d) in dugmeler.indexed) Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 10), child: d),
            ],
          ),
        ),
      ),
    );
  }
}
