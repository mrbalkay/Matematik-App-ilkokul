import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'cekirdek/bildirim_plan.dart';
import 'cekirdek/bildirimler.dart';
import 'cekirdek/durum.dart';
import 'cekirdek/kullanim.dart';
import 'cekirdek/ses.dart';
import 'cekirdek/tema.dart';
import 'ekranlar/bildirim_daveti.dart';
import 'ekranlar/bulmaca.dart';
import 'ekranlar/cikartmalar.dart';
import 'ekranlar/dolap.dart';
import 'ekranlar/ebeveyn.dart';
import 'ekranlar/harita.dart';
import 'ekranlar/odul.dart';
import 'ekranlar/profiller.dart';
import 'ekranlar/profiller_ekle.dart';
import 'ekranlar/sure_doldu.dart';
import 'oyunlar/oyun_ekrani.dart';

class Uygulama extends StatefulWidget {
  const Uygulama({super.key, this.ilkEkran = const ProfillerEkrani()});
  final Widget ilkEkran;

  @override
  State<Uygulama> createState() => _UygulamaState();
}

/// Sistemin geri tuşuna art arda basılınca yalnızca bir ekran kapanır: ekran değişirken gelen ikinci basış yutulur.
class _UygulamaState extends State<Uygulama> with WidgetsBindingObserver {
  late final _izci = _GecisIzci(_kilitle, acildi: _ekranAcildi, donuldu: _ekranaDonuldu, ilk: widget.ilkEkran);
  final _gezgin = GlobalKey<NavigatorState>();
  Timer? _kilit, _davet;
  Bildirimler? _bildirimler;

  // MaterialApp'ten önce eklenir, geri tuşunu ondan önce görür
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bildirimler = context.read<Bildirimler?>()?..dokunulan.addListener(_hatirlatma);
    WidgetsBinding.instance.addPostFrameCallback((_) => _hatirlatma());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bildirimler?.dokunulan.removeListener(_hatirlatma);
    _kilit?.cancel();
    _davet?.cancel();
    Ses.muzik(null);
    super.dispose();
  }

  void _ekranAcildi(Widget? e) {
    final ad = switch (e) { HaritaEkrani() => 'harita', CikartmalarEkrani() => 'cikartmalar', DolapEkrani() => 'dolap', EbeveynEkrani() => 'ebeveyn', _ => null };
    if (ad != null) Kullanim.olay('sayfa', {'ad': ad});
  }

  /// Ödül ekranından haritaya dönünce, sırası geldiyse karakter hatırlatma için izin ister
  void _ekranaDonuldu(Widget? kapanan, Widget? ustteki) {
    _davet?.cancel();
    final b = _bildirimler;
    if (b == null || kapanan is! OdulEkrani || ustteki is! HaritaEkrani || !b.sorulsun) return;
    // Haritada yeni adaya yürüyüş bitsin
    _davet = Timer(const Duration(milliseconds: 2800), () {
      final c = _gezgin.currentContext;
      if (!mounted || c == null || _izci.ustteki is! HaritaEkrani || !b.sorulsun || WidgetsBinding.instance.lifecycleState == AppLifecycleState.paused) return;
      unawaited(bildirimDavetiAc(c, b));
    });
  }

  /// Dokunulan hatırlatmanın yerini açar. Süren oyunu ve ebeveyn bölümünü bölmez; süre dolduysa uyku ekranı gelir.
  void _hatirlatma() {
    final b = _bildirimler, h = b?.dokunulan.value, n = _gezgin.currentState;
    if (b == null || h == null || n == null || !mounted) return;
    final d = context.read<Durum>();
    b.dokunulan.value = null;
    if (d.profiller.isEmpty || !_izci.cocukEkrani) return;
    if (d.profil == null) d.profilSec(d.profiller.first.id);
    Ses.sus();
    n.popUntil((r) => r.isFirst || _ekran(r) is HaritaEkrani);
    if (_izci.ustteki is! HaritaEkrani && widget.ilkEkran is! HaritaEkrani) unawaited(n.push(gecis<void>(const HaritaEkrani())));
    if (d.sureDoldu) {
      unawaited(n.push(gecis<void>(const SureDolduEkrani())));
    } else if (h.hedef == Hedef.bulmaca) {
      unawaited(n.push(gecis<void>(BulmacaEkrani(h))));
    } else if (h.hedef == Hedef.cikartma) {
      unawaited(n.push(gecis<void>(const CikartmalarEkrani())));
    }
  }

  void _kilitle() {
    _kilit?.cancel();
    _kilit = Timer(const Duration(milliseconds: 600), () {});
  }

  @override
  Future<bool> didPopRoute() async => (_kilit?.isActive ?? false) || EbeveynEkrani.geriTusu();

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Matematik Maceram',
        debugShowCheckedModeBanner: false,
        theme: uygulamaTemasi(),
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        // Çok büyük yazı ayarı oyun alanını taşırmasın; büyütme yine de çalışır
        builder: (context, child) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.25, child: child!),
        navigatorKey: _gezgin,
        navigatorObservers: [_izci],
        home: widget.ilkEkran,
      );
}

