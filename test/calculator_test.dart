import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:bmi_calculate/HomePage.dart';
import 'package:bmi_calculate/features/bmi/calculator_cubit.dart';
import 'package:bmi_calculate/core/profile.dart';
import 'package:bmi_calculate/app/router.dart';
import 'package:bmi_calculate/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Imperial conversion uses SI without rounding across unit switches', () {
    final model = CalculatorCubit(null);
    addTearDown(model.close);
    expect(model.calculate(), isNull);
    model.units(true);
    model.setMeasurement(Measurement.height, '70');
    model.setMeasurement(Measurement.weight, '165,5');
    final profile = model.calculate()!;
    expect(profile.meters, 1.778);
    expect(profile.kg, closeTo(165.5 * .45359237, 1e-7));
    final result = model.state.result;
    expect(result, closeTo(23.75, .02));
    for (var i = 0; i < 10; i++) {
      model.units(false);
      expect(model.state.text(Measurement.height), '177,8');
      model.units(true);
    }
    expect(model.state.result, result);
    model.clear();
    expect(model.state.result, isNull);
    expect(model.state.profile.kg, isNull);
  });

  test('Invalid values cannot overwrite valid profile data', () {
    final model = CalculatorCubit((
      meters: 1.75,
      kg: 70,
      age: 19,
      goal: WeightGoal.gain,
    ));
    addTearDown(model.close);
    for (final raw in ['', '0', '-2', 'NaN', 'Infinity', '3,,4', '10001']) {
      for (final field in Measurement.values) {
        expect(field.validate(raw, false), isNotNull);
        model.setMeasurement(field, raw);
      }
    }
    expect(model.calculate()!.kg, 70);
    expect(model.state.profile.meters, 1.75);
    expect(adultCategory(model.state.result, model.state.profile.age), isNull);
    expect(model.state.profile.goal, WeightGoal.gain);
  });

  testWidgets(
    'Picker accepts typed data, validates, updates dashboard and handles keyboard',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MyApp(locale: const Locale('ru'), router: AppRouter()),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String text) async {
        await tester.tap(find.text(text).last);
        await tester.pumpAndSettle();
      }

      for (final label in ['Начать', 'Пропустить', 'ИМТ', 'Рассчитать ИМТ']) {
        await tap(label);
      }
      expect(find.text('Укажите рост'), findsOneWidget);
      for (final (field, value) in [('Рост', '180'), ('Вес', '81')]) {
        await tap(field);
        final entry = find.byType(TextFormField);
        await tester.tap(entry);
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 340);
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isTrue);
        tester.testTextInput.enterText('0');
        await tap('Готово');
        expect(find.text('Введите положительное число'), findsOneWidget);
        await tester.enterText(entry, value);
        await tap('Готово');
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
      }
      await tap('Рассчитать ИМТ');
      expect(find.text('25,00'), findsOneWidget);
      await tester.ensureVisible(find.text('На главную'));
      await tester.tap(find.text('На главную'));
      await tester.pumpAndSettle();
      expect(find.text('81 кг'), findsOneWidget);
      expect(find.text('25,0'), findsOneWidget);
    },
  );

  testWidgets('Large text, switching units and resetting the draft', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ru'),
        supportedLocales: appLocales,
        localizationsDelegates: appDelegates,
        home: HomePage(profile: (meters: 1.778, kg: 70, age: null, goal: null)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Дюймы, фунты'));
    await tester.pumpAndSettle();
    expect(find.text('70 ″'), findsOneWidget);
    await tester.tap(find.byTooltip('Ещё'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Очистить поля'));
    await tester.pumpAndSettle();
    expect(find.text('— ″'), findsOneWidget);
  });

  testWidgets('Wheel selection updates weight on compact screens', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ru'),
        supportedLocales: appLocales,
        localizationsDelegates: appDelegates,
        home: HomePage(profile: (meters: 1.75, kg: 70, age: 25, goal: null)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Вес'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListWheelScrollView), const Offset(0, -120));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();
    expect(find.text('70 кг'), findsNothing);
    await tester.tap(find.text('Рассчитать ИМТ'));
    await tester.pumpAndSettle();
    expect(find.text('Ваш ИМТ').hitTestable(), findsOneWidget);
  });
}
