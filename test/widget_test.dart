import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:bmi_calculate/core/theme/roadmap_theme.dart';
import 'package:bmi_calculate/features/welcome/artwork.dart';
import 'package:bmi_calculate/features/onboarding/onboarding_cubit.dart';
import 'package:bmi_calculate/app/router.dart';
import 'package:bmi_calculate/features/welcome/welcome_page.dart';
import 'package:bmi_calculate/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Keyboard resize keeps each measurement focused and editable', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(440, 956);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MyApp(locale: const Locale('ru'), router: AppRouter()),
    );
    await tester.pumpAndSettle();
    for (final label in ['Начать', 'Продолжить']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    const values = ['175', '70,5', '28'];
    for (final (index, value) in values.indexed) {
      final field = find.byType(EditableText).at(index);
      await tester.tap(field);
      await tester.pumpAndSettle();
      for (final bottom in [90.0, 210.0, 350.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: bottom);
        await tester.pumpAndSettle();
        expect(tester.widget<EditableText>(field).focusNode.hasFocus, isTrue);
        expect(tester.testTextInput.isVisible, isTrue);
      }
      tester.testTextInput.enterText(value);
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
    }
    for (final value in values) {
      expect(find.text(value), findsOneWidget);
    }
  });

  testWidgets('Roadmap backgrounds stay dark on a light phone', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      MyApp(locale: const Locale('ru'), router: AppRouter()),
    );
    await tester.pumpAndSettle();
    final welcome = tester.element(find.byType(WelcomePage));
    expect(Theme.of(welcome).brightness, Brightness.dark);
    expect(Theme.of(welcome).scaffoldBackgroundColor, RoadmapTheme.night);

    for (final (label, gradient) in [
      ('Начать', RoadmapTheme.onboarding),
      ('Продолжить', RoadmapTheme.onboarding),
      ('Продолжить', RoadmapTheme.onboarding),
      ('На главную', RoadmapTheme.dashboard),
    ]) {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      final background = find.byType(RoadmapBackground);
      expect(Theme.of(tester.element(background)).brightness, Brightness.dark);
      expect(tester.widget<RoadmapBackground>(background).gradient, gradient);
      expect(
        tester.getSize(background).width,
        tester.getSize(find.byType(Scaffold)).width,
      );
    }
  });

  testWidgets(
    'Welcome background fills the viewport and keeps Start centered',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final size in const [
        Size(440, 956),
        Size(390, 844),
        Size(956, 440),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ru'),
            supportedLocales: appLocales,
            localizationsDelegates: appDelegates,
            home: WelcomePage(onStart: () {}),
          ),
        );
        await tester.pumpAndSettle();
        final sky = find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is MountainSky,
        );
        expect(tester.getRect(sky), Offset.zero & size);
        expect(tester.getCenter(find.byType(TextButton)).dx, size.width / 2);
      }
    },
  );

  testWidgets('App opens on Welcome', (tester) async {
    await tester.pumpWidget(
      MyApp(locale: const Locale('ru'), router: AppRouter()),
    );
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.text('Начать'), findsOneWidget);
    await tester.tap(find.text('Начать'));
    await tester.pumpAndSettle();
    expect(find.text('Расчёт ИМТ'), findsOneWidget);
    await tester.tap(find.text('Пропустить'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ИМТ'));
    await tester.pumpAndSettle();
    expect(find.text('Рассчитать ИМТ'), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);
  });

  test('Units, decimal comma, validation and optional profile', () {
    final cubit = OnboardingCubit();
    addTearDown(cubit.close);
    expect(cubit.profile.age, isNull);
    cubit.height = '177,8';
    cubit.weight = '70';
    cubit.switchUnits(true);
    expect(double.parse(cubit.height), 70);
    expect(cubit.profile.kg, closeTo(70, .001));
    expect(cubit.profile.meters, 1.778);
    for (final value in ['0', '-1', 'NaN', 'Infinity', 'xxx']) {
      expect(cubit.validateMeasurement(value, isHeight: true), isNotNull);
    }
    expect(cubit.validateAge(''), isNull);
    expect(cubit.validateAge('0'), isNotNull);
  });
  testWidgets('Onboarding preserves edits, validates and prefills calculator', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MyApp(locale: const Locale('ru'), router: AppRouter()),
    );
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tap('Начать');
    await tap('Продолжить');
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, '0');
    await tap('Продолжить');
    expect(find.text('Введите положительное число'), findsOneWidget);
    await tester.enterText(fields.first, '175');
    await tester.enterText(fields.at(1), '70,5');
    await tap('Продолжить');
    await tap('Поддерживать вес');
    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    expect(find.text('175'), findsOneWidget);
    await tap('Продолжить');
    await tap('На главную');
    expect(find.text('23,0'), findsOneWidget);
    await tap('ИМТ');
    expect(find.text('175 см'), findsOneWidget);
    expect(find.text('70,5 кг'), findsOneWidget);
    await tap('Рассчитать ИМТ');
    expect(find.text('23,02'), findsOneWidget);
  });

  for (final mode in ThemeMode.values.where(
    (mode) => mode != ThemeMode.system,
  )) {
    testWidgets('Onboarding scrolls with large text in $mode', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue =
          mode == ThemeMode.dark ? Brightness.dark : Brightness.light;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(
        MyApp(locale: const Locale('ru'), router: AppRouter(), themeMode: mode),
      );
      await tester.pumpAndSettle();
      for (final label in ['Начать', 'Продолжить', 'Продолжить']) {
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(find.text('Ваша цель'), findsOneWidget);
    });
    testWidgets(
      'Welcome handles large text, reduced motion and start in $mode',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 480));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        var starts = 0;
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ru'),
            supportedLocales: appLocales,
            localizationsDelegates: appDelegates,
            themeMode: mode,
            darkTheme: ThemeData.dark(),
            home: MediaQuery(
              data: const MediaQueryData(
                disableAnimations: true,
                textScaler: TextScaler.linear(2),
              ),
              child: WelcomePage(onStart: () => starts++),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Начать'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Начать'));
        expect(starts, 1);
      },
    );
  }
}