/// [gecis] ile açılan ekran; pencere ve alt sayfalarda null
Widget? _ekran(Route<dynamic>? r) => r?.settings.arguments is Widget ? r!.settings.arguments! as Widget : null;

class _GecisIzci extends NavigatorObserver {
  _GecisIzci(this.degisti, {required this.acildi, required this.donuldu, required this.ilk});
  final VoidCallback degisti;
  final void Function(Widget? ekran) acildi;
  final void Function(Widget? kapanan, Widget? ustteki) donuldu;
  final Widget ilk;
  final _yigin = <Route<dynamic>>[];

  /// Müzik en üstteki oyun ekranına uyar. Ebeveyn bölümü ve pencereler alttakinin müziğini sürdürür.
  void _muzik() => Ses.muzik(_yigin.reversed
      .map((r) => switch (_ekran(r) ?? (r == _yigin.first ? ilk : null)) {
            ProfillerEkrani() || CocukEkleEkrani() => Parca.acilis,
            HaritaEkrani() || OyunEkrani() || OdulEkrani() || CikartmalarEkrani() || DolapEkrani() || BulmacaEkrani() || SureDolduEkrani() => Parca.oyun,
            _ => null,
          })
      .nonNulls
      .firstOrNull);

  Widget? get ustteki => _ekran(_yigin.lastOrNull);

  /// Yalnızca çocuğun gezindiği ekranlar açık: oyun, ebeveyn bölümü, kapı ve pencereler değil
  bool get cocukEkrani => _yigin.skip(1).every((r) => switch (_ekran(r)) { HaritaEkrani() || CikartmalarEkrani() || DolapEkrani() || OdulEkrani() || SureDolduEkrani() || BulmacaEkrani() => true, _ => false });

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _yigin.add(route);
    _muzik();
    acildi(_ekran(route));
    if (previousRoute != null) degisti();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _yigin.remove(route);
    _muzik();
    donuldu(_ekran(route), _ekran(previousRoute));
    degisti();
    // Pencere kapanınca çocuk aynı ekranda kalır, beklemesi gerekmez
    if (route is PageRoute) navigator?.overlay?.insert(_dokunusKalkani());
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _yigin.remove(route);
    _muzik();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = oldRoute == null ? -1 : _yigin.indexOf(oldRoute);
    if (newRoute != null) i < 0 ? _yigin.add(newRoute) : _yigin[i] = newRoute;
    _muzik();
    acildi(_ekran(newRoute));
    degisti();
  }
}

/// Bir ekran kapanırken kısa süre bütün dokunuşları tutar: geri düğmesine çift dokunuş alttaki ekrana geçmesin
OverlayEntry _dokunusKalkani() {
  late final OverlayEntry giris;
  return giris = OverlayEntry(builder: (_) => _Kalkan(() => giris.remove()));
}

class _Kalkan extends StatefulWidget {
  const _Kalkan(this.bitti);
  final VoidCallback bitti;

  @override
  State<_Kalkan> createState() => _KalkanState();
}

class _KalkanState extends State<_Kalkan> {
  late final Timer _sure;

  @override
  void initState() {
    super.initState();
    _sure = Timer(const Duration(milliseconds: 500), widget.bitti);
  }

  @override
  void dispose() {
    _sure.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const AbsorbPointer(child: SizedBox.expand());
}

/// Ekran geçişi: hafif büyüyerek açılır ("hareketi azalt" açıksa yalnızca belirir)
Route<T> gecis<T>(Widget ekran) => PageRouteBuilder<T>(
      // Geçiş izleyicisi hangi ekranın açıldığını buradan bilir
      settings: RouteSettings(arguments: ekran),
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, _, _) => ekran,
      transitionsBuilder: (context, a, _, child) {
        final solma = FadeTransition(opacity: CurvedAnimation(parent: a, curve: const Interval(0, .5)), child: child);
        if (hareketAz(context)) return solma;
        return ScaleTransition(scale: Tween(begin: .86, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)), child: solma);
      },
    );
