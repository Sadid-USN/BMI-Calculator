import 'package:bmi_calculate/app/router.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:bmi_calculate/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Dashboard opens each tracker and supports journaling', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final c = DashboardCubit((meters: 1.8, kg: 76, age: 31, goal: null));
    addTearDown(c.close);
    await t.pumpWidget(
      MyApp(
        locale: const Locale('ru'),
        router: AppRouter(model: c),
      ),
    );
    await t.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f.last);
      await t.pumpAndSettle();
      await t.tap(f.last);
      await t.pumpAndSettle();
    }

    Future<void> text(String name) => tap(find.text(name));
    Future<void> back() => tap(find.byTooltip('Назад'));
    await text('Начать');
    expect(find.text('Данные сохраняются на устройстве'), findsNothing);
    await tap(find.byTooltip('Записать вес'));
    await text('Добавить замер');
    await t.enterText(find.byType(TextFormField), '74,5');
    await text('Сохранить');
    expect(c.state.weights.last, 74.5);
    await text('Замеры тела');
    await text('Бёдра');
    expect(find.text('Динамика · Бёдра'), findsOneWidget);
    await text('Добавить замер');
    expect(find.text('Бёдра'), findsNWidgets(2));
    await t.enterText(find.byType(TextFormField), '96,5');
    await text('Сохранить');
    expect(c.state.list('hips').single.amount, 96.5);
    expect(c.state.list('waist'), isEmpty);
    await text('Талия');
    expect(find.text('Динамика · Талия'), findsOneWidget);
    expect(find.text('За этот период записей нет.'), findsOneWidget);
    await back();
    await back();
    await text('Выбрать цель');
    await text('Снизить вес');
    await t.enterText(find.byType(TextFormField), '73');
    await text('Сохранить цель');
    expect(c.state.prefs['targetWeight'], '73.0');
    await text('Калории');
    await text('Женский');
    await text('Активность');
    await text('Лёгкая');
    await text('Рассчитать');
    expect(find.textContaining('В покое ≈'), findsOneWidget);
    await back();
    await text('Шаги');
    await tap(find.byTooltip('Предыдущий день'));
    await text('Записать шаги');
    await t.enterText(find.byType(TextFormField), '3456');
    await text('Сохранить');
    expect(find.text('3456 шагов'), findsOneWidget);
    await tap(find.byTooltip('Следующий день'));
    expect(c.state.values[Metric.steps], isNull);
    await text('Добавить тренировку');
    expect(find.byType(TextFormField).hitTestable(), findsNWidgets(4));
    expect(find.text('Дистанция, км'), findsOneWidget);
    expect(find.text('Калории, ккал'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).first, 'Бег');
    await t.enterText(find.byType(TextFormField).at(1), '20');
    await t.enterText(find.byType(TextFormField).at(2), '3,5');
    await t.enterText(find.byType(TextFormField).at(3), '225');
    await text('Сохранить');
    expect(c.state.list('workout').single.amount, 20);
    expect(find.text('3,5 км'), findsOneWidget);
    expect(find.text('225 ккал'), findsOneWidget);
    await tap(find.byTooltip('Предыдущий день'));
    await text('Все дни');
    expect(find.text('Бег · 20 мин'), findsOneWidget);
    await back();
    await text('Вода');
    await text('250 мл');
    expect(c.state.values[Metric.water], 250);
    await back();
    await text('Питание');
    await text('Добавить еду');
    final fields = find.byType(TextFormField);
    await t.enterText(fields.first, 'Демо');
    await t.enterText(fields.at(1), '50');
    await t.enterText(fields.at(2), '120');
    await text('Добавить');
    expect(c.state.values[Metric.energy], 60);
    await back();
    await tap(find.byTooltip('Аналитика'));
    await text('90 дн.');
    expect(find.text('1 из 90'), findsOneWidget);
    await text('Питание');
    await text('Главная');
    await tap(find.byTooltip('Профиль'));
    await text('Напоминания');
    expect(find.text('Записать вес'), findsOneWidget);
    await text('Записать вес');
    await text('Готово');
    expect(c.state.prefs['reminder.weight.time'], '480');
    expect(c.state.prefs['reminder.weight'], isNull);
    await back();
    await text('Данные и приватность');
    for (final label in [
      'Создать резервную копию',
      'Восстановить данные',
      'Экспортировать отчёт PDF',
      'Удалить все данные',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    await text('Дюймы и фунты');
    await back();
    await text('ИМТ');
    expect(find.textContaining(' lb'), findsOneWidget);
  });
}
