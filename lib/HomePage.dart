import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'core/profile.dart';
import 'features/bmi/calculator_cubit.dart';
import 'features/bmi/calculator_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    this.profile,
    this.onCalculated,
    this.imperial = false,
  });
  final bool imperial;
  final Profile? profile;
  final ValueChanged<Profile>? onCalculated;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CalculatorCubit(profile, imperial: imperial),
    child: CalculatorPage(onCalculated: onCalculated),
  );
}
