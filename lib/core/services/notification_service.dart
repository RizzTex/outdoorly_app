import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Local notifications for rental return reminders.
///
/// Uses `AndroidInitializationSettings('@mipmap/ic_launcher')` exactly as the
/// blueprint requires. Every public method is safe to call even if [init]
/// failed (plugin missing / permission denied) — it simply becomes a no-op.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const String channelId = 'outdoorly_returns';
  static const String channelName = 'Pengingat Pengembalian';
  static const String channelDescription =
      'Notifikasi pengingat pengembalian alat outdoor';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool get isInitialized => _initialized;

  Future<void> init() async {
    try {
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const DarwinInitializationSettings darwinSettings =
          DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const InitializationSettings settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );

      // flutter_local_notifications v23 uses a named `settings` parameter.
      final bool? ok = await _plugin.initialize(settings: settings);

      tzdata.initializeTimeZones();

      _initialized = ok ?? true;
    } catch (e) {
      _initialized = false;
      debugPrint('NotificationService.init failed: $e');
    }
  }

  /// Requests Android 13+ POST_NOTIFICATIONS permission (no-op below API 33).
  Future<bool> requestPermission() async {
    if (!_initialized) return false;
    try {
      final AndroidFlutterLocalNotificationsPlugin? android =
          _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final bool? granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (e) {
      debugPrint('NotificationService.requestPermission failed: $e');
      return false;
    }
  }

  /// Schedule a reminder at 08:00 local time on [dueDate].
  /// Uses an inexact alarm (no SCHEDULE_EXACT_ALARM permission needed).
  Future<void> scheduleReminder({
    required int id,
    required String title,
    required DateTime dueDate,
  }) async {
    if (!_initialized) return;
    try {
      final DateTime when =
          DateTime(dueDate.year, dueDate.month, dueDate.day, 8);
      if (!when.isAfter(DateTime.now())) return;

      // `TZDateTime.from` keeps the absolute instant while using UTC as zone,
      // avoiding the need for a separate local-timezone plugin.
      final tz.TZDateTime scheduled = tz.TZDateTime.from(when, tz.UTC);

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: 'Waktunya mengembalikan alat outdoor. Cek kondisi sebelum kembali.',
        scheduledDate: scheduled,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('NotificationService.scheduleReminder failed: $e');
    }
  }

  Future<void> cancelReminder(int id) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('NotificationService.cancelReminder failed: $e');
    }
  }

  /// Immediate notification (used for "tool returned" confirmations).
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized) return;
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
      );
    } catch (e) {
      debugPrint('NotificationService.showNow failed: $e');
    }
  }
}
