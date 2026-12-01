import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../features/settings/domain/notification_preferences.dart';
import '../constants/app_colors.dart';
import '../utils/quiet_hours.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

class NotificationIds {
  const NotificationIds._();

  static const int breakfast = 101;
  static const int lunch = 102;
  static const int dinner = 103;
  static const int waterBase = 201;
  static const int waterMax = 208;
  static const int weighIn = 301;
  static const int workout = 302;
  static const int reEngagement = 401;
  static const int quotaAlert = 501;
  static const int testPopup = 599;
}

class NotificationChannels {
  const NotificationChannels._();

  static const String meal = 'meal_reminder_v2';
  static const String water = 'water_reminder_v2';
  static const String weighIn = 'weigh_in_v2';
  static const String workout = 'workout_reminder_v2';
  static const String quotaAlert = 'quota_alert_v2';
  static const String reEngagement = 're_engagement_v2';
  static const String fcmUpdates = 'fcm_updates_v2';
}

typedef InboxRecordCallback = void Function({
  required String title,
  required String body,
  required String route,
  required String source,
  bool showBanner,
});

class NotificationService {
  NotificationService();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  void Function(String route)? _onRouteTap;
  InboxRecordCallback? _onInboxRecord;
  String? _pendingInitialRoute;

  void attachInboxHandler(InboxRecordCallback onInboxRecord) {
    _onInboxRecord = onInboxRecord;
  }

  void recordRemoteOpened({
    required String title,
    required String body,
    String route = '/home',
  }) {
    _onInboxRecord?.call(
      title: title,
      body: body,
      route: route,
      source: 'Push',
      showBanner: false,
    );
  }

  void attachRouteHandler(void Function(String route) onRoute) {
    _onRouteTap = onRoute;
    if (_pendingInitialRoute != null) {
      final route = _pendingInitialRoute!;
      _pendingInitialRoute = null;
      onRoute(route);
    }
  }

