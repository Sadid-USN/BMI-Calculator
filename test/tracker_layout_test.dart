import 'package:bmi_calculate/core/journal.dart';
import 'package:bmi_calculate/features/activity/activity_page.dart';
import 'package:bmi_calculate/features/analytics/analytics_page.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:bmi_calculate/features/goals/goals_page.dart';
import 'package:bmi_calculate/features/measurements/measurements_page.dart';
import 'package:bmi_calculate/features/reminders/reminders_page.dart';
import 'package:bmi_calculate/features/settings/settings_page.dart';
import 'package:bmi_calculate/features/water/water_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final page in <Widget>[
    const WaterPage(),
    const ActivityPage(),
    const MeasurementsPage(),
    const GoalsPage(),
    const AnalyticsPage(),
    RemindersPage(ReminderService()),
    SettingsPage(ReminderService()),
  ]) {
    testWidgets('${page.runtimeType} fits narrow screen with larger text', (
      t,
    ) async {
      await t.binding.setSurfaceSize(const Size(340, 740));
      addTearDown(() => t.binding.setSurfaceSize(null));
      t.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final now = DateTime.now();
      final c = DashboardCubit((meters: 1.79, kg: 76, age: 38, goal: null));
      addTearDown(c.close);
      c.commit(
        settings: {
          'water': '2500',
          'steps': '10000',
          'startWeight': '80',
          'targetWeight': '72',
          'goal': 'lose',
        },
        add: [
          Entry('water', now, 1800),
          Entry('steps', now, 7842),
          Entry('workout', now, 56, label: 'Ходьба'),
          Entry('waist', now, 81),
          Entry('waist', now, 80),
        ],
      );
      await t.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: BlocProvider.value(value: c, child: page),
        ),
      );
      await t.pumpAndSettle();
      for (int i = 0; i < 4; i++) {
        await t.drag(find.byType(ListView).first, const Offset(0, -360));
        await t.pumpAndSettle();
      }
      expect(t.takeException(), isNull);
    });
  }
}
