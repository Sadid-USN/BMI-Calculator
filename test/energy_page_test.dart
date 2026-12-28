import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:bmi_calculate/core/theme/roadmap_theme.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:bmi_calculate/features/nutrition/energy_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final large in [false, true]) {
    testWidgets(
      'Energy form, calculation and help at ${large ? "large" : "standard"} text size',
      (t) async {
        await t.binding.setSurfaceSize(
          large ? const Size(340, 700) : const Size(390, 844),
        );
        addTearDown(() => t.binding.setSurfaceSize(null));
        if (large) {
          t.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        }
        await t.pumpWidget(
          MaterialApp(
            locale: const Locale('ru'),
            supportedLocales: appLocales,
            localizationsDelegates: appDelegates,
            theme: large ? ThemeData.light() : RoadmapTheme.dark,
            home: BlocProvider(
              create: (_) =>
                  DashboardCubit((meters: 1.79, kg: 96, age: 38, goal: null)),
              child: const EnergyPage(),
            ),
          ),
        );
        await t.pumpAndSettle();
        Future<void> tap(Finder f) async {
          await t.ensureVisible(f.last);
          await t.pumpAndSettle();
          await t.tap(f.last);
          await t.pumpAndSettle();
        }

        for (final label in ['Мужской', 'Активность', 'Лёгкая', 'Рассчитать']) {
          if (find.text(label).evaluate().isEmpty)
            await t.scrollUntilVisible(
              find.text(label),
              200,
              scrollable: find.byType(Scrollable).first,
            );
          await tap(find.text(label));
        }
        expect(find.text('≈ 3030 ккал'), findsOneWidget);
        expect(find.text('В покое ≈ 1894 ккал'), findsOneWidget);
        expect(find.textContaining('Миффлина'), findsNothing);
        await tap(find.byTooltip('Как считается расход'));
        expect(find.textContaining('Миффлина'), findsOneWidget);
        Navigator.of(t.element(find.textContaining('Миффлина'))).pop();
        await t.pumpAndSettle();
        final age = find.byType(EditableText, skipOffstage: false).last;
        await tap(age);
        await t.enterText(age, '18');
        await t.pumpAndSettle();
        expect(find.text('≈ 3030 ккал'), findsNothing);
        await tap(find.text('Рассчитать', skipOffstage: false));
        expect(find.text('Укажите возраст от 19 до 78 лет'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }
}
