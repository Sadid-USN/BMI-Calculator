import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:bmi_calculate/features/water/liquid_water.dart';
import 'package:bmi_calculate/features/water/water_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'Water pours, rapid taps and changes of goal, reduce motion = $reduced',
      (t) async {
        await t.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => t.binding.setSurfaceSize(null));
        t.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: reduced);
        addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
        final c = DashboardCubit(null);
        addTearDown(c.close);
        await t.pumpWidget(
          MaterialApp(
            locale: const Locale('ru'),
            supportedLocales: appLocales,
            localizationsDelegates: appDelegates,
            home: BlocProvider.value(value: c, child: const WaterPage()),
          ),
        );
        await t.pumpAndSettle();
        WaterDial dial() => t.widget<WaterDial>(find.byType(WaterDial));
        Future<void> pour(int ml) async {
          await t.tap(find.byKey(ValueKey('water-portion-$ml')));
          await t.pump();
        }

        expect(c.state.targets[Metric.water], isNull);
        expect(dial().fraction, 0);
        await pour(250);
        expect(dial().fraction, .1);
        await t.pump(const Duration(milliseconds: 220));
        await pour(250);
        await pour(500);
        expect(dial().fraction, .4);
        expect(c.state.list('water'), hasLength(3));
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Задать цель'));
        await t.pumpAndSettle();
        await t.tap(find.text('Женщины · 2 л'));
        await t.pumpAndSettle();
        await t.tap(find.text('Сохранить'));
        await t.pumpAndSettle();
        expect(dial().fraction, .5);
        expect(c.state.targets[Metric.water], 2000);
        await pour(1000);
        await t.pump(const Duration(milliseconds: 320));
        final bar = t.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        );
        expect(bar.value, reduced ? equals(1.0) : inExclusiveRange(.5, 1.0));
        await t.pumpAndSettle();
        expect(find.text('100%'), findsOneWidget);
        await pour(750);
        await t.pumpAndSettle();
        expect(dial().value, '2,75 л');
        expect(
          t
              .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator),
              )
              .value,
          1,
        );
        c.commit(remove: [c.state.list('water').last.id]);
        await t.pumpAndSettle();
        expect(dial().value, '2 л');
        expect(t.takeException(), isNull);
      },
    );
  }
}
