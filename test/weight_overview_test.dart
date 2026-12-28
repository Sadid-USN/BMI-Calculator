import 'package:bmi_calculate/core/journal.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:bmi_calculate/core/widgets/journal_widgets.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'Weight changes reflect selected dates and preserve current weight',
    (t) async {
      await t.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final today = DateTime(2026, 12, 27);
      final model = DashboardCubit(null, clock: () => today);
      addTearDown(model.close);
      model.commit(
        add: [
          for (final entry in {120: 85, 89: 82, 29: 80, 6: 77, 0: 76}.entries)
            Entry(
              'weight',
              today.subtract(Duration(days: entry.key)),
              entry.value.toDouble(),
            ),
        ],
      );
      await t.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: appLocales,
          localizationsDelegates: appDelegates,
          home: BlocProvider.value(
            value: model,
            child: const HistoryPage('weight', 'История веса', 'кг'),
          ),
        ),
      );
      await t.pumpAndSettle();
      for (final item in [
        ('30 days', '-4 kg'),
        ('7 days', '-1 kg'),
        ('90 days', '-6 kg'),
        ('Year', '-9 kg'),
      ]) {
        await t.tap(find.text(item.$1));
        await t.pumpAndSettle();
        expect(find.text(item.$2), findsOneWidget);
        expect(find.text('76 kg'), findsWidgets);
      }
      model.commit(remove: model.state.entries.map((e) => e.id));
      await t.pumpAndSettle();
      expect(find.text('No entries for this period.'), findsOneWidget);
    },
  );
}
