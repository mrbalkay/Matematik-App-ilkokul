import 'package:material_ui/material_ui.dart';

import 'cekirdek/tema.dart';
import 'ekranlar/profiller.dart';

class Uygulama extends StatelessWidget {
  const Uygulama({super.key, this.ilkEkran = const ProfillerEkrani()});
  final Widget ilkEkran;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Matematik Macerası',
        debugShowCheckedModeBanner: false,
        theme: uygulamaTemasi(),
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        // Çok büyük yazı ayarı oyun alanını taşırmasın; büyütme yine de çalışır
        builder: (context, child) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.25, child: child!),
        home: ilkEkran,
      );
}

/// Ekran geçişi: hafif büyüyerek açılır ("hareketi azalt" açıksa yalnızca belirir)
Route<T> gecis<T>(Widget ekran) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, _, _) => ekran,
      transitionsBuilder: (context, a, _, child) {
        final solma = FadeTransition(opacity: CurvedAnimation(parent: a, curve: const Interval(0, .5)), child: child);
        if (hareketAz(context)) return solma;
        return ScaleTransition(scale: Tween(begin: .86, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)), child: solma);
      },
    );
