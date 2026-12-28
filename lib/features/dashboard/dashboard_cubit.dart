import '../../core/journal.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/profile.dart';

enum Metric {
  weight('Вес', 'кг', 1000),
  energy('Калории', 'ккал', 100000),
  water('Вода', 'мл', 100000),
  steps('Шаги', 'шагов', 999999),
  meals('Питание', 'приёмов', 100);

  const Metric(this.label, this.unit, this.max);
  final String label, unit;
  final int max;
  double? parse(String input) {
    if (this != weight && int.tryParse(input.trim()) == null) return null;
    final n = positiveNumber(input);
    if (n == null || n > max || (this == weight && n < 1)) return null;
    return n;
  }
}

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

class DashboardState {
  DashboardState(
    this.day,
    this.prefs,
    this.entries, {
    this.saveFailed = false,
    this.replaced = false,
  });
  final DateTime day;
  final Map<String, String> prefs;
  final List<Entry> entries;
  final bool saveFailed, replaced;
  List<Entry> list(String kind, {DateTime? date}) => entries
      .where(
        (e) => e.kind == kind && (date == null || dayOf(e.time) == dayOf(date)),
      )
      .toList();
  double total(String kind, DateTime date) =>
      list(kind, date: date).fold(0.0, (v, e) => v + e.amount);
  ({double? km, double? kcal}) workoutTotals(DateTime date) {
    double? km, kcal;
    for (final row in list('workout', date: date)) {
      if (row.details.containsKey('km')) km = (km ?? 0) + row.number('km');
      if (row.details.containsKey('kcal'))
        kcal = (kcal ?? 0) + row.number('kcal');
    }
    return (km: km, kcal: kcal);
  }

  late final weights = list('weight').map((e) => e.amount).toList();
  late final Profile profile = (
    meters: double.tryParse(prefs['meters'] ?? ''),
    kg: weights.lastOrNull,
    age: int.tryParse(prefs['age'] ?? ''),
    goal: WeightGoal.values.where((v) => v.name == prefs['goal']).firstOrNull,
  );
  double? get bmi => bmiFor(profile.meters, profile.kg);
  BmiCategory? get category => adultCategory(bmi, profile.age);
  late final targets = {
    for (final m in Metric.values)
      if (double.tryParse(prefs[m.name] ?? '') case final n?) m: n,
  };
  late final values = {
    for (final m in Metric.values)
      if (m != Metric.weight && list(m.name, date: day).isNotEmpty)
        m: total(m.name, day),
    if (list('food', date: day).isNotEmpty) ...{
      Metric.energy: total('food', day),
      Metric.meals: list(
        'food',
        date: day,
      ).map((e) => e.details['meal']).toSet().length.toDouble(),
    },
  };
}

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(
    Profile? profile, {
    DateTime Function()? clock,
    this.journal,
    Snapshot? saved,
  }) : _clock = clock ?? DateTime.now,
       super(
         DashboardState(
           dayOf((clock ?? DateTime.now)()),
           saved?.prefs ?? {},
           saved?.entries ?? [],
         ),
       ) {
    if (profile != null) updateProfile(profile);
  }
  final Journal? journal;
  final DateTime Function() _clock;
  Future<void> pending = Future.value();
  void refreshDay() {
    final now = dayOf(_clock());
    if (state.day != now)
      emit(
        DashboardState(
          now,
          state.prefs,
          state.entries,
          saveFailed: state.saveFailed,
        ),
      );
  }

  // Publish only after the SQLite batch commits, so a failed replacement
  // cannot leave the UI showing data that did not reach storage.
  Future<void> replaceData(Snapshot snapshot, DashboardState expected) async {
    await pending;
    if (!identical(state, expected) || isClosed)
      throw StateError('Diary changed');
    await journal?.save(snapshot);
    emit(
      DashboardState(
        dayOf(_clock()),
        snapshot.prefs,
        snapshot.entries,
        replaced: true,
      ),
    );
  }

  void commit({
    Map<String, String?> settings = const {},
    List<Entry> add = const [],
    Iterable<int> remove = const [],
  }) {
    final prefs = {...state.prefs};
    settings.forEach((k, v) {
      if (v == null) {
        prefs.remove(k);
      } else {
        prefs[k] = v;
      }
    });
    final excluded = {...remove, ...add.map((e) => e.id)};
    final entries =
        [...state.entries.where((e) => !excluded.contains(e.id)), ...add]..sort(
          (a, b) => a.time == b.time
              ? a.id.compareTo(b.id)
              : a.time.compareTo(b.time),
        );
    emit(DashboardState(dayOf(_clock()), prefs, entries));
    if (journal == null) return;
    pending = pending.then((_) async {
      try {
        await journal!.save((prefs: prefs, entries: entries));
      } catch (_) {
        if (!isClosed)
          emit(
            DashboardState(
              state.day,
              state.prefs,
              state.entries,
              saveFailed: true,
            ),
          );
      }
    });
  }

  void updateProfile(Profile p) {
    commit(
      settings: {
        'meters': p.meters?.toString(),
        'age': p.age?.toString(),
        'goal': p.goal?.name,
        if (p.goal != state.profile.goal) ...{
          'startWeight': null,
          'targetWeight': null,
        },
        'started': '1',
      },
      add: [
        if (p.kg != null && state.profile.kg != p.kg)
          Entry(
            'weight',
            _clock(),
            p.kg!,
            details: {if (p.meters != null) 'height': p.meters.toString()},
          ),
      ],
    );
  }

  DateTime timeOn(DateTime day) {
    final now = _clock();
    return DateTime(
      day.year,
      day.month,
      day.day,
      now.hour,
      now.minute,
      now.second,
      now.millisecond,
      now.microsecond,
    );
  }

  void saveSteps(DateTime day, int steps) {
    refreshDay();
    if (dayOf(day).isAfter(state.day) || steps < 0 || steps > Metric.steps.max)
      return;
    commit(
      remove: state.list('steps', date: day).map((e) => e.id),
      add: [Entry('steps', timeOn(day), steps.toDouble())],
    );
  }

  void addWater(int ml) {
    if (ml <= 0 || ml > Metric.water.max) return;
    refreshDay();
    commit(add: [Entry("water", _clock(), ml.toDouble())]);
  }

  void record(Metric metric, double value, {double? target}) {
    refreshDay();
    final kind = metric.name;
    if (metric == Metric.weight) {
      final p = state.profile;
      updateProfile((kg: value, meters: p.meters, age: p.age, goal: p.goal));
      return;
    }
    if (metric == Metric.water) {
      final delta = value - (state.values[metric] ?? 0);
      if (delta < 0) return;
      commit(
        settings: {kind: target?.toString()},
        add: [if (delta > 0) Entry(kind, _clock(), delta)],
      );
      return;
    }
    commit(
      settings: {kind: target?.toString()},
      remove: state.list(kind, date: state.day).map((e) => e.id),
      add: [Entry(kind, _clock(), value)],
    );
  }
}
