import 'package:bmi_calculate/core/journal.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:bmi_calculate/core/widgets/history_plot.dart';
import 'package:bmi_calculate/features/analytics/analytics_page.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final now = DateTime(2026, 12, 27);
  test(
    'Last weight per day and food totals take precedence in inclusive window',
    () {
      final state = DashboardState(now, {}, [
        Entry('weight', DateTime(2026, 12, 20), 95),
        Entry('weight', DateTime(2026, 12, 21), 81),
        Entry('weight', now, 80, details: {'height': '2'}),
        Entry(
          'weight',
          DateTime(2026, 12, 27, 18),
          78,
          details: {'height': '2'},
        ),
        Entry('weight', DateTime(2026, 12, 28), 76),
        Entry('energy', now, 1000),
        Entry('food', now, 280),
        Entry('food', now, 200),
      ]);
      expect(dailySeries(state, Series.weight, 7).map((e) => e.amount), [
        81,
        78,
      ]);
      expect(dailySeries(state, Series.bmi, 7).single.amount, 19.5);
      expect(dailySeries(state, Series.energy, 7).single.amount, 480);
    },
  );
  testWidgets('Chart selects recorded dates and resets on period change', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final diary = DashboardCubit(null, clock: () => now)
      ..commit(
        add: [
          Entry('weight', DateTime(2026, 12, 10), 80),
          Entry('weight', DateTime(2026, 12, 12), 79),
          Entry('weight', now, 75),
        ],
      );
    addTearDown(diary.close);
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('ru'),
        supportedLocales: appLocales,
        localizationsDelegates: appDelegates,
        home: BlocProvider.value(value: diary, child: const AnalyticsPage()),
      ),
    );
    await t.pumpAndSettle();
    final plot = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is HistoryPlot,
    );
    int selected() =>
        (t.widget<CustomPaint>(plot).painter! as HistoryPlot).selected!;
    expect(selected(), 2);
    expect(find.text('78 кг'), findsOneWidget);
    final rect = t.getRect(plot);
    await t.tapAt(rect.centerLeft + const Offset(6, 0));
    await t.pump();
    expect(selected(), 0);
    await t.tapAt(rect.centerLeft + Offset(rect.width * .25, 0));
    await t.pump();
    expect(selected(), 1);
    await t.dragFrom(rect.center, Offset(rect.width * .43, 0));
    await t.pumpAndSettle();
    expect(selected(), 2);
    await t.tap(find.text('7 дн.'));
    await t.pumpAndSettle();
    expect(selected(), 0);
    expect(find.text('1 из 7'), findsOneWidget);
    await t.tap(find.text('Вода'));
    await t.pumpAndSettle();
    expect(find.text('За этот период записей нет.'), findsOneWidget);
    expect(plot, findsNothing);
  });
}
