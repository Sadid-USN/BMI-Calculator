import '../../core/sounds.dart';

import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/profile.dart';
import '../../core/theme/roadmap_theme.dart';
import 'goal_target.dart';
import '../../core/widgets/journal_widgets.dart';
import '../../core/widgets/page.dart';
import '../../core/widgets/primary_button.dart';
import '../dashboard/dashboard_sheets.dart';
import '../onboarding/measurement_field.dart';

double? goalProgress(double start, double current, double target) =>
    start == target
    ? null
    : ((current - start) / (target - start)).clamp(0, 1).toDouble();

class GoalsPage extends HookWidget {
  const GoalsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.data;
    final weight = s.profile.kg;
    final selected = useState(s.profile.goal ?? WeightGoal.maintain);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final shot = useAnimationController(
      initialValue: 1,
      duration: const Duration(milliseconds: 880),
    );
    useEffect(() {
      if (reduced) shot.value = 1;
      return null;
    }, [reduced]);
    final saved = selected.value == s.profile.goal;
    final start = saved ? double.tryParse(s.prefs['startWeight'] ?? '') : null;
    final target = double.tryParse(s.prefs['targetWeight'] ?? '');
    final input = useRef(target == null ? '' : display(target));
    final form = useMemoized(GlobalKey<FormState>.new);
    final change = selected.value != WeightGoal.maintain;
    final fraction = start != null && target != null && weight != null
        ? goalProgress(start, weight, target)
        : null;
    return HealthPage(
      context.tr('Моя цель'),
      children: [
        Panel(
          Column(
            children: [
              Row(
                children: [
                  GoalTarget(shot: shot),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr(selected.value.label),
                          style: heading.copyWith(fontSize: 21),
                        ),
                        const SizedBox(height: 5),
                        if (weight == null)
                          TextButton(
                            onPressed: AppHaptics.press(
                              () => context.openPage('Weight'),
                            ),
                            child: Text(context.tr('Сначала добавьте вес')),
                          )
                        else
                          Text(
                            start != null && target != null
                                ? context.tr('Цель · {0} кг', [display(target)])
                                : '${context.tr("Текущий вес")} · ${context.tr("{0} кг", [display(weight)])}',
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (weight != null && start != null && target != null) ...[
                if (fraction != null) ...[
                  const SizedBox(height: 12),
                  _Progress(fraction),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceEvenly,
                    spacing: 18,
                    runSpacing: 12,
                    children: [
                      for (final item in [
                        (context.tr('Старт'), start),
                        (context.tr('Сейчас'), weight),
                        (
                          start == target
                              ? context.tr('Отклонение')
                              : context.tr('Осталось'),
                          fraction == 1 ? 0.0 : (weight - target).abs(),
                        ),
                      ])
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.$1,
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              context.tr('{0} кг', [display(item.$2)]),
                              style: heading,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        for (final g in [WeightGoal.lose, WeightGoal.maintain, WeightGoal.gain])
          _GoalChoice(
            goal: g,
            selected: selected.value == g,
            onTap: () {
              if (!reduced) shot.forward(from: 0);
              AppSounds.play(Cue.arrow);
              if (selected.value != g) {
                FocusScope.of(context).unfocus();
                selected.value = g;
                input.value = g == s.profile.goal && target != null
                    ? display(target)
                    : '';
              }
            },
          ),
        if (change && weight != null)
          Form(
            key: form,
            child: MeasurementField(
              key: ValueKey(selected.value),
              icon: Icons.flag_outlined,
              label: context.tr('Цель'),
              unit: context.tr('кг'),
              initialValue: input.value,
              onChanged: (v) => input.value = v,
              validator: (raw) {
                final value = positiveNumber(raw ?? '');
                if (value == null || value < 1 || value > 1000)
                  return context.tr('Проверьте вес');
                if (value == target && selected.value == s.profile.goal)
                  return null;
                if (selected.value == WeightGoal.lose
                    ? value >= weight
                    : value <= weight)
                  return context.tr(
                    'Цель не соответствует выбранному направлению',
                  );
                return null;
              },
            ),
          ),
        if (weight != null)
          Center(
            child: PrimaryButton(
              label: context.tr('Сохранить цель'),
              onPressed: AppHaptics.press(() {
                if (change && !form.currentState!.validate()) return;
                final value = change ? positiveNumber(input.value) : weight;
                final keep =
                    change &&
                    value == target &&
                    selected.value == s.profile.goal;
                context.diary.commit(
                  settings: {
                    'goal': selected.value.name,
                    'startWeight': (keep ? start ?? weight : weight).toString(),
                    'targetWeight': value.toString(),
                  },
                );
                Navigator.pop(context);
              }),
            ),
          ),
        if (s.profile.goal != null)
          TextButton(
            onPressed: AppHaptics.press(() async {
              if (await confirmDelete(context, context.tr('Удалить цель?')) &&
                  context.mounted) {
                context.diary.commit(
                  settings: {
                    'goal': null,
                    'startWeight': null,
                    'targetWeight': null,
                  },
                );
                Navigator.pop(context);
              }
            }),
            child: Text(context.tr('Удалить цель')),
          ),
      ],
    );
  }
}

extension _GoalLabel on WeightGoal {
  String get label => switch (this) {
    WeightGoal.lose => 'Снизить вес',
    WeightGoal.maintain => 'Поддерживать вес',
    WeightGoal.gain => 'Набрать вес',
  };
}

class _GoalChoice extends StatelessWidget {
  const _GoalChoice({
    required this.goal,
    required this.selected,
    required this.onTap,
  });
  final WeightGoal goal;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = RoadmapTheme.dockLavender(colors.brightness);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? Color.alphaBlend(
                accent.withValues(alpha: .2),
                colors.surfaceContainerLow,
              )
            : colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected ? accent : colors.onSurface.withValues(alpha: .1),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: AppHaptics.press(onTap),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            child: Row(
              children: [
                Icon(switch (goal) {
                  WeightGoal.lose => Icons.trending_down_rounded,
                  WeightGoal.maintain => Icons.trending_flat_rounded,
                  WeightGoal.gain => Icons.trending_up_rounded,
                }, color: accent),
                const SizedBox(width: 12),
                Expanded(child: Text(context.tr(goal.label), style: heading)),
                const SizedBox(width: 8),
                Icon(
                  selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                  color: selected ? accent : colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress(this.fraction);
  final double fraction;
  @override
  Widget build(BuildContext context) {
    final accent = RoadmapTheme.dockLavender(Theme.of(context).brightness);
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: fraction),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 680),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => LinearProgressIndicator(
            value: value,
            minHeight: 12,
            color: accent,
            backgroundColor: accent.withValues(alpha: .2),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          fraction == 1
              ? context.tr('Цель достигнута')
              : '${(fraction * 100).floor()}%',
        ),
      ],
    );
  }
}
