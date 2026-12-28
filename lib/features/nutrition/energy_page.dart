import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/roadmap_theme.dart';
import '../../core/widgets/journal_widgets.dart';
import '../onboarding/measurement_field.dart';
import '../../core/widgets/page.dart';
import '../../core/widgets/primary_button.dart';
import '../dashboard/dashboard_sheets.dart';
import '../dashboard/dashboard_cubit.dart';

typedef Energy = ({double rest, double daily});
Energy? estimate(double kg, double cm, int age, bool male, double pal) {
  if (age < 19 ||
      age > 78 ||
      !kg.isFinite ||
      !cm.isFinite ||
      !pal.isFinite ||
      kg <= 0 ||
      cm <= 0 ||
      pal < 1.4 ||
      pal > 2.5)
    return null;
  final rest = 10 * kg + 6.25 * cm - 5 * age + (male ? 5 : -161);
  return rest <= 0 || !rest.isFinite ? null : (rest: rest, daily: rest * pal);
}

enum _Activity {
  sedentary('Сидячая', 1.4, Icons.chair_outlined),
  light('Лёгкая', 1.6, Icons.directions_walk_rounded),
  moderate('Умеренная', 1.8, Icons.directions_bike_rounded),
  high('Высокая', 2.0, Icons.directions_run_rounded);

  const _Activity(this.label, this.factor, this.icon);
  final String label;
  final double factor;
  final IconData icon;
}

class EnergyPage extends HookWidget {
  const EnergyPage({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.data.profile;
    final height = useRef(p.meters == null ? '' : display(p.meters! * 100));
    final weight = useRef(p.kg == null ? '' : display(p.kg));
    final age = useRef(p.age?.toString() ?? '');
    final male = useState<bool?>(null);
    final activity = useState<_Activity?>(null);
    final result = useState<Energy?>(null);
    final form = useMemoized(GlobalKey<FormState>.new);
    final summary = useMemoized(GlobalKey.new);
    final warning = useState<String?>(null);

    void reset() {
      result.value = null;
      warning.value = null;
    }

    void calculate() {
      FocusScope.of(context).unfocus();
      final valid = form.currentState!.validate();
      if (!valid) {
        warning.value = null;
      } else if (male.value == null || activity.value == null) {
        warning.value = male.value == null
            ? context.tr('Выберите пол')
            : context.tr('Выберите уровень активности');
        return;
      } else {
        result.value = estimate(
          numeric(weight.value)!,
          numeric(height.value)!,
          int.parse(age.value.trim()),
          male.value!,
          activity.value!.factor,
        );
        warning.value = result.value == null
            ? context.tr('Проверьте рост, вес и возраст')
            : null;
        if (result.value == null) return;
      }
      final reduced = MediaQuery.disableAnimationsOf(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = valid ? summary.currentContext : form.currentContext;
        if (target != null)
          Scrollable.ensureVisible(
            target,
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
      });
    }

    return HealthPage(
      context.tr('Расход энергии'),
      action: IconButton(
        tooltip: context.tr('Как считается расход'),
        icon: const Icon(Icons.info_outline_rounded),
        onPressed: AppHaptics.press(() {
          FocusScope.of(context).unfocus();
          showModalBottomSheet<void>(
            context: context,
            useSafeArea: true,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) => const _Explanation(),
          );
        }),
      ),
      children: [
        _Summary(key: summary, result: result.value),
        Form(
          key: form,
          onChanged: reset,
          child: Column(
            children: [
              MeasurementField(
                label: context.tr('Рост'),
                unit: context.tr('см'),
                icon: Icons.height_rounded,
                initialValue: height.value,
                onChanged: (v) => height.value = v,
                validator: (s) => _check(context, s, 300),
              ),
              const SizedBox(height: 10),
              MeasurementField(
                label: context.tr('Вес'),
                unit: context.tr('кг'),
                icon: Icons.monitor_weight_outlined,
                initialValue: weight.value,
                onChanged: (v) => weight.value = v,
                validator: (s) => _check(context, s, 1000),
              ),
              const SizedBox(height: 10),
              MeasurementField(
                label: context.tr('Возраст'),
                unit: context.tr('лет'),
                icon: Icons.calendar_today_rounded,
                integer: true,
                initialValue: age.value,
                onChanged: (v) => age.value = v,
                validator: (s) {
                  final years = int.tryParse(s?.trim() ?? '') ?? 0;
                  return years >= 19 && years <= 78
                      ? null
                      : context.tr('Укажите возраст от 19 до 78 лет');
                },
              ),
            ],
          ),
        ),
        _SexSelector(
          selected: male.value,
          onSelect: (v) {
            FocusScope.of(context).unfocus();
            if (male.value != v) {
              reset();
              male.value = v;
            }
          },
        ),
        _ActivitySelector(
          selected: activity.value,
          onSelect: (v) {
            if (activity.value != v) {
              reset();
              activity.value = v;
            }
          },
        ),
        if (warning.value case final message?)
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        Center(
          child: PrimaryButton(
            label: context.tr('Рассчитать'),
            onPressed: AppHaptics.press(calculate),
          ),
        ),
      ],
    );
  }

