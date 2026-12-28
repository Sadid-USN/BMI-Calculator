import 'package:bmi_calculate/core/theme/roadmap_theme.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_dock.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:bmi_calculate/app/router.dart';
import 'package:bmi_calculate/features/dashboard/daily_icon.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:bmi_calculate/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('All five dock icons share the lavender tint in $brightness', (
      t,
    ) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await t.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Scaffold(bottomNavigationBar: DashboardDock(scroll)),
        ),
      );
      await t.pumpAndSettle();
      final icons = t.widgetList<SvgPicture>(find.byType(SvgPicture));
      expect(icons, hasLength(5));
      expect(
        icons.map((icon) => icon.colorFilter),
        everyElement(
          ColorFilter.mode(
            RoadmapTheme.dockLavender(brightness),
            BlendMode.srcIn,
          ),
        ),
      );
    });
  }

  for (final reduced in [false, true]) {
    testWidgets('Daily icons on entry and return, reduce motion = $reduced', (
      t,
    ) async {
      await t.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => t.binding.setSurfaceSize(null));
      t.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: reduced);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final router = AppRouter();
      addTearDown(router.diary.close);
      router.diary.commit(settings: {'started': '1'});
      await t.pumpWidget(MyApp(router: router, locale: const Locale('en')));
      await t.pumpAndSettle();
      await t.tap(find.text('Get started'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 900));
      final icons = t.widgetList<DailyIcon>(find.byType(DailyIcon));
      expect(icons.map((i) => i.metric).toSet(), {
        Metric.energy,
        Metric.water,
        Metric.steps,
        Metric.meals,
      });
      expect(find.byType(SvgPicture), findsNWidgets(5));
      final motion = icons.first.motion;
      expect(motion.value, reduced ? equals(1.0) : inExclusiveRange(0.0, 1.0));
      await t.pumpAndSettle();
      expect(motion.isCompleted, isTrue);
      for (final label in ['Home', 'Track', 'Insights', 'Profile']) {
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      await t.tap(find.text('Track'));
      await t.pumpAndSettle();
      expect(find.text('Weight history'), findsOneWidget);
      await t.tap(find.byTooltip('Back'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 850));
      expect(motion.value, reduced ? equals(1.0) : inExclusiveRange(0.0, 1.0));
      await t.pumpAndSettle();
      expect(motion.isCompleted, isTrue);
    });
  }
}
