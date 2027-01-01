import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'cekirdek/tema.dart';
import 'ekranlar/profiller.dart';

class Uygulama extends StatefulWidget {
  const Uygulama({super.key, this.ilkEkran = const ProfillerEkrani()});
  final Widget ilkEkran;

  @override
  State<Uygulama> createState() => _UygulamaState();
}

/// Sistemin geri tuşuna art arda basılınca yalnızca bir ekran kapanır: ekran değişirken gelen ikinci basış yutulur.
class _UygulamaState extends State<Uygulama> with WidgetsBindingObserver {
  late final _izci = _GecisIzci(_kilitle);
  Timer? _kilit;

  // MaterialApp'ten önce eklenir, geri tuşunu ondan önce görür
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _kilit?.cancel();
    super.dispose();
  }

  void _kilitle() {
    _kilit?.cancel();
    _kilit = Timer(const Duration(milliseconds: 600), () {});
  }

  @override
  Future<bool> didPopRoute() async => _kilit?.isActive ?? false;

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
        navigatorObservers: [_izci],
        home: widget.ilkEkran,
      );
}

class _GecisIzci extends NavigatorObserver {
  _GecisIzci(this.degisti);
  final VoidCallback degisti;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) degisti();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => degisti();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => degisti();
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
