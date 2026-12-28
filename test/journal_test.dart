import 'package:timezone/timezone.dart' as tz;
import 'package:bmi_calculate/features/reminders/reminders_page.dart';
import 'package:bmi_calculate/features/analytics/analytics_page.dart';
import 'package:bmi_calculate/features/goals/goals_page.dart';
import 'package:bmi_calculate/features/nutrition/energy_page.dart';
import 'package:bmi_calculate/features/nutrition/add_food.dart';
import 'package:bmi_calculate/core/journal.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Changing water total preserves previous portions', () {
    final c = DashboardCubit(null);
    addTearDown(c.close);
    c.record(Metric.water, 150);
    c.record(Metric.water, 400);
    c.record(Metric.water, 400, target: 2000);
    expect(c.state.list('water').map((e) => e.amount), [150, 250]);
    expect(c.state.targets[Metric.water], 2000);
  });
  test('Daily reminder rolls to tomorrow if time has passed', () {
    final now = tz.TZDateTime(tz.UTC, 2026, 12, 31, 14);
    expect(nextAlert(now, 8 * 60), tz.TZDateTime(tz.UTC, 2027, 1, 1, 8));
    expect(nextAlert(now, 16 * 60), tz.TZDateTime(tz.UTC, 2026, 12, 31, 16));
  });
  test('Analytics aggregates dated rows and excludes missing days', () {
    final c = DashboardCubit(null);
    addTearDown(c.close);
    final d = c.state.day;
    c.commit(
      add: [
        Entry('water', d, 150),
        Entry('water', d, 250),
        Entry('water', d.subtract(const Duration(days: 8)), 100),
      ],
    );
    expect(dailySeries(c.state, Series.water, 7).single.amount, 400);
    expect(dailySeries(c.state, Series.water, 30).length, 2);
  });
  test('Progress supports all three directions', () {
    expect(goalProgress(80, 75, 70), .5);
    expect(goalProgress(60, 66, 65), 1);
    expect(goalProgress(60, 55, 65), 0);
    expect(goalProgress(70, 71, 70), null);
  });
  test('Measurements remain independent of weight and each other', () {
    final c = DashboardCubit(null);
    addTearDown(c.close);
    c.commit(
      add: [
        Entry('waist', DateTime.now(), 80),
        Entry('hips', DateTime.now(), 95),
      ],
    );
    expect(c.state.list('waist').single.amount, 80);
    expect(c.state.weights, isEmpty);
  });
  test('Workout details preserve missing values and sum by day', () {
    final today = DateTime(2026, 12, 27);
    final yesterday = DateTime(2026, 12, 26);
    final state = DashboardState(today, {}, [
      Entry('workout', today, 10, details: {'km': '1.25', 'kcal': '75'}),
      Entry('workout', today, 15, details: {'km': '2'}),
      Entry('workout', yesterday, 5, details: {'kcal': '0'}),
      Entry('food', today, 250),
    ]);
    expect(state.workoutTotals(today), (km: 3.25, kcal: 75.0));
    expect(state.workoutTotals(yesterday), (km: null, kcal: 0.0));
  });
  test('Activity totals do not mix steps and minutes', () {
    final c = DashboardCubit(null);
    addTearDown(c.close);
    c.record(Metric.steps, 5000);
    c.commit(
      add: [
        Entry('workout', DateTime.now(), 20),
        Entry('workout', DateTime.now(), 40),
      ],
    );
    expect(c.state.total('workout', c.state.day), 60);
    expect(c.state.values[Metric.steps], 5000);
  });
  test('Water additions and undo retain daily goal', () {
    final c = DashboardCubit(null);
    addTearDown(c.close);
    c.record(Metric.water, 250, target: 1700);
    final e = Entry('water', DateTime.now(), 150);
    c.commit(add: [e]);
    expect(c.state.values[Metric.water], 400);
    c.commit(remove: [e.id]);
    expect(c.state.values[Metric.water], 250);
    expect(c.state.targets[Metric.water], 1700);
  });
  test('Mifflin equation and applicability', () {
    expect(estimate(70, 180, 30, true, 1.6)!.rest, 1680);
    expect(estimate(70, 180, 30, false, 1.6)!.daily, closeTo(1514 * 1.6, .01));
    expect(estimate(70, 180, 18, false, 1.6), isNull);
    expect(estimate(70, 180, 79, false, 1.6), isNull);
  });
  test('Portions scale only supplied nutrients', () {
    final d = DateTime(2026);
    final item = portion(
      Entry('product', d, 100, details: {'Белки': '10'}),
      150,
      'Обед',
      d,
    );
    expect(item.amount, 150);
    expect(item.number('Белки'), 15);
    expect(item.details.containsKey('Жиры'), false);
  });
  test('Food totals use separate meals and dates', () {
    final c = DashboardCubit(null);
    addTearDown(c.close);
    final d = c.state.day;
    c.commit(
      add: [
        for (final v in [30.0, 20.0])
          Entry('food', d, v, details: {'meal': 'Обед'}),
        Entry('food', DateTime(2001), 100),
      ],
    );
    expect(c.state.values[Metric.meals], 1);
    expect(c.state.values[Metric.energy], 50);
  });
  test('Edit and delete dated measurements in chronological order', () {
    final c = DashboardCubit(null);
    addTearDown(c.close);
    final first = Entry('weight', DateTime(2026), 77);
    final last = Entry('weight', DateTime(2026, 2), 74);
    c.commit(add: [last, first]);
    expect(c.state.weights, [77, 74]);
    c.commit(add: [Entry('weight', last.time, 75, id: last.id)]);
    expect(c.state.profile.kg, 75);
    c.commit(remove: [last.id]);
    expect(c.state.profile.kg, 77);
  });
}
