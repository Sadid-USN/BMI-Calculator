import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../core/theme/roadmap_theme.dart';

import 'package:bmi_calculate/core/theme/field_style.dart';
import 'package:bmi_calculate/core/widgets/primary_button.dart';
import 'package:bmi_calculate/core/l10n/local_digits.dart';
import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/journal.dart';
import '../../core/widgets/journal_widgets.dart';
import '../../core/widgets/page.dart';
import '../dashboard/dashboard_cubit.dart';
import '../dashboard/dashboard_sheets.dart';

class ActivityPage extends HookWidget {
  const ActivityPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.data;
    final selected = useState<DateTime?>(null);
    final day = selected.value ?? s.day;
    final steps = s.total('steps', day);
    final target = s.targets[Metric.steps];
    final allDays = useState(false);
    final history = s.list("workout");
    final rows = s.list('workout', date: day);
    final minutes = s.total('workout', day);
    final totals = s.workoutTotals(day);
    final format = NumberFormat(
      '0.##',
      Localizations.localeOf(context).languageCode,
    );
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    void shift(int offset) {
      final date = DateTime(day.year, day.month, day.day + offset);
      allDays.value = false;
      selected.value = date == s.day ? null : date;
    }

    void edit([Entry? e]) =>
        showPanel(context, context.tr('Тренировка'), _Workout(e, day));
    return HealthPage(
      context.tr('Активность'),
      action: const TargetButton(Metric.steps),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: context.tr('Предыдущий день'),
              onPressed: AppHaptics.optional(
                day.isAfter(DateTime(1900)) ? () => shift(-1) : null,
              ),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: TextButton(
                onPressed: AppHaptics.press(() async {
                  final next = await showDatePicker(
                    context: context,
                    initialDate: day,
                    firstDate: DateTime(1900),
                    lastDate: s.day,
                  );
                  if (next != null && context.mounted) {
                    allDays.value = false;
                    selected.value = next == s.day ? null : next;
                  }
                }),
                child: Text(
                  day == s.day ? context.tr('Сегодня') : stamp(day),
                  style: heading,
                ),
              ),
            ),
            IconButton(
              tooltip: context.tr('Следующий день'),
              onPressed: AppHaptics.optional(
                day.isBefore(s.day) ? () => shift(1) : null,
              ),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Panel(
          Column(
            children: [
              Row(
                children: [
                  SvgPicture.asset(
                    'assets/svg/icons/shoe.svg',
                    width: 64,
                    height: 64,
                    excludeFromSemantics: true,
                    colorFilter: dark
                        ? null
                        : const ColorFilter.mode(
                            RoadmapTheme.action,
                            BlendMode.srcIn,
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Metric.steps.format(context, steps),
                          style: headline,
                        ),
                        if (target != null && target > 0)
                          Text(
                            context.tr('из {0}', [
                              Metric.steps.format(context, target),
                            ]),
                            style: TextStyle(color: colors.onSurfaceVariant),
                          )
                        else
                          TextButton(
                            onPressed: AppHaptics.press(
                              () => showTarget(context, Metric.steps),
                            ),
                            child: Text(context.tr('Задать цель')),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (target != null && target > 0) ...[
                const SizedBox(height: 16),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: (steps / target).clamp(0.0, 1.0)),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 720),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 14,
                    borderRadius: BorderRadius.circular(16),
                    color: dark ? RoadmapTheme.blue : RoadmapTheme.action,
                    backgroundColor: colors.surfaceContainerHighest,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TextButton.icon(
                icon: const Icon(Icons.edit_outlined),
                label: Text(context.tr('Записать шаги')),
                onPressed: AppHaptics.press(
                  () => showPanel(
                    context,
                    context.tr('Шаги · {0}', [stamp(day)]),
                    _Steps(day, steps),
                  ),
                ),
              ),
            ],
          ),
        ),
        Panel(
          Column(
            children: [
              for (final item in [
                (
                  Icons.location_on_outlined,
                  context.tr('Дистанция'),
                  totals.km == null
                      ? '—'
                      : '${format.format(totals.km)} ${context.tr("км")}',
                  RoadmapTheme.blue,
                ),
                (
                  Icons.timer_outlined,
                  context.tr('Активное время'),
                  context.tr('{0} мин', [display(minutes)]),
                  Metric.steps.accent,
                ),
                (
                  Icons.local_fire_department_outlined,
                  context.tr('Калории'),
                  totals.kcal == null
                      ? '—'
                      : context.tr('{0} ккал', [format.format(totals.kcal)]),
                  Metric.energy.accent,
                ),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Icon(item.$1, color: dark ? item.$4 : colors.primary),
                      const SizedBox(width: 12),
                      Expanded(flex: 3, child: Text(item.$2)),
                      const SizedBox(width: 8),
                      Flexible(
                        flex: 2,
                        fit: FlexFit.tight,
                        child: Text(
                          item.$3,
                          style: heading,
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        PrimaryButton(
          onPressed: AppHaptics.press(() => edit()),
          label: context.tr('Добавить тренировку'),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              allDays.value
                  ? context.tr('История тренировок')
                  : context.tr('Тренировки за день'),
              style: heading,
            ),
            if (history.length > rows.length || allDays.value)
              TextButton(
                onPressed: AppHaptics.press(
                  () => allDays.value = !allDays.value,
                ),
                child: Text(
                  allDays.value ? context.tr('За день') : context.tr('Все дни'),
                ),
              ),
          ],
        ),
        if ((allDays.value ? history : rows).isEmpty)
          Text(context.tr('Шаги и тренировки вносятся вручную.')),
        for (final e in (allDays.value ? history : rows).reversed)
          EntryRow(
            e,
            context.tr('{0} · {1} мин', [e.label, display(e.amount)]),
            onEdit: () => edit(e),
          ),
      ],
    );
  }
}

class _Workout extends HookWidget {
  const _Workout(this.entry, this.day);
  final DateTime day;
  final Entry? entry;
  @override
  Widget build(BuildContext context) {
    final name = useTextEditingController(text: entry?.label);
    final minutes = useTextEditingController(
      text: entry?.amount.round().toString(),
    );
    final distance = useTextEditingController(text: entry?.details['km']);
    final calories = useTextEditingController(text: entry?.details['kcal']);
    final optionalField = fieldStyle(
      context,
      hintText: context.tr('Необязательно'),
    );
    final key = useMemoized(GlobalKey<FormState>.new);
    return Form(
      key: key,
      child: Column(
        children: [
          TextFormField(
            controller: name,
            decoration: fieldStyle(
              context,
              hintText: context.tr('Вид тренировки'),
            ),
            validator: (v) => (v ?? '').trim().isEmpty
                ? context.tr('Укажите вид тренировки')
                : null,
          ),
          const SizedBox(height: 14),
          NumberField(minutes, context.tr('Минуты'), max: 1440, whole: true),
          const SizedBox(height: 14),
          NumberField(
            distance,
            '${context.tr("Дистанция")}, ${context.tr("км")}',
            decoration: optionalField,
            optional: true,
            min: 0,
          ),
          const SizedBox(height: 14),
          NumberField(
            calories,
            '${context.tr("Калории")}, ${context.tr("ккал")}',
            decoration: optionalField,
            optional: true,
            min: 0,
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            onPressed: AppHaptics.press(() {
              if (!key.currentState!.validate()) return;
              context.diary.commit(
                add: [
                  Entry(
                    'workout',
                    entry?.time ?? context.diary.timeOn(day),
                    numeric(minutes.text)!,
                    label: name.text.trim(),
                    details: {
                      if (numeric(distance.text) case final km?)
                        'km': km.toString(),
                      if (numeric(calories.text) case final kcal?)
                        'kcal': kcal.toString(),
                    },
                    id: entry?.id,
                  ),
                ],
              );
              Navigator.pop(context);
            }),
            label: context.tr('Сохранить'),
          ),
        ],
      ),
    );
  }
}

class _Steps extends HookWidget {
  const _Steps(this.day, this.steps);
  final DateTime day;
  final double steps;
  @override
  Widget build(BuildContext context) {
    final input = useTextEditingController(
      text: steps == 0 ? '' : display(steps),
    );
    final form = useMemoized(GlobalKey<FormState>.new);
    return Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: input,
            inputFormatters: const [LocalDigits()],
            keyboardType: TextInputType.number,
            decoration: fieldStyle(
              context,
              hintText: context.tr('Количество шагов'),
            ),
            validator: (s) {
              final n = int.tryParse(s?.trim() ?? '');
              return n == null || n < 0 || n > Metric.steps.max
                  ? context.tr('От 0 до {0} шагов', [Metric.steps.max])
                  : null;
            },
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            onPressed: AppHaptics.press(() {
              if (!form.currentState!.validate()) return;
              context.diary.saveSteps(day, int.parse(input.text.trim()));
              Navigator.pop(context);
            }),
            label: context.tr('Сохранить'),
          ),
        ],
      ),
    );
  }
}
