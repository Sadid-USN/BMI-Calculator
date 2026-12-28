import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/profile.dart';

enum Stage { overview, measurements, goal }

typedef SetupState = ({Stage stage, bool imperial, WeightGoal? goal});

class OnboardingCubit extends Cubit<SetupState> {
  OnboardingCubit()
    : super((stage: Stage.overview, imperial: false, goal: null));

  bool get imperial => state.imperial;
  String height = '', weight = '', age = '';
  void select(WeightGoal? value) =>
      emit((stage: state.stage, imperial: imperial, goal: value));

  String? validateMeasurement(String? value, {required bool isHeight}) {
    if (value == null || value.trim().isEmpty) return null;
    final n = positiveNumber(value);
    if (n == null) return 'Введите положительное число';
    final metric =
        n * (isHeight ? (imperial ? 2.54 : 1) : (imperial ? 0.45359237 : 1));
    if (metric < 1 || metric > (isHeight ? 300 : 1000))
      return 'Проверьте значение и единицы';
    return null;
  }

  String? validateAge(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final years = int.tryParse(value.trim()) ?? 0;
    return years >= 1 && years <= 130 ? null : 'Проверьте возраст';
  }

  void switchUnits(bool useImperial) {
    if (imperial == useImperial) return;
    String convert(String value, double factor) {
      final n = positiveNumber(value);
      if (n == null) return value;
      return double.parse(
        (useImperial ? n / factor : n * factor).toStringAsFixed(4),
      ).toString();
    }

    height = convert(height, 2.54);
    weight = convert(weight, .45359237);
    emit((stage: state.stage, imperial: useImperial, goal: state.goal));
  }

  double? _metric(String raw, double factor) {
    final value = positiveNumber(raw);
    return value == null
        ? null
        : double.parse((value * factor).toStringAsFixed(6));
  }

  Profile get profile => (
    meters: _metric(height, imperial ? 0.0254 : .01),
    kg: _metric(weight, imperial ? 0.45359237 : 1),
    age: int.tryParse(age.trim()),
    goal: state.goal,
  );

  void _move(int offset) {
    final index = state.stage.index + offset;
    if (index >= 0 && index < Stage.values.length)
      emit((stage: Stage.values[index], imperial: imperial, goal: state.goal));
  }

  void next() => _move(1);
  void back() => _move(-1);
}
