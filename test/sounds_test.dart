import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/journal.dart';
import 'package:bmi_calculate/core/sounds.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:bmi_calculate/features/settings/settings_page.dart';
import 'package:bmi_calculate/features/reminders/reminders_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const channel = MethodChannel('bmi/sounds');
  final played = <String>[];
  late DashboardCubit diary;
  setUp(() {
    played.clear();
    diary = DashboardCubit((kg: 80, meters: 1.8, age: 31, goal: null));
  });
  tearDown(() async {
    await diary.close();
    AppHaptics.enabled = true;
  });
  void listen(WidgetTester t) {
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'play') played.add(call.arguments as String);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    AppSounds.bind(diary);
  }

  testWidgets('Independent persisted preferences gate effects and haptics', (
    t,
  ) async {
    diary.commit(settings: {'sounds': '0', 'haptics': '1'});
    listen(t);
    await t.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: diary,
          child: SettingsPage(ReminderService()),
        ),
      ),
    );
    await t.pumpAndSettle();
    diary.addWater(250);
    await t.pump();
    expect(played, isEmpty);
    expect(AppHaptics.enabled, isTrue);
    await t.tap(find.byType(Switch).at(3));
    await t.pumpAndSettle();
    expect(AppHaptics.enabled, isFalse);
    await t.tap(find.byType(Switch).at(2));
    await t.pumpAndSettle();
    expect(diary.state.prefs['sounds'], '1');
    expect(diary.state.prefs['haptics'], '0');
    played.clear();
    diary.addWater(1000);
    await t.pump();
    expect(played, ['water1000']);
    await t.tap(find.byType(Switch).at(2));
    await t.pumpAndSettle();
    await t.tap(find.byType(Switch).at(3));
    await t.pumpAndSettle();
    expect(AppHaptics.enabled, isTrue);
    AppSounds.play(Cue.arrow);
    expect(played, ['water1000']);
  });
  testWidgets(
    'New portions play once, goal crossing chimes once, edits stay silent',
    (t) async {
      diary.commit(
        settings: {
          'water': '1500',
          'startWeight': '80',
          'targetWeight': '75',
          'goal': 'lose',
        },
      );
      listen(t);
      expect(played, isEmpty);
      for (final ml in [250, 500, 750, 1000]) {
        diary.addWater(ml);
      }
      await t.pump();
      expect(played, [
        'water250',
        'water500',
        'water750',
        'achievement',
        'water1000',
      ]);
      played.clear();
      final water = diary.state.list('water').first;
      diary.commit(add: [Entry('water', water.time, 320, id: water.id)]);
      diary.record(Metric.weight, 75);
      diary.record(Metric.weight, 74);
      diary.commit(add: [Entry('food', DateTime.now(), 200)]);
      diary.commit(add: [Entry('workout', DateTime.now(), 20)]);
      diary.commit(settings: {'reminder.water': '1'});
      diary.commit(settings: {'reminder.water.time': '780'});
      diary.commit(settings: {'reminder.water': null});
      await t.pump();
      expect(played, [
        'weight',
        'achievement',
        'weight',
        'food',
        'workout',
        'bell',
      ]);
    },
  );
}
