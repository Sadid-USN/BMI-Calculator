import 'package:bmi_calculate/core/l10n/local_digits.dart';
import 'package:bmi_calculate/app/router.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:bmi_calculate/core/l10n/translations.dart';
import 'package:bmi_calculate/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'Manual language persists, overrides device changes and can be reset',
    (t) async {
      await t.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => t.binding.setSurfaceSize(null));
      addTearDown(t.platformDispatcher.clearLocalesTestValue);
      t.platformDispatcher.localesTestValue = [const Locale('en')];
      final router = AppRouter();
      addTearDown(router.diary.close);
      router.diary.commit(settings: {'started': '1'});
      await t.pumpWidget(MyApp(router: router));
      await t.pumpAndSettle();
      Future<void> tap(Finder target) async {
        await t.ensureVisible(target.last);
        await t.pumpAndSettle();
        await t.tap(target.last);
        await t.pumpAndSettle();
      }

      await tap(find.text('Get started'));
      await tap(find.byTooltip('Profile'));
      await tap(find.text('Language'));
      await t.drag(find.byType(ListView).last, const Offset(0, -400));
      await t.pumpAndSettle();
      await tap(find.text('Русский'));
      expect(router.diary.state.prefs['language'], 'ru');
      expect(find.text('Язык'), findsOneWidget);
      t.platformDispatcher.localesTestValue = [const Locale('es')];
      await t.pumpAndSettle();
      await tap(find.text('Язык'));
      await tap(find.text('Как в системе'));
      expect(router.diary.state.prefs.containsKey('language'), isFalse);
      expect(find.text('Idioma'), findsOneWidget);
    },
  );
  test('Localized numeric keyboards preserve the caret', () {
    for (final value in ['١٢٫٥', '۱۲٫۵', '१२.५', '১২.৫', '１２．５']) {
      final edited = const LocalDigits().formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: value,
          selection: const TextSelection.collapsed(offset: 4),
        ),
      );
      expect(edited.text, '12.5');
      expect(edited.selection.baseOffset, 4);
    }
  });
  testWidgets('Changing device language updates the open screen', (t) async {
    final router = AppRouter();
    addTearDown(router.diary.close);
    addTearDown(t.platformDispatcher.clearLocalesTestValue);
    t.platformDispatcher.localesTestValue = [const Locale('en', 'US')];
    await t.pumpWidget(MyApp(router: router));
    await t.pumpAndSettle();
    expect(find.text('Get started'), findsOneWidget);
    t.platformDispatcher.localesTestValue = [const Locale('ru', 'RU')];
    await t.pumpAndSettle();
    expect(find.text('Начать'), findsOneWidget);
  });

  test('All languages provide the same messages and placeholders', () {
    final en = translations['en']!;
    expect(translations.keys.toSet(), languages.keys.toSet()..remove('ru'));
    List<String> slots(String v) =>
        RegExp(r'\{\d+\}').allMatches(v).map((m) => m[0]!).toList()..sort();
    for (final catalog in translations.values) {
      expect(catalog.keys.toSet(), en.keys.toSet());
      for (final entry in catalog.entries) {
        expect(entry.value, isNotEmpty);
        expect(slots(entry.value), slots(entry.key), reason: entry.key);
      }
    }
    expect(
      resolveLanguage([
        const Locale('de'),
        const Locale('pt', 'BR'),
      ], appLocales),
      const Locale('pt'),
    );
    expect(
      resolveLanguage([const Locale('it')], appLocales),
      const Locale('en'),
    );
  });
  for (final code in languages.keys) {
    testWidgets('System language $code, direction and one haptic per button', (
      t,
    ) async {
      await t.binding.setSurfaceSize(const Size(375, 812));
      addTearDown(() => t.binding.setSurfaceSize(null));
      t.platformDispatcher.localesTestValue = [Locale(code)];
      addTearDown(t.platformDispatcher.clearLocalesTestValue);
      final feedback = <MethodCall>[];
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') feedback.add(call);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final router = AppRouter();
      addTearDown(router.diary.close);
      await t.pumpWidget(MyApp(router: router));
      await t.pumpAndSettle();
      final start = find.text(translate(code, 'Начать'));
      expect(start, findsOneWidget);
      expect(
        Directionality.of(t.element(start)),
        ['ar', 'ur'].contains(code) ? TextDirection.rtl : TextDirection.ltr,
      );
      expect(feedback, isEmpty);
      await t.tap(start);
      await t.pumpAndSettle();
      expect(feedback, hasLength(1));
      expect(find.text(translate(code, 'Ваш путь к здоровью')), findsOneWidget);
      await t.tap(find.text(translate(code, 'Пропустить')));
      await t.pumpAndSettle();
      expect(feedback, hasLength(2));
      expect(find.text(translate(code, 'Вес')), findsWidgets);
      expect(t.takeException(), isNull);
    });
  }
}
