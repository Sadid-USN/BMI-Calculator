import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:bmi_calculate/features/bmi/result_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final arc = find.byKey(const ValueKey('bmi-result-arc'));
  testWidgets('Gauge moves without age and entering age reveals adult scale', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: appLocales,
        localizationsDelegates: appDelegates,
        home: ResultPage((
          kg: 96,
          meters: 1.79,
          age: null,
          goal: null,
        ), onHome: () {}),
      ),
    );
    await t.pump();
    final first = t.widget<CustomPaint>(arc).painter!;
    await t.pump(const Duration(milliseconds: 350));
    expect(t.widget<CustomPaint>(arc).painter!.shouldRepaint(first), isTrue);
    await t.pumpAndSettle();
    expect(find.text('29.96'), findsOneWidget);
    expect(find.text('Overweight'), findsNothing);
    for (final age in ['19', '38']) {
      await t.enterText(find.byType(TextFormField), age);
      await t.tap(find.text('Calculate BMI'));
      await t.pumpAndSettle();
      expect(arc, findsOneWidget);
      expect(
        find.text('Overweight'),
        age == '38' ? findsOneWidget : findsNothing,
      );
    }
  });

  testWidgets('All four BMI badges align even with wrapped labels', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    for (final locale in appLocales) {
      await t.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: appLocales,
          localizationsDelegates: appDelegates,
          home: ResultPage((
            meters: 1.79,
            kg: 96,
            age: 38,
            goal: null,
          ), onHome: () {}),
        ),
      );
      await t.pumpAndSettle();
      final badges = List.generate(
        4,
        (i) => t.getRect(find.byKey(ValueKey('bmi-range-$i'))),
      );
      expect(badges.map((r) => r.top).toSet(), hasLength(1));
      expect(badges.map((r) => r.height).toSet(), hasLength(1));
    }
  });
  testWidgets('Adult range hidden when age below 20 or unknown', (t) async {
    for (final age in [null, 19, 20]) {
      await t.pumpWidget(
        MaterialApp(
          locale: const Locale('ru'),
          supportedLocales: appLocales,
          localizationsDelegates: appDelegates,
          home: ResultPage((
            kg: 72,
            meters: 1.8,
            age: age,
            goal: null,
          ), onHome: () {}),
        ),
      );
      await t.pumpAndSettle();
      expect(arc, findsOneWidget);
      expect(find.text('22,22'), findsOneWidget);
      expect(
        find.text('Здоровый диапазон'),
        age == 20 ? findsWidgets : findsNothing,
      );
    }
  });
}
