import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:bmi_calculate/core/theme/roadmap_theme.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:bmi_calculate/features/goals/goal_target.dart';
import 'package:bmi_calculate/features/goals/goals_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'Goal shot replays on selection and respects reduced motion ($reduced)',
      (t) async {
        await t.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => t.binding.setSurfaceSize(null));
        t.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: reduced);
        addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
        final diary =
            DashboardCubit((meters: 1.79, kg: 76, age: 38, goal: null))..commit(
              settings: {
                'goal': 'lose',
                'targetWeight': '72',
                'startWeight': '80',
              },
            );
        addTearDown(diary.close);
        await t.pumpWidget(
          MaterialApp(
            theme: reduced ? ThemeData.light() : RoadmapTheme.dark,
            locale: const Locale('ru'),
            localizationsDelegates: appDelegates,
            supportedLocales: appLocales,
            home: BlocProvider.value(value: diary, child: const GoalsPage()),
          ),
        );
        await t.pumpAndSettle();
        final shot = t.widget<GoalTarget>(find.byType(GoalTarget)).shot;
        expect(shot.value, 1);
        expect(find.text('50%'), findsOneWidget);
        for (final label in [
          'Снизить вес',
          'Набрать вес',
          'Поддерживать вес',
          'Снизить вес',
        ]) {
          await t.tap(find.text(label).last);
          await t.pump();
          await t.pump(const Duration(milliseconds: 240));
          expect(shot.value, reduced ? equals(1.0) : inExclusiveRange(0, .46));
          await t.pump(const Duration(milliseconds: 280));
          expect(shot.value, reduced ? equals(1.0) : inExclusiveRange(.46, 1));
          await t.pumpAndSettle();
          expect(shot.isCompleted, isTrue);
          expect(
            find.text('50%'),
            label == 'Снизить вес' ? findsOneWidget : findsNothing,
          );
        }
        expect(diary.state.prefs['targetWeight'], '72');
      },
    );
  }
}
