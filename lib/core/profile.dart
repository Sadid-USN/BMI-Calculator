enum WeightGoal { maintain, lose, gain }

typedef Profile = ({double? meters, double? kg, int? age, WeightGoal? goal});

double? positiveNumber(String value) {
  final text = value.trim().replaceAll(',', '.');
  if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(text)) return null;
  final parsed = double.tryParse(text);
  return parsed != null && parsed.isFinite && parsed > 0 ? parsed : null;
}

double? bmiFor(double? meters, double? kg) {
  if (meters == null || kg == null || meters <= 0 || kg <= 0) return null;
  final result = kg / (meters * meters);
  return result.isFinite && result > 0 ? result : null;
}

enum BmiCategory { underweight, healthy, overweight, obesity }

BmiCategory? adultCategory(double? bmi, int? age) {
  if (bmi == null || age == null || age < 20 || age > 130) return null;
  return switch (bmi) {
    < 18.5 => BmiCategory.underweight,
    < 25 => BmiCategory.healthy,
    < 30 => BmiCategory.overweight,
    _ => BmiCategory.obesity,
  };
}
