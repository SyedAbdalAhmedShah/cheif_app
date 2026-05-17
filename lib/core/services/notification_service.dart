import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../constants/app_constants.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  // Morning briefing uses ID 0.
  // Focus reminders use IDs 100–119.
  static const int _focusReminderBaseId = 100;
  static const int _focusReminderMaxCount = 20;

  Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(iOS: iosSettings);
    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    final granted = await ios?.requestPermissions(alert: true, badge: true, sound: true);
    return granted ?? false;
  }

  Future<void> scheduleMorningBriefing(int hour, int minute) async {
    await initialize();

    // Cancel only morning briefing (ID 0), keep focus reminders intact.
    await _plugin.cancel(0);

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const details = NotificationDetails(iOS: iosDetails);

    await _plugin.zonedSchedule(
      0,
      'Good morning. Your plan is ready.',
      'Chief has generated your 5 priorities for today.',
      scheduled,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.kMorningBriefingEnabled, true);

    if (kDebugMode) debugPrint('[Notifications] Morning briefing scheduled for $hour:$minute');
  }

  /// Schedules focus reminder nudges every 20 minutes within the user's declared
  /// deep-work window. Reminders are automatically cancelled once any focus
  /// session is completed (via [cancelFocusReminder]).
  Future<void> scheduleFocusReminder(String focusTimeValue) async {
    await initialize();
    await cancelFocusReminder();

    final (startHour, endHour) = _windowForValue(focusTimeValue);
    if (startHour == endHour) return; // flexible or unknown — skip

    final now = tz.TZDateTime.now(tz.local);
    final windowStart = tz.TZDateTime(tz.local, now.year, now.month, now.day, startHour);
    final windowEnd = tz.TZDateTime(tz.local, now.year, now.month, now.day, endHour);

    // Start from the later of now and window start.
    var next = now.isBefore(windowStart) ? windowStart : now;
    // Round up to the next 20-min slot.
    final minuteSlot = (next.minute ~/ 20 + 1) * 20;
    next = tz.TZDateTime(tz.local, next.year, next.month, next.day, next.hour)
        .add(Duration(minutes: minuteSlot));

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: false,
      presentSound: false,
    );
    const details = NotificationDetails(iOS: iosDetails);

    int count = 0;
    while (next.isBefore(windowEnd) && count < _focusReminderMaxCount) {
      await _plugin.zonedSchedule(
        _focusReminderBaseId + count,
        'Time for a focus session',
        'You haven\'t started a session yet today. Block 25 minutes now.',
        next,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      next = next.add(const Duration(minutes: 20));
      count++;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.kFocusRemindersEnabled, true);

    if (kDebugMode) debugPrint('[Notifications] Scheduled $count focus reminders');
  }

  Future<void> cancelFocusReminder() async {
    await initialize();
    for (int i = 0; i < _focusReminderMaxCount; i++) {
      await _plugin.cancel(_focusReminderBaseId + i);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.kFocusRemindersEnabled, false);
    if (kDebugMode) debugPrint('[Notifications] Focus reminders cancelled');
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.kMorningBriefingEnabled, false);
    await prefs.setBool(AppConstants.kFocusRemindersEnabled, false);
  }

  // Returns (startHour, endHour) for each focus time value.
  (int, int) _windowForValue(String value) {
    switch (value) {
      case 'early_morning':
        return (5, 9);
      case 'mid_morning':
        return (9, 12);
      case 'evening':
        return (18, 22);
      default:
        return (0, 0); // flexible — no automatic reminders
    }
  }
}
