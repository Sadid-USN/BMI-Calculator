import 'package:bmi_calculate/core/journal.dart';
import 'package:bmi_calculate/features/activity/activity_page.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:bmi_calculate/core/theme/roadmap_theme.dart';
import 'package:bmi_calculate/core/widgets/journal_widgets.dart';
import 'package:bmi_calculate/core/widgets/primary_button.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'Workout edit exposes optional fields and scrolls above keyboard',
    (t) async {
      final diary = DashboardCubit((
        meters: null,
        kg: null,
        age: null,
        goal: null,
      ))..commit(add: [Entry('workout', DateTime.now(), 30, label: 'Бег')]);
      addTearDown(diary.close);
      await t.binding.setSurfaceSize(const Size(340, 640));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        MaterialApp(
          locale: const Locale('ru'),
          supportedLocales: appLocales,
          localizationsDelegates: appDelegates,
          home: BlocProvider.value(value: diary, child: const ActivityPage()),
        ),
      );
      await t.pumpAndSettle();
      final edit = find.descendant(
        of: find.byType(EntryRow),
        matching: find.byIcon(Icons.edit_outlined),
      );
      await t.scrollUntilVisible(
        edit,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      await t.tap(edit);
      await t.pumpAndSettle();
      expect(find.byType(TextFormField).hitTestable(), findsNWidgets(4));
      expect(find.text('Бег'), findsOneWidget);
      final keyboardHeight = 260.0;
      t.view.viewInsets = FakeViewPadding(
        bottom: keyboardHeight * t.view.devicePixelRatio,
      );
      addTearDown(t.view.resetViewInsets);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField).at(2), '4,2');
      await t.pumpAndSettle();
      final save = find.text('Сохранить');
      await t.dragFrom(const Offset(160, 330), const Offset(0, -500));
      await t.pumpAndSettle();
      expect(t.getBottomLeft(save).dy, lessThan(640 - keyboardHeight));
      await t.tap(save);
      await t.pumpAndSettle();
      expect(diary.state.list('workout').single.details, {'km': '4.2'});
    },
  );

  for (final theme in [ThemeData.light(), RoadmapTheme.dark]) {
    testWidgets(
      'History editor validates and edits in place, ${theme.brightness}',
      (t) async {
        final diary = DashboardCubit((
          meters: 1.79,
          kg: null,
          age: 38,
          goal: null,
        ))..record(Metric.weight, 76);
        addTearDown(diary.close);
        await t.binding.setSurfaceSize(const Size(360, 850));
        addTearDown(() => t.binding.setSurfaceSize(null));
        await t.pumpWidget(
          MaterialApp(
            theme: theme,
            locale: const Locale('ru'),
            supportedLocales: appLocales,
            localizationsDelegates: appDelegates,
            home: BlocProvider.value(
              value: diary,
              child: const HistoryPage('weight', 'История веса', 'кг'),
            ),
          ),
        );
        await t.pumpAndSettle();
        final edit = find.byIcon(Icons.edit_outlined);
        await t.scrollUntilVisible(
          edit,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await t.tap(edit);
        await t.pumpAndSettle();
        final field = find.byType(TextField);
        final decoration = t.widget<TextField>(field).decoration!;
        for (final border in [
          decoration.enabledBorder,
          decoration.focusedBorder,
          decoration.errorBorder,
          decoration.focusedErrorBorder,
        ]) {
          expect(
            (border as OutlineInputBorder).borderRadius,
            BorderRadius.circular(24),
          );
        }
        final save = find.descendant(
          of: find.byType(EntryEditor),
          matching: find.byType(PrimaryButton),
        );
        await t.enterText(field, '0');
        await t.tap(save);
        await t.pumpAndSettle();
        expect(find.text('Проверьте значение'), findsOneWidget);
        await t.enterText(field, '75,5');
        await t.tap(save);
        await t.pumpAndSettle();
        expect(diary.state.weights, [75.5]);
        expect(find.byType(EntryEditor), findsNothing);
      },
    );
  }
}