  Future<void> initialize({String timezoneName = 'Asia/Jakarta'}) async {
    if (_initialized || kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation(timezoneName));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        handlePayload(response.payload);
      },
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp == true) {
      final payload = launchDetails?.notificationResponse?.payload;
      if (payload != null) {
        _pendingInitialRoute = _routeFromPayload(payload);
      }
    }

    await _ensureHighPriorityAndroidChannels();

    _initialized = true;
  }

  Future<void> _ensureHighPriorityAndroidChannels() async {
    if (kIsWeb || !Platform.isAndroid) return;
    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidImpl == null) return;

    const channels = [
      (NotificationChannels.meal, 'Jadwal Makan'),
      (NotificationChannels.water, 'Pengingat Air'),
      (NotificationChannels.weighIn, 'Timbang Mingguan'),
      (NotificationChannels.workout, 'Pengingat Olahraga'),
      (NotificationChannels.quotaAlert, 'Peringatan Kuota'),
      (NotificationChannels.reEngagement, 'Pengingat Harian'),
      (NotificationChannels.fcmUpdates, 'Ringkasan & Push Server'),
    ];
    for (final (id, name) in channels) {
      await androidImpl.createNotificationChannel(
        AndroidNotificationChannel(
          id,
          name,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );
    }
  }

  Future<AndroidScheduleMode> _androidScheduleMode() async {
    if (kIsWeb || !Platform.isAndroid) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final canExact = await androidImpl?.canScheduleExactNotifications();
    return canExact == true
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    if (!_initialized) await initialize();

    var granted = true;
    if (Platform.isAndroid) {
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final notifOk = await androidImpl?.requestNotificationsPermission();
      await androidImpl?.requestExactAlarmsPermission();
      granted = notifOk ?? true;
    } else if (Platform.isIOS) {
      final iosImpl = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final iosOk = await iosImpl?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      granted = iosOk ?? false;
    }
    return granted;
  }

  Future<void> syncSchedule(
    NotificationPreferences prefs, {
    int remainingWaterMl = 750,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) await initialize();

    await cancelCategoryIds();

    if (prefs.mealReminderOn) {
      await _scheduleDailyTime(
        id: NotificationIds.breakfast,
        hhmm: prefs.breakfastTime,
        channelId: NotificationChannels.meal,
        channelName: 'Jadwal Makan',
        importance: Importance.max,
        title: 'Waktunya sarapan!',
        body: 'Catat menu pagimu agar AI bisa hitung sisa kuotamu.',
        payload: {'route': '/log-food', 'meal': 'BREAKFAST'},
        quietStart: prefs.quietHoursStart,
        quietEnd: prefs.quietHoursEnd,
      );
      await _scheduleDailyTime(
        id: NotificationIds.lunch,
        hhmm: prefs.lunchTime,
        channelId: NotificationChannels.meal,
        channelName: 'Jadwal Makan',
        importance: Importance.max,
        title: 'Waktunya makan siang!',
        body: 'Catat menumu agar AI bisa hitung sisa kuotamu.',
        payload: {'route': '/log-food', 'meal': 'LUNCH'},
        quietStart: prefs.quietHoursStart,
        quietEnd: prefs.quietHoursEnd,
      );
      await _scheduleDailyTime(
        id: NotificationIds.dinner,
        hhmm: prefs.dinnerTime,
        channelId: NotificationChannels.meal,
        channelName: 'Jadwal Makan',
        importance: Importance.max,
        title: 'Waktunya makan malam!',
        body: 'Cek sisa kuota harianmu sebelum makan malam.',
        payload: {'route': '/log-food', 'meal': 'DINNER'},
        quietStart: prefs.quietHoursStart,
        quietEnd: prefs.quietHoursEnd,
      );
    }

    if (prefs.waterReminderOn) {
      final slots = QuietHoursHelper.generateWaterSlots(
        intervalHours: prefs.waterIntervalHours,
        quietStartHhmm: prefs.quietHoursStart,
        quietEndHhmm: prefs.quietHoursEnd,
      );
      final bodyText = remainingWaterMl > 0
          ? 'Targetmu hari ini kurang $remainingWaterMl ml lagi.'
          : 'Tetap jaga hidrasi sepanjang hari.';
      for (var i = 0; i < slots.length; i++) {
        final (hour, minute) = slots[i];
        final hhmm =
            '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
        await _scheduleDailyTime(
          id: NotificationIds.waterBase + i,
          hhmm: hhmm,
          channelId: NotificationChannels.water,
          channelName: 'Pengingat Air',
          importance: Importance.max,
          title: 'Sudah minum air?',
          body: bodyText,
          payload: {'route': '/water'},
          quietStart: prefs.quietHoursStart,
          quietEnd: prefs.quietHoursEnd,
        );
      }
    }

    if (prefs.weighInReminderOn) {
      await _scheduleWeekly(
        id: NotificationIds.weighIn,
        dayOfWeek: prefs.weighInDayOfWeek,
        hour: 7,
        minute: 0,
        channelId: NotificationChannels.weighIn,
        channelName: 'Timbang Mingguan',
        title: 'Saatnya timbang badan',
        body: 'Cek progres berat badan minggu ini!',
        payload: {'route': '/progress/add-weight'},
      );
    }

    if (prefs.workoutReminderOn) {
      await _scheduleWeekly(
        id: NotificationIds.workout,
        dayOfWeek: DateTime.wednesday,
        hour: 17,
        minute: 0,
        channelId: NotificationChannels.workout,
        channelName: 'Pengingat Olahraga',
        title: 'Waktunya bergerak 30 menit',
        body: 'Cek rekomendasi latihan mingguan sesuai aktivitasmu.',
        payload: {'route': '/workouts'},
      );
    }

    if (prefs.reEngagementOn) {
      await resetReEngagement();
    }
  }

  Future<void> resetReEngagement() async {
    if (kIsWeb) return;
    if (!_initialized) await initialize();
    await _plugin.cancel(NotificationIds.reEngagement);
    final scheduled = tz.TZDateTime.now(tz.local)
        .add(const Duration(hours: 24));
    final mode = await _androidScheduleMode();
    await _plugin.zonedSchedule(
      NotificationIds.reEngagement,
      'Belum ada catatan hari ini',
      'Yuk tetap jaga streak dietmu!',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          NotificationChannels.reEngagement,
          'Pengingat Harian',
          importance: Importance.max,
          priority: Priority.max,
          visibility: NotificationVisibility.public,
          ticker: 'yukDiet',
          color: AppColors.primary,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: mode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: jsonEncode({'route': '/log-food'}),
    );
  }

  Future<void> showQuotaAlert(String message) async {
    _onInboxRecord?.call(
      title: 'Kuota hampir habis',
      body: message,
      route: '/home',
      source: 'Kuota',
      showBanner: true,
    );
    if (kIsWeb) return;
    if (!_initialized) await initialize();
    await _plugin.show(
      NotificationIds.quotaAlert,
      'Kuota hampir habis',
      message,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          NotificationChannels.quotaAlert,
          'Peringatan Kuota',
          importance: Importance.max,
          priority: Priority.max,
          visibility: NotificationVisibility.public,
          ticker: 'yukDiet',
          color: AppColors.primary,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: jsonEncode({'route': '/home'}),
    );
  }

  Future<void> showFcmForeground({
    required String title,
    required String body,
    String route = '/home',
  }) async {
    _onInboxRecord?.call(
      title: title,
      body: body,
      route: route,
      source: 'Push',
      showBanner: true,
    );
    if (kIsWeb) return;
    if (!_initialized) await initialize();
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000) + 600,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          NotificationChannels.fcmUpdates,
          'Ringkasan & Push Server',
          importance: Importance.max,
          priority: Priority.max,
          visibility: NotificationVisibility.public,
          ticker: 'yukDiet',
          color: AppColors.primary,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: jsonEncode({'route': route}),
    );
  }

  Future<void> showTestNotification() async {
    const title = 'Pengingat Aktif yukDiet';
    const body = 'Notifikasi pop-up layar utama & kotak masuk aktif.';
    _onInboxRecord?.call(
      title: title,
      body: body,
      route: '/water',
      source: 'Lokal',
      showBanner: true,
    );
    if (kIsWeb) return;
    if (!_initialized) await initialize();
    await _plugin.show(
      NotificationIds.testPopup,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          NotificationChannels.fcmUpdates,
          'Ringkasan & Push Server',
          importance: Importance.max,
          priority: Priority.max,
          visibility: NotificationVisibility.public,
          ticker: 'yukDiet',
          color: AppColors.primary,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: jsonEncode({'route': '/water'}),
    );
  }

  Future<void> cancelAll() async {
    if (kIsWeb) return;
    await _plugin.cancelAll();
  }

  Future<void> cancelCategoryIds() async {
    const fixedIds = [
      NotificationIds.breakfast,
      NotificationIds.lunch,
      NotificationIds.dinner,
      NotificationIds.weighIn,
      NotificationIds.workout,
      NotificationIds.reEngagement,
    ];
    for (final id in fixedIds) {
      await _plugin.cancel(id);
    }
    for (
      var id = NotificationIds.waterBase;
      id <= NotificationIds.waterMax;
      id++
    ) {
      await _plugin.cancel(id);
    }
  }

  void handlePayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    final route = _routeFromPayload(payload);
    if (route != null) {
      if (_onRouteTap != null) {
        _onRouteTap!(route);
      } else {
        _pendingInitialRoute = route;
      }
    }
  }

  String? _routeFromPayload(String payload) {
    try {
      final map = jsonDecode(payload);
      if (map is Map<String, dynamic>) {
        final route = map['route'] as String?;
        final meal = map['meal'] as String?;
        if (route == null || route.isEmpty) return null;
        if (route == '/log-food' && meal != null && meal.isNotEmpty) {
          return '/log-food?meal=$meal';
        }
        return route;
      }
    } catch (_) {}
    return null;
  }

  Future<void> _scheduleDailyTime({
    required int id,
    required String hhmm,
    required String channelId,
    required String channelName,
    required Importance importance,
    required String title,
    required String body,
    required Map<String, String> payload,
    required String quietStart,
    required String quietEnd,
  }) async {
    final mins = QuietHoursHelper.parseMinutes(hhmm);
    if (mins == null) return;
    if (QuietHoursHelper.isWithinQuietHours(
      minuteOfDay: mins,
      startHhmm: quietStart,
      endHhmm: quietEnd,
    )) {
      return;
    }

    final hour = mins ~/ 60;
    final minute = mins % 60;
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final mode = await _androidScheduleMode();
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: importance,
          priority: Priority.max,
          visibility: NotificationVisibility.public,
          ticker: 'yukDiet',
          color: AppColors.primary,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: mode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: jsonEncode(payload),
    );
  }

  Future<void> _scheduleWeekly({
    required int id,
    required int dayOfWeek,
    required int hour,
    required int minute,
    required String channelId,
    required String channelName,
    required String title,
    required String body,
    required Map<String, String> payload,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    while (scheduled.weekday != dayOfWeek || scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final mode = await _androidScheduleMode();
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.max,
          priority: Priority.max,
          visibility: NotificationVisibility.public,
          ticker: 'yukDiet',
          color: AppColors.primary,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: mode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: jsonEncode(payload),
    );
  }
}
