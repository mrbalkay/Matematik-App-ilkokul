// Telefonun bildirim sistemi. Yalnızca yerel hatırlatma kurulur: anlık bildirim sunucusu ve Firebase yoktur.

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/timezone.dart' as tz;

import 'bildirim_plan.dart';

/// Testlerde sahtesi verilir
abstract class BildirimKatmani {
  bool get destekli;

  /// Uygulama bir bildirime dokunularak açıldıysa yükünü döndürür. Açıkken dokunulanlar [dokunuldu] ile gelir.
  Future<String?> hazirla(ValueChanged<String> dokunuldu);
  Future<bool> izinli();

  /// Sistemin izin penceresini açar. Kullanıcı daha önce reddettiyse pencere çıkmaz, false döner.
  Future<bool> izinIste();
  Future<void> ayarlariAc();

  /// "Europe/Istanbul"
  Future<String> saatDilimi();
  Future<Set<int>> bekleyenler();
  Future<void> kur(PlanliBildirim b, tz.TZDateTime zaman);
  Future<void> iptal(int id);

  /// Bildirim çubuğunda duranları kaldırır; bekleyenlere dokunmaz
  Future<void> gosterilenleriTemizle();
}

class TelefonBildirimleri implements BildirimKatmani {
  final _p = FlutterLocalNotificationsPlugin();

  static const _ayrinti = NotificationDetails(
    android: AndroidNotificationDetails(
      'hatirlatma',
      'Oyun hatırlatmaları',
      channelDescription: 'Gün içinde oyuna davet ve mini bulmacalar. Saatleri ebeveyn bölümünden ayarlanır.',
      icon: 'ic_bildirim',
      color: Color(0xFFF2503B),
      category: AndroidNotificationCategory.reminder,
      channelShowBadge: false,
      styleInformation: BigTextStyleInformation(''),
    ),
    iOS: DarwinNotificationDetails(presentBadge: false, threadIdentifier: 'hatirlatma'),
  );

  @override
  bool get destekli => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  AndroidFlutterLocalNotificationsPlugin? get _android => _p.resolvePlatformSpecificImplementation();
  IOSFlutterLocalNotificationsPlugin? get _ios => _p.resolvePlatformSpecificImplementation();

  @override
  Future<String?> hazirla(ValueChanged<String> dokunuldu) async {
    await _p.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_bildirim'),
        // İzin açılışta istenmez; ebeveyn kapısından geçilince sorulur
        iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
      ),
      onDidReceiveNotificationResponse: (y) {
        if (y.payload case final s? when s.isNotEmpty) dokunuldu(s);
      },
    );
    final a = await _p.getNotificationAppLaunchDetails();
    return a?.didNotificationLaunchApp ?? false ? a!.notificationResponse?.payload : null;
  }

  @override
  Future<bool> izinli() async => await _android?.areNotificationsEnabled() ?? (await _ios?.checkPermissions())?.isEnabled ?? false;

  @override
  Future<bool> izinIste() async => await _android?.requestNotificationsPermission() ?? await _ios?.requestPermissions(alert: true, sound: true) ?? false;

  @override
  Future<void> ayarlariAc() => _p.openAppNotificationSettings();

  @override
  Future<String> saatDilimi() async => (await FlutterTimezone.getLocalTimezone()).identifier;

  @override
  Future<Set<int>> bekleyenler() async => {for (final b in await _p.pendingNotificationRequests()) b.id};

  @override
  Future<void> kur(PlanliBildirim b, tz.TZDateTime zaman) => _p.zonedSchedule(
        id: b.id,
        title: b.baslik,
        body: b.metin,
        payload: b.yuk,
        scheduledDate: zaman,
        notificationDetails: _ayrinti,
        // Tam zamanlı alarm izni istenmez; birkaç dakika gecikebilir
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );

  @override
  Future<void> iptal(int id) => _p.cancel(id: id);

  @override
  Future<void> gosterilenleriTemizle() async {
    for (final b in await _p.getActiveNotifications()) {
      if (b.id case final id?) await _p.cancel(id: id);
    }
  }
}
