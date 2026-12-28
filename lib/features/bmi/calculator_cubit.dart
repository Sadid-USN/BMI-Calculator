import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/profile.dart';

enum Measurement {
  height,
  weight;

  String get label => this == height ? 'Рост' : 'Вес';
  String unit(bool imperial) =>
      this == height ? (imperial ? '″' : 'см') : (imperial ? 'lb' : 'кг');
  double factor(bool imperial) =>
      this == height ? (imperial ? 0.0254 : 0.01) : (imperial ? 0.45359237 : 1);
  double get minSI => this == height ? 0.01 : 1;
  double get maxSI => this == height ? 3 : 1000;
  double get initialSI => this == height ? 1.7 : 70;
  double? read(Profile profile) => this == height ? profile.meters : profile.kg;

  String format(double value) => value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'\.?0+$'), '')
      .replaceAll('.', ',');

  String? validate(String? raw, bool imperial) {
    final number = positiveNumber(raw ?? '');
    if (number == null) return 'Введите положительное число';
    final metric = number * factor(imperial);
    if (metric < minSI || metric > maxSI) return 'Проверьте значение и единицы';
    return null;
  }
}

class CalculatorState {
  const CalculatorState(
    this.profile, {
    this.imperial = false,
    this.submitted = false,
  });
  final Profile profile;
  final bool imperial, submitted;
  double? get result => submitted ? bmiFor(profile.meters, profile.kg) : null;
  bool missing(Measurement field) => submitted && field.read(profile) == null;
  String? text(Measurement field) {
    final value = field.read(profile);
    return value == null ? null : field.format(value / field.factor(imperial));
  }
}

class CalculatorCubit extends Cubit<CalculatorState> {
  CalculatorCubit(Profile? profile, {bool imperial = false})
    : super(
        CalculatorState(
          profile ?? (meters: null, kg: null, age: null, goal: null),
          imperial: imperial,
        ),
      );
  void units(bool imperial) {
    if (imperial != state.imperial) {
      emit(
        CalculatorState(
          state.profile,
          imperial: imperial,
          submitted: state.submitted,
        ),
      );
    }
  }

  void setMeasurement(Measurement field, String raw) {
    if (field.validate(raw, state.imperial) != null || state.text(field) == raw)
      return;
    final value = double.parse(
      (positiveNumber(raw)! * field.factor(state.imperial)).toStringAsFixed(8),
    );
    final p = state.profile;
    emit(
      CalculatorState((
        meters: field == Measurement.height ? value : p.meters,
        kg: field == Measurement.weight ? value : p.kg,
        age: p.age,
        goal: p.goal,
      ), imperial: state.imperial),
    );
  }

  void clear() {
    final p = state.profile;
    emit(
      CalculatorState((
        meters: null,
        kg: null,
        age: p.age,
        goal: p.goal,
      ), imperial: state.imperial),
    );
  }

  Profile? calculate() {
    emit(
      CalculatorState(state.profile, imperial: state.imperial, submitted: true),
    );
    return state.result == null ? null : state.profile;
  }
}
