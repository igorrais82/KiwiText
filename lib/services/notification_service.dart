import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/models.dart';

/// Настоящие системные уведомления для напоминаний.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initAttempted = false;
  bool _ready = false;
  bool _permissionAsked = false;

  Future<void> init() async {
    if (_initAttempted) return;
    _initAttempted = true;
    try {
      tzdata.initializeTimeZones();
      try {
        final zone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(zone.identifier));
      } catch (_) {
        // Если зона недоступна, останется UTC — уведомление всё равно покажется.
      }
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_kiwi'),
        web: WebInitializationSettings(),
      );
      await _plugin.initialize(settings: settings);
      _ready = true;
      await _createChannels();
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> _createChannels() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;
    try {
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          'kiwi_reminders',
          'Напоминания KiwiText',
          description: 'Обычные напоминания со звуком уведомления',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          'kiwi_alarm',
          'Будильники KiwiText',
          description: 'Громкие будильники, которые будят экраном',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );
    } catch (_) {
      // Каналы могли уже существовать с другими настройками.
    }
  }

  Future<bool> ensurePermissions() async {
    await init();
    if (!_ready) return false;
    try {
      if (kIsWeb) {
        final web = _plugin
            .resolvePlatformSpecificImplementation<
              WebFlutterLocalNotificationsPlugin
            >();
        return await web?.requestNotificationsPermission() ?? false;
      }
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return true;
      final notifications =
          await android.requestNotificationsPermission() ?? true;
      _permissionAsked = true;
      return notifications;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestExactPermissions() async {
    await init();
    if (!_ready || kIsWeb) return;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.requestExactAlarmsPermission();
      await android?.requestFullScreenIntentPermission();
    } catch (_) {
      // На старых Android этих разрешений нет.
    }
  }

  Future<void> syncAll(List<Reminder> reminders) async {
    await init();
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
    for (final reminder in reminders) {
      if (reminder.done) continue;
      await _schedule(reminder);
    }
  }

  Future<void> schedule(Reminder reminder) async {
    await init();
    if (!_ready) return;
    if (!_permissionAsked) {
      await ensurePermissions();
    }
    await _schedule(reminder);
  }

  Future<void> _schedule(Reminder reminder) async {
    try {
      await _plugin.cancel(id: _idFor(reminder.id));
    } catch (_) {}
    if (reminder.done) return;
    final nextDate = _nextDate(reminder);
    if (nextDate == null) return;

    final alarm = reminder.mode == ReminderMode.alarm;
    final when = tz.TZDateTime.from(nextDate, tz.local);
    final match = switch (reminder.repeat) {
      ReminderRepeat.once => null,
      ReminderRepeat.daily => DateTimeComponents.time,
      ReminderRepeat.weekly => DateTimeComponents.dayOfWeekAndTime,
      ReminderRepeat.monthly => DateTimeComponents.dayOfMonthAndTime,
      ReminderRepeat.yearly => DateTimeComponents.dateAndTime,
    };
    final title = reminder.title.trim().isEmpty
        ? (alarm ? 'Будильник KiwiText' : 'Напоминание KiwiText')
        : reminder.title.trim();
    final body = reminder.description.trim().isEmpty
        ? (alarm ? 'Пора вставать!' : 'Самое время вспомнить о важном.')
        : reminder.description.trim();
    final android = AndroidNotificationDetails(
      alarm ? 'kiwi_alarm' : 'kiwi_reminders',
      alarm ? 'Будильники KiwiText' : 'Напоминания KiwiText',
      channelDescription: alarm
          ? 'Громкие будильники, которые будят экраном'
          : 'Обычные напоминания со звуком уведомления',
      importance: alarm ? Importance.max : Importance.high,
      priority: alarm ? Priority.max : Priority.high,
      playSound: true,
      enableVibration: true,
      fullScreenIntent: alarm,
      category: alarm
          ? AndroidNotificationCategory.alarm
          : AndroidNotificationCategory.reminder,
      audioAttributesUsage: alarm
          ? AudioAttributesUsage.alarm
          : AudioAttributesUsage.notification,
      visibility: NotificationVisibility.public,
      color: Color(reminder.color),
      ticker: title,
      styleInformation: BigTextStyleInformation(body, contentTitle: title),
      onlyAlertOnce: false,
      autoCancel: true,
    );
    final details = NotificationDetails(android: android);
    final mode = await _bestScheduleMode();
    try {
      await _plugin.zonedSchedule(
        id: _idFor(reminder.id),
        title: title,
        body: body,
        scheduledDate: when,
        notificationDetails: details,
        androidScheduleMode: mode,
        matchDateTimeComponents: match,
        payload: 'reminder:${reminder.id}',
      );
    } catch (_) {
      // Если точное время недоступно, ставим неточное — лучше, чем ничего.
      try {
        await _plugin.zonedSchedule(
          id: _idFor(reminder.id),
          title: title,
          body: body,
          scheduledDate: when,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: match,
          payload: 'reminder:${reminder.id}',
        );
      } catch (_) {}
    }
  }

  DateTime? _nextDate(Reminder reminder) {
    final now = DateTime.now();
    var date = reminder.dateTime;
    if (reminder.repeat == ReminderRepeat.once) {
      return date.isAfter(now) ? date : null;
    }
    var guard = 0;
    while (!date.isAfter(now) && guard < 5000) {
      guard++;
      date = switch (reminder.repeat) {
        ReminderRepeat.daily => date.add(const Duration(days: 1)),
        ReminderRepeat.weekly => date.add(const Duration(days: 7)),
        ReminderRepeat.monthly => _addMonth(date),
        ReminderRepeat.yearly => DateTime(
          date.year + 1,
          date.month,
          date.day,
          date.hour,
          date.minute,
        ),
        ReminderRepeat.once => date,
      };
    }
    return date.isAfter(now) ? date : null;
  }

  DateTime _addMonth(DateTime date) {
    final firstOfNext = DateTime(date.year, date.month + 1, 1);
    final lastDay = DateTime(firstOfNext.year, firstOfNext.month + 1, 0).day;
    return DateTime(
      firstOfNext.year,
      firstOfNext.month,
      math.min(date.day, lastDay),
      date.hour,
      date.minute,
    );
  }

  Future<AndroidScheduleMode> _bestScheduleMode() async {
    if (kIsWeb) return AndroidScheduleMode.inexactAllowWhileIdle;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final exact = await android?.canScheduleExactNotifications();
      return exact == false
          ? AndroidScheduleMode.inexactAllowWhileIdle
          : AndroidScheduleMode.exactAllowWhileIdle;
    } catch (_) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
  }

  Future<void> cancel(Reminder reminder) async {
    await init();
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _idFor(reminder.id));
    } catch (_) {}
  }

  Future<void> cancelAll() async {
    await init();
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }

  /// Немедленное уведомление для проверки разрешений.
  Future<void> showTest() async {
    await init();
    if (!_ready) return;
    await ensurePermissions();
    try {
      await _plugin.show(
        id: 770077,
        title: 'KiwiText на связи',
        body: 'Уведомления работают. Напоминания придут вовремя.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'kiwi_reminders',
            'Напоминания KiwiText',
            importance: Importance.high,
            priority: Priority.high,
            playSound: true,
          ),
        ),
      );
    } catch (_) {}
  }

  /// Стабильный 31-битный id для системы уведомлений.
  int _idFor(String id) {
    var hash = 0x811c9dc5;
    for (final code in id.codeUnits) {
      hash ^= code;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}
