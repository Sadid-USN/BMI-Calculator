import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:bmi_calculate/features/reminders/reminders_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/timezone.dart' as tz;

class _Denied extends ReminderService {
  @override
  Future<void> change(
    DashboardCubit diary,
    Reminder item,
    ReminderSchedule schedule,
    bool enabled,
    String language,
  ) async {
    throw StateError('notifications');
  }
}

class _LocalReminders extends ReminderService {
  @override
  Future<void> change(
    DashboardCubit diary,
    Reminder item,
    ReminderSchedule schedule,
    bool enabled,
    String language,
  ) async {
    diary.commit(settings: {item.key: enabled ? '1' : null});
  }
}

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('One haptic per reminder toggle on $platform', (t) async {
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await t.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final feedback = <Object?>[];
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate')
          feedback.add(call.arguments);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final diary = DashboardCubit(null);
      addTearDown(diary.close);
      await t.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: diary,
            child: RemindersPage(_LocalReminders()),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(feedback, isEmpty);
      for (final item in Reminder.values) {
        for (final enabled in [true, false]) {
          await t.tap(find.byType(Switch).at(item.index));
          await t.pumpAndSettle();
          expect(diary.state.prefs[item.key] == '1', enabled);
          expect(feedback, [
            platform == TargetPlatform.iOS
                ? 'HapticFeedbackType.lightImpact'
                : 'HapticFeedbackType.selectionClick',
          ]);
          feedback.clear();
        }
      }
    });
  }

  test('Weekly reminder respects the local day across the year boundary', () {
    final now = tz.TZDateTime(tz.UTC, 2026, 12, 31, 14);
    expect(
      nextAlert(now, 480, weekday: DateTime.monday),
      tz.TZDateTime(tz.UTC, 2027, 1, 4, 8),
    );
    expect(
      nextAlert(now, 840, weekday: now.weekday),
      tz.TZDateTime(tz.UTC, 2027, 1, 7, 14),
    );
    expect(
      nextAlert(now, 841, weekday: now.weekday),
      tz.TZDateTime(tz.UTC, 2026, 12, 31, 14, 1),
    );
  });
  test('Existing times remain daily and water slots are sorted and unique', () {
    final daily = ReminderSchedule.load(Reminder.weight, {
      'reminder.weight.time': '570',
    });
    expect(daily.weekday, 0);
    expect(daily.times, [570]);
    final water = ReminderSchedule.load(Reminder.water, {
      'reminder.water.time': '750',
      'reminder.water.extra': '600,750,1600,bad,900',
      'reminder.water.weekday': '5',
    });
    expect(water.weekday, 5);
    expect(water.times, [600, 750, 900]);
  });
  for (final denied in [false, true]) {
    testWidgets(
      denied
          ? 'Permission failure leaves reminder disabled'
          : 'Multiple times can be saved before enabling notifications',
      (t) async {
        await t.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => t.binding.setSurfaceSize(null));
        final diary = DashboardCubit(null);
        addTearDown(diary.close);
        await t.pumpWidget(
          MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: appDelegates,
            supportedLocales: appLocales,
            home: BlocProvider.value(
              value: diary,
              child: RemindersPage(denied ? _Denied() : ReminderService()),
            ),
          ),
        );
        await t.pumpAndSettle();
        if (denied) {
          await t.tap(find.byType(Switch).first);
          await t.pumpAndSettle();
          expect(find.textContaining('Не удалось настроить'), findsOneWidget);
          expect(diary.state.prefs['reminder.weight'], isNull);
        } else {
          await t.tap(find.text('Вода'));
          await t.pumpAndSettle();
          await t.tap(find.text('Ежедневно').last);
          await t.pumpAndSettle();
          await t.tap(find.text('понедельник').last);
          await t.pumpAndSettle();
          await t.tap(find.text('Добавить'));
          await t.pumpAndSettle();
          await t.tap(find.text('Готово'));
          await t.pumpAndSettle();
          expect(diary.state.prefs['reminder.water'], isNull);
          expect(diary.state.prefs['reminder.water.extra'], '780');
          expect(diary.state.prefs['reminder.water.weekday'], '1');
          expect(find.textContaining('11:00 · 13:00'), findsOneWidget);
        }
      },
    );
  }
}