  static String? _check(BuildContext context, String? raw, int max) {
    final n = numeric(raw ?? '');
    return n == null || n < 1 || n > max
        ? context.tr('Введите число от 1 до {0}', [max])
        : null;
  }
}

class _Summary extends StatelessWidget {
  const _Summary({super.key, required this.result});
  final Energy? result;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final value = result;
    return Semantics(
      liveRegion: true,
      child: Panel(
        Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  color: Metric.energy.accent,
                  size: 21,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    context.tr('За сутки'),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              value == null
                  ? context.tr('— ккал')
                  : context.tr('≈ {0} ккал', [value.daily.round()]),
              style: headline,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 5),
            Text(
              value == null
                  ? context.tr('Для взрослых от 19 до 78 лет')
                  : context.tr('В покое ≈ {0} ккал', [value.rest.round()]),
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}

class _SexSelector extends StatelessWidget {
  const _SexSelector({required this.selected, required this.onSelect});
  final bool? selected;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final large = MediaQuery.textScalerOf(context).scale(16) > 21;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Flex(
          direction: large ? Axis.vertical : Axis.horizontal,
          children: [
            for (final m in [false, true])
              Flexible(
                flex: large ? 0 : 1,
                fit: large ? FlexFit.loose : FlexFit.tight,
                child: Semantics(
                  selected: selected == m,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: const StadiumBorder(),
                      backgroundColor: selected == m
                          ? RoadmapTheme.action
                          : Colors.transparent,
                      foregroundColor: selected == m
                          ? Colors.white
                          : colors.onSurface,
                    ),
                    onPressed: AppHaptics.press(() => onSelect(m)),
                    child: Text(
                      m ? context.tr('Мужской') : context.tr('Женский'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActivitySelector extends StatelessWidget {
  const _ActivitySelector({required this.selected, required this.onSelect});
  final _Activity? selected;
  final ValueChanged<_Activity> onSelect;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Panel(
      Row(
        children: [
          Icon(
            selected?.icon ?? Icons.directions_walk_rounded,
            color: colors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              children: [
                Text(
                  context.tr('Активность'),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
                ),
                Text(
                  selected != null
                      ? context.tr(selected!.label)
                      : context.tr('Выбрать'),
                  style: TextStyle(
                    fontSize: 17,
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.keyboard_arrow_down_rounded),
        ],
      ),
      onTap: AppHaptics.press(() async {
        FocusScope.of(context).unfocus();
        final next = await showModalBottomSheet<_Activity>(
          context: context,
          showDragHandle: true,
          useSafeArea: true,
          isScrollControlled: true,
          builder: (context) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
              child: Column(
                children: [
                  Text(context.tr('Активность за день'), style: heading),
                  const SizedBox(height: 12),
                  for (final level in _Activity.values)
                    ListTile(
                      leading: Icon(level.icon),
                      title: Text(context.tr(level.label)),
                      selected: selected == level,
                      trailing: selected == level
                          ? const Icon(Icons.check_rounded)
                          : null,
                      onTap: AppHaptics.press(
                        () => Navigator.pop(context, level),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
        if (next != null && context.mounted) onSelect(next);
      }),
    );
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation();
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('Как считается расход'), style: heading),
          SizedBox(height: 16),
          Text(
            context.tr(
              'Расход в покое оценивается по формуле Миффлина — Сан Жеора с учётом роста, веса, возраста и пола.',
            ),
          ),
          SizedBox(height: 12),
          Text(
            context.tr(
              'Чтобы оценить расход за сутки, мы умножаем расход в покое на коэффициент активности.',
            ),
          ),
          SizedBox(height: 12),
          Text(
            context.tr(
              'Сидячая ×1,4  ·  Лёгкая ×1,6\nУмеренная ×1,8  ·  Высокая ×2,0',
            ),
          ),
          SizedBox(height: 16),
          Text(
            context.tr(
              'Оценка не задаёт цель питания. Расчёт предназначен для взрослых 19–78 лет и не применяется при беременности или грудном вскармливании.',
            ),
          ),
        ],
      ),
    ),
  );
}
