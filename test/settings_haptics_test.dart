import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:bmi_calculate/features/reminders/reminders_page.dart';
import 'package:bmi_calculate/features/settings/settings_page.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets(
      'Theme and unit switches give one haptic per change on $platform',
      (t) async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final diary = DashboardCubit(null);
        addTearDown(diary.close);
        final feedback = <Object?>[];
        final messenger = t.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(SystemChannels.platform, (
          call,
        ) async {
          if (call.method == 'HapticFeedback.vibrate')
            feedback.add(call.arguments);
          return null;
        });
        addTearDown(
          () =>
              messenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );
        await t.pumpWidget(
          MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: appDelegates,
            supportedLocales: appLocales,
            home: BlocProvider.value(
              value: diary,
              child: SettingsPage(ReminderService()),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(feedback, isEmpty);
        for (final (i, key, label) in [
          (0, 'light', 'Светлая тема'),
          (1, 'imperial', 'Дюймы и фунты'),
        ]) {
          for (final enabled in [true, false]) {
            await t.tap(enabled ? find.byType(Switch).at(i) : find.text(label));
            await t.pumpAndSettle();
            expect(diary.state.prefs[key] == '1', enabled);
            expect(feedback, [
              platform == TargetPlatform.iOS
                  ? 'HapticFeedbackType.lightImpact'
                  : 'HapticFeedbackType.selectionClick',
            ]);
            feedback.clear();
          }
        }
      },
    );
  }
}
