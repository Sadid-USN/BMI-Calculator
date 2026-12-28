import 'package:bmi_calculate/app/router.dart';
import 'package:bmi_calculate/main.dart';
import 'package:bmi_calculate/core/profile.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Daily totals reset, goals and weight remain', () {
    var now = DateTime(2026, 12, 31);
    final model = DashboardCubit((
      kg: 72,
      meters: 1.8,
      age: 25,
      goal: null,
    ), clock: () => now);
    addTearDown(model.close);
    expect(model.state.category, BmiCategory.healthy);
    model.record(Metric.weight, 73);
    model.record(Metric.water, 800, target: 1800);
    expect(model.state.weights, [72, 73]);
    now = DateTime(2027);
    model.refreshDay();
    expect(model.state.values, isEmpty);
    expect(model.state.targets[Metric.water], 1800);
    expect(model.state.profile.kg, 73);
  });

  test('BMI classification requires adult age and valid measurements', () {
    expect(adultCategory(23, 19), isNull);
    expect(adultCategory(23, null), isNull);
    expect(adultCategory(18.5, 20), BmiCategory.healthy);
    expect(adultCategory(25, 20), BmiCategory.overweight);
    expect(adultCategory(30, 20), BmiCategory.obesity);
    expect(bmiFor(0, 80), isNull);
    expect(bmiFor(1.8, double.infinity), isNull);
  });
  for (final dark in [true, false]) {
    testWidgets('Add daily total and goal, edit profile, dark=$dark', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(
        dark ? const Size(390, 844) : const Size(320, 600),
      );
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MyApp(
          locale: const Locale('ru'),
          router: AppRouter(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Начать'));
      await tap(find.text('Пропустить'));
      await tap(find.byTooltip('Внести данные'));
      await tap(find.text('Вода').last);
      await tester.enterText(find.byType(TextFormField).first, '800');
      await tester.enterText(find.byType(TextFormField).last, '1800');
      await tap(find.text('Сохранить'));
      expect(find.text('800 мл'), findsWidgets);
      await tap(find.text('Вес').last);
      await tester.enterText(find.byType(TextFormField), '74,5');
      await tap(find.text('Сохранить'));
      expect(find.text('74,5 кг'), findsWidgets);
      await tap(find.text('Калории').last);
      await tester.enterText(find.byType(TextFormField).first, '320');
      await tap(find.byTooltip('Назад').last);
      await tap(find.text('Калории').last);
      expect(find.text('320'), findsNothing);
      await tester.enterText(find.byType(TextFormField).first, '450');
      await tap(find.text('Сохранить'));
      expect(find.text('450 ккал'), findsWidgets);
      await tap(find.text('Шаги').last);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap(find.byIcon(Icons.close_rounded));
      await tap(find.byTooltip('Сводка за день'));
      expect(find.text('800 мл'), findsWidgets);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Профиль'));
      await tap(find.text('Мой профиль'));
      await tester.enterText(find.byType(TextFormField).first, '180');
      await tester.enterText(find.byType(TextFormField).at(1), '81');
      await tap(find.text('Сохранить'));
      await tap(find.byTooltip('Назад'));
      expect(find.text('25,0'), findsOneWidget);
    });
  }
}
