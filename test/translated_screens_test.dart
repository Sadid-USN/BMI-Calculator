import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:bmi_calculate/features/nutrition/diary_page.dart';
import 'package:bmi_calculate/features/nutrition/add_food.dart';
import 'package:bmi_calculate/features/nutrition/energy_page.dart';
import 'package:bmi_calculate/features/bmi/result_page.dart';
import 'package:bmi_calculate/HomePage.dart';
import 'package:bmi_calculate/core/widgets/journal_widgets.dart';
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
  for (final code in languages.keys.where((c) => c != "ru"))
    for (final page in <Widget>[
      const HomePage(profile: (meters: 1.79, kg: 76, age: 38, goal: null)),
      ResultPage((meters: 1.79, kg: 76, age: 38, goal: null), onHome: () {}),
      const HistoryPage('weight', 'История веса', 'кг'),
      const DiaryPage(),
      AddFood(DateTime.now()),
      const EnergyPage(),
      const WaterPage(),
      const ActivityPage(),
      const MeasurementsPage(),
      const GoalsPage(),
      const AnalyticsPage(),
      RemindersPage(ReminderService()),
      SettingsPage(ReminderService()),
    ]) {
      testWidgets('$code ${page.runtimeType} translated', (t) async {
        await t.binding.setSurfaceSize(const Size(340, 740));
        addTearDown(() => t.binding.setSurfaceSize(null));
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
            Entry(
              'food',
              now,
              245,
              label: 'Apple',
              details: {
                'meal': 'Завтрак',
                'Белки': '2',
                'Углеводы': '20',
                'Жиры': '1',
                'grams': '120',
              },
            ),
            Entry('water', now, 1800),
            Entry('steps', now, 7842),
            Entry('workout', now, 56, label: 'Walk'),
            Entry('waist', now, 81),
            Entry('waist', now, 80),
          ],
        );
        await t.pumpWidget(
          MaterialApp(
            locale: Locale(code),
            supportedLocales: appLocales,
            localizationsDelegates: appDelegates,
            theme: ThemeData.light(),
            home: BlocProvider.value(value: c, child: page),
          ),
        );
        await t.pumpAndSettle();
        expect(find.textContaining(RegExp('[А-Яа-я]')), findsNothing);
        for (
          int i = 0;
          i < (find.byType(ListView).evaluate().isEmpty ? 0 : 2);
          i++
        ) {
          expect(find.textContaining(RegExp('[А-Яа-я]')), findsNothing);
          await t.drag(find.byType(ListView).first, const Offset(0, -360));
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull);
      });
    }
}
