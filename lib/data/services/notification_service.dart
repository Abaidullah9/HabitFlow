import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/habit.dart';

/// Wraps [flutter_local_notifications] for scheduling per-habit daily reminders.
///
/// Free tier: one reminder per habit (the first entry in [Habit.reminderTimes]).
/// Premium tier: all reminder times are honoured.
///
/// Notifications are *daily* repeats, so we just need a wall-clock time —
/// `matchDateTimeComponents: DateTimeComponents.time` handles the recurrence.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    // Timezone DB is required by zonedSchedule.
    tzdata.initializeTimeZones();
    // Best-effort: assume the device's local timezone. The plugin reads the
    // system zone for scheduling, so this is only used to build TZDateTimes.
    try {
      tz.setLocalLocation(tz.local);
    } catch (_) {
      // local is already set; safe to ignore.
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: _onTap,
    );
    _initialized = true;
  }

  /// Asks the OS for permission (Android 13+ POST_NOTIFICATIONS, iOS alert).
  Future<bool> requestPermissions() async {
    await init();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? false;
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return granted ?? false;
    }
    return false;
  }

  /// (Re)schedules all reminders for [habit], respecting the free/premium tier.
  Future<void> syncHabitReminders(Habit habit, {required bool premium}) async {
    await init();
    await cancelHabitReminders(habit.id);

    final times =
        premium ? habit.reminderTimes : habit.reminderTimes.take(1).toList();
    for (final t in times) {
      await _scheduleDaily(
        id: _notifId(habit.id, t),
        title: 'HabitFlow',
        body: 'Time for: ${habit.title}',
        hour: t.hour,
        minute: t.minute,
        payload: habit.id,
      );
    }
  }

  Future<void> cancelHabitReminders(String habitId) async {
    // Cancel every possible derived id for this habit (up to a sane cap).
    for (var i = 0; i < 64; i++) {
      await _plugin.cancel(_notifIdFromIndex(habitId, i));
    }
  }

  Future<void> cancelAll() => _plugin.cancelAll();

  /// Shows an immediate local notification (level-up, streak-freeze used…).
  Future<void> showNow({
    required String title,
    required String body,
    int id = 0,
  }) async {
    await init();
    await _plugin.show(id, title, body, _commonDetails);
  }

  // ── internals ─────────────────────────────────────────────────────────

  Future<void> _scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    String? payload,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      when,
      _commonDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static NotificationDetails get _commonDetails => const NotificationDetails(
        android: AndroidNotificationDetails(
          'habitflow_reminders',
          'Habit reminders',
          channelDescription: 'Daily reminders for your habits.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      );

  /// Stable int id < 2^31 derived from habit id + reminder time.
  int _notifId(String habitId, ReminderTime t) =>
      _notifIdFromIndex(habitId, t.stableId);
  int _notifIdFromIndex(String habitId, int idx) =>
      (habitId.hashCode ^ idx) & 0x7FFFFFFF;

  // Hook for tapping a notification (could deep-link to the habit later).
  void _onTap(NotificationResponse resp) {
    debugPrint('Notification tapped, payload=${resp.payload}');
  }
}
