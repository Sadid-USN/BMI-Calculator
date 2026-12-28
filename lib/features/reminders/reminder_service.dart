import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as regions;
import 'package:timezone/timezone.dart' as tz;

import '../dashboard/dashboard_cubit.dart';

enum Reminder {
  weight('Записать вес', 8, Icons.monitor_weight_outlined),
  water('Вода', 11, Icons.water_drop_outlined),
  meal('Записать питание', 13, Icons.restaurant),
  walk('Активность', 18, Icons.directions_walk);

  const Reminder(this.label, this.hour, this.icon);
  final String label;
  final int hour;
  final IconData icon;
  String get key => 'reminder.$name';
  int get id => 100 + index;
}

class ReminderSchedule {
  const ReminderSchedule(this.times, {this.weekday = 0});
  final List<int> times;
  // Zero means daily. Other values follow DateTime.weekday.
  final int weekday;
  static const maxTimes = 24;
  factory ReminderSchedule.load(Reminder item, Map<String, String> prefs) {
    final key = item.key;
    final first = int.tryParse(prefs['$key.time'] ?? '');
    final day = int.tryParse(prefs['$key.weekday'] ?? '') ?? 0;
    final minutes = {
      if (first != null && first >= 0 && first < 1440)
        first
      else
        item.hour * 60,
      if (item == Reminder.water)
        for (final v in (prefs['$key.extra'] ?? '').split(','))
          if (int.tryParse(v) case final m? when m >= 0 && m < 1440) m,
    }.take(maxTimes).toList()..sort();
    return ReminderSchedule(minutes, weekday: day >= 1 && day <= 7 ? day : 0);
  }
  Map<String, String?> settings(Reminder item) => {
    '${item.key}.time': times.first.toString(),
    '${item.key}.weekday': weekday == 0 ? null : weekday.toString(),
    '${item.key}.extra': times.length == 1 ? null : times.skip(1).join(','),
  };
}

tz.TZDateTime nextAlert(tz.TZDateTime now, int minutes, {int weekday = 0}) {
  final offset = weekday == 0 ? 0 : (weekday - now.weekday) % 7;
  final date = tz.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day + offset,
    minutes ~/ 60,
    minutes % 60,
  );
  return date.isAfter(now)
      ? date
      : tz.TZDateTime(
          now.location,
          now.year,
          now.month,
          now.day + offset + (weekday == 0 ? 1 : 7),
          minutes ~/ 60,
          minutes % 60,
        );
}

class ReminderService {
  final plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<void> init() async {
    if (_ready) return;
    regions.initializeTimeZones();
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestSoundPermission: false,
          requestAlertPermission: false,
          requestBadgePermission: false,
        ),
      ),
    );
    _ready = true;
  }

  // Preserve the original IDs. Extra slots belong exclusively to water.
  int _id(Reminder item, int slot) => slot == 0 ? item.id : 200 + slot;

  Future<void> change(
    DashboardCubit diary,
    Reminder item,
    ReminderSchedule schedule,
    bool enabled,
    String language,
  ) async {
    final old = ReminderSchedule.load(item, diary.state.prefs);
    final wasEnabled = diary.state.prefs[item.key] == '1';
    if (enabled || wasEnabled) {
      await init();
      if (enabled) {
        final location = await _authorizedLocation();
        try {
          await _schedule(item, schedule, location, language);
          await _cancel(item, schedule.times.length, old.times.length);
        } catch (_) {
          await _cancel(
            item,
            wasEnabled ? old.times.length : 0,
            schedule.times.length,
          );
          if (wasEnabled) await _schedule(item, old, location, language);
          rethrow;
        }
      } else {
        await _cancel(item, 0, old.times.length);
      }
    }
    diary.commit(
      settings: {...schedule.settings(item), item.key: enabled ? '1' : null},
    );
  }

  Future<tz.Location> _authorizedLocation() async {
    final ios = plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final allowed =
        await ios?.requestPermissions(alert: true, sound: true) ??
        await android?.requestNotificationsPermission();
    if (allowed != true) throw StateError('notifications');
    return tz.getLocation(
      (await FlutterTimezone.getLocalTimezone()).identifier,
    );
  }

  Future<void> sync(Map<String, String> prefs, String language) async {
    final active = Reminder.values.where((r) => prefs[r.key] == '1').toList();
    await init();
    final location = active.isEmpty ? null : await _authorizedLocation();
    await clear();
    for (final item in active) {
      await _schedule(
        item,
        ReminderSchedule.load(item, prefs),
        location!,
        language,
      );
    }
  }

  Future<void> _schedule(
    Reminder item,
    ReminderSchedule schedule,
    tz.Location location,
    String language,
  ) async {
    for (final (slot, minutes) in schedule.times.indexed) {
      await plugin.zonedSchedule(
        id: _id(item, slot),
        title: 'BMI Calculator',
        body: translate(language, item.label),
        scheduledDate: nextAlert(
          tz.TZDateTime.now(location),
          minutes,
          weekday: schedule.weekday,
        ),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'daily',
            translate(language, 'Ежедневные напоминания'),
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: schedule.weekday == 0
            ? DateTimeComponents.time
            : DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  Future<void> _cancel(Reminder item, int first, int end) async {
    for (var i = first; i < end; i++) {
      await plugin.cancel(id: _id(item, i));
    }
  }

  Future<void> clear() async {
    await init();
    for (final item in Reminder.values) {
      await _cancel(
        item,
        0,
        item == Reminder.water ? ReminderSchedule.maxTimes : 1,
      );
    }
  }
}
