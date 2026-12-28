import 'package:bmi_calculate/core/theme/field_style.dart';
import 'package:bmi_calculate/core/widgets/primary_button.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:bmi_calculate/core/l10n/local_digits.dart';
import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../journal.dart';
import '../../features/dashboard/dashboard_cubit.dart';
import '../../features/dashboard/dashboard_sheets.dart';
import 'page.dart';
import 'history_plot.dart';
import '../../features/weight/weight_overview.dart';

extension DiaryContext on BuildContext {
  DashboardCubit get diary => read<DashboardCubit>();
  DashboardState get data => watch<DashboardCubit>().state;
  Future<void> openPage(String name) =>
      router.push(PageRouteInfo<DashboardCubit>(name, args: diary));
}

String stamp(DateTime time) => [
  time.day,
  time.month,
  time.year,
].map((n) => n.toString().padLeft(2, '0')).join('.');
Future<bool> confirmDelete(BuildContext context, String title) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: AppHaptics.press(() => Navigator.pop(c, false)),
            child: Text(context.tr('Отмена')),
          ),
          TextButton(
            onPressed: AppHaptics.press(() => Navigator.pop(c, true)),
            child: Text(context.tr('Удалить')),
          ),
        ],
      ),
    ) ??
    false;

class PeriodTabs extends StatelessWidget {
  const PeriodTabs(this.days, {super.key});
  final ValueNotifier<int> days;
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 6,
    children: [
      for (final item in {
        7: context.tr('Неделя'),
        30: context.tr('Месяц'),
        365: context.tr('Год'),
      }.entries)
        ChoiceChip(
          label: Text(item.value),
          selected: days.value == item.key,
          onSelected: (_) {
            AppHaptics.tap();
            days.value = item.key;
          },
        ),
    ],
  );
}

class HistoryChart extends StatelessWidget {
  const HistoryChart(this.rows, this.unit, {super.key});
  final List<Entry> rows;
  final String unit;
  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty)
      return Panel(
        Text(
          context.tr('За этот период записей нет.'),
          textAlign: TextAlign.center,
        ),
      );
    final change = rows.last.amount - rows.first.amount;
    return Panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${display(rows.last.amount)} $unit', style: headline),
          Text(
            rows.length == 1
                ? context.tr('Первый замер')
                : context.tr('{0}{1} {2} за период', [
                    change > 0 ? '+' : '',
                    display(change),
                    unit,
                  ]),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 140,
            width: double.infinity,
            child: CustomPaint(
              painter: HistoryPlot(rows, Theme.of(context).colorScheme.primary),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 22,
            children: [
              Text(stamp(rows.first.time)),
              if (rows.length > 1) Text(stamp(rows.last.time)),
            ],
          ),
        ],
      ),
    );
  }
}

class EntryEditor extends HookWidget {
  const EntryEditor(
    this.kind,
    this.unit, {
    super.key,
    this.entry,
    this.details = const {},
    this.max = 1000,
    this.fieldLabel,
  });
  final String kind, unit;
  final String? fieldLabel;
  final double max;
  final Entry? entry;
  final Map<String, String> details;
  @override
  Widget build(BuildContext context) {
    final date = useState(entry?.time ?? DateTime.now());
    final input = useTextEditingController(
      text: entry == null ? '' : display(entry!.amount),
    );
    final form = useMemoized(GlobalKey<FormState>.new);
    return Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FieldLabel(
            fieldLabel ?? context.tr('Значение'),
            child: TextFormField(
              controller: input,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600),
              decoration: fieldStyle(
                context,
                prefixIcon: Icon(
                  kind == 'weight'
                      ? Icons.monitor_weight_outlined
                      : kind == 'water'
                      ? Icons.water_drop_outlined
                      : Icons.straighten_rounded,
                ),
                suffixText: unit,
              ),
              inputFormatters: const [LocalDigits()],
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (s) {
                final n = double.tryParse((s ?? '').replaceAll(',', '.'));
                return n == null ||
                        !n.isFinite ||
                        n <= 0 ||
                        n > max ||
                        (kind == 'weight' && n < 1)
                    ? context.tr('Проверьте значение')
                    : null;
              },
            ),
          ),
          ListTile(
            leading: const Icon(Icons.calendar_month),
            title: Text(stamp(date.value)),
            onTap: AppHaptics.press(() async {
              final d = await showDatePicker(
                context: context,
                initialDate: date.value,
                firstDate: DateTime(1900),
                lastDate: DateTime.now(),
              );
              if (d != null && context.mounted) {
                final t = date.value;
                date.value = DateTime(d.year, d.month, d.day, t.hour, t.minute);
              }
            }),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            onPressed: AppHaptics.press(() {
              if (!form.currentState!.validate()) return;
              context.diary.commit(
                add: [
                  Entry(
                    kind,
                    date.value,
                    double.parse(input.text.replaceAll(',', '.')),
                    details: entry?.details ?? details,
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

class HistoryPage extends HookWidget {
  const HistoryPage(
    this.kind,
    this.title,
    this.unit, {
    super.key,
    this.selector,
    this.measurementName,
  });
  final String kind, title, unit;
  final Widget? selector;
  final String? measurementName;
  @override
  Widget build(BuildContext context) {
    final state = context.data;
    final days = useState(30);
    final rows = state
        .list(kind)
        .where(
          (e) => !e.time.isBefore(
            DateTime(
              state.day.year,
              state.day.month,
              state.day.day - days.value + 1,
            ),
          ),
        )
        .toList();
    final delta = rows.length < 2 ? null : rows.last.amount - rows.first.amount;
    final format = NumberFormat(
      '0.##',
      Localizations.localeOf(context).languageCode,
    );
    void edit([Entry? e]) => showPanel(
      context,
      e == null ? context.tr('Добавить замер') : context.tr('Изменить замер'),
      EntryEditor(
        kind,
        context.tr(unit),
        entry: e,
        fieldLabel: measurementName,
        details: {
          if (state.profile.meters != null)
            'height': state.profile.meters.toString(),
        },
      ),
    );
    return HealthPage(
      context.tr(title),
      children: [
        ?selector,
        if (kind == 'weight') ...[
          WeightOverview(
            current: state.profile.kg,
            rows: rows,
            days: days,
            onAdd: edit,
            onMeasurements: () => context.openPage('Measurements'),
          ),
        ] else ...[
          PeriodTabs(days),
          if (rows.isEmpty)
            HistoryChart(rows, context.tr(unit))
          else
            MeasurementGraph(
              rows,
              format,
              title: delta == null
                  ? context.tr('Первый замер')
                  : context.tr('{0}{1} {2} за период', [
                      delta > 0 ? '+' : '',
                      format.format(delta),
                      context.tr(unit),
                    ]),
              unit: context.tr(unit),
              accent: Metric.steps.accent,
              height: 122,
            ),
          PrimaryButton(
            onPressed: AppHaptics.press(() => edit()),
            label: context.tr('Добавить замер'),
          ),
        ],
        Text(context.tr('История'), style: heading),
        for (final e in rows.reversed)
          Panel(
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${stamp(e.time)}\n${display(e.amount)} ${context.tr(unit)}',
                  ),
                ),
                IconButton(
                  tooltip: context.tr('Изменить'),
                  onPressed: AppHaptics.press(() => edit(e)),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: context.tr('Удалить'),
                  onPressed: AppHaptics.press(() async {
                    if (await confirmDelete(
                          context,
                          context.tr('Удалить замер?'),
                        ) &&
                        context.mounted)
                      context.diary.commit(remove: [e.id]);
                  }),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

double? numeric(String value) {
  final n = double.tryParse(value.trim().replaceAll(',', '.'));
  return n != null && n.isFinite ? n : null;
}

class NumberField extends StatelessWidget {
  const NumberField(
    this.controller,
    this.title, {
    super.key,
    this.min = .01,
    this.max = 100000,
    this.optional = false,
    this.whole = false,
    this.decoration,
  });
  final TextEditingController controller;
  final String title;
  final double min, max;
  final bool optional, whole;
  final InputDecoration? decoration;
  @override
  Widget build(BuildContext context) => FieldLabel(
    title,
    child: TextFormField(
      controller: controller,
      inputFormatters: const [LocalDigits()],
      keyboardType: TextInputType.numberWithOptions(decimal: !whole),
      decoration: decoration ?? fieldStyle(context),
      validator: (s) {
        if (optional && (s ?? '').trim().isEmpty) return null;
        final n = numeric(s ?? '');
        return n == null || n < min || n > max || (whole && n % 1 != 0)
            ? context.tr('Проверьте значение')
            : null;
      },
    ),
  );
}

class TargetButton extends StatelessWidget {
  const TargetButton(this.metric, {super.key});
  final Metric metric;
  @override
  Widget build(BuildContext context) {
    final target = context.data.targets[metric];
    return IconButton(
      icon: const Icon(Icons.flag_outlined),
      tooltip: target == null
          ? context.tr('Задать цель')
          : context.tr('Изменить цель'),
      onPressed: AppHaptics.press(() => showTarget(context, metric)),
    );
  }
}

class _TargetField extends HookWidget {
  const _TargetField(this.metric, this.target);
  final Metric metric;
  final double? target;
  @override
  Widget build(BuildContext context) {
    final input = useTextEditingController(text: target?.round().toString());
    useListenable(input);
    final key = useMemoized(GlobalKey<FormState>.new);
    return Form(
      key: key,
      child: Column(
        children: [
          if (metric == Metric.water) ...[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (final option in const {
                  2000: 'Женщины',
                  2500: 'Мужчины',
                }.entries)
                  ChoiceChip(
                    label: Text(
                      '${context.tr(option.value)} · ${context.tr("{0} л", [NumberFormat("0.#", Localizations.localeOf(context).languageCode).format(option.key / 1000)])}',
                    ),
                    selected: input.text == option.key.toString(),
                    onSelected: (_) {
                      AppHaptics.tap();
                      input.text = option.key.toString();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              context.tr(
                'Ориентиры EFSA для взрослых учитывают воду из еды и всех напитков. Выберите личную цель.',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
          ],
          NumberField(
            input,
            metric == Metric.water
                ? context.tr('Количество воды')
                : context.tr(metric.unit),
            decoration: metric == Metric.water
                ? fieldStyle(
                    context,
                    hintText: '—',
                    prefixIcon: Icon(metric.icon),
                    suffixIcon: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(context.tr(metric.unit)),
                      ),
                    ),
                  )
                : null,
            whole: true,
            max: metric.max.toDouble(),
            optional: true,
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            onPressed: AppHaptics.press(() {
              if (key.currentState!.validate()) {
                context.diary.commit(
                  settings: {metric.name: numeric(input.text)?.toString()},
                );
                Navigator.pop(context);
              }
            }),
            label: context.tr('Сохранить'),
          ),
        ],
      ),
    );
  }
}

class EntryRow extends StatelessWidget {
  const EntryRow(this.entry, this.title, {super.key, this.onEdit});
  final Entry entry;
  final String title;
  final VoidCallback? onEdit;
  @override
  Widget build(BuildContext context) => Panel(
    Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: heading),
              Text(
                '${stamp(entry.time)} · ${TimeOfDay.fromDateTime(entry.time).format(context)}',
              ),
            ],
          ),
        ),
        if (onEdit != null)
          IconButton(
            tooltip: context.tr('Изменить'),
            onPressed: AppHaptics.optional(onEdit),
            icon: const Icon(Icons.edit_outlined),
          ),
        IconButton(
          tooltip: context.tr('Удалить'),
          onPressed: AppHaptics.press(() async {
            if (await confirmDelete(context, context.tr('Удалить запись?')) &&
                context.mounted)
              context.diary.commit(remove: [entry.id]);
          }),
          icon: const Icon(Icons.delete_outline),
        ),
      ],
    ),
  );
}

void showTarget(BuildContext context, Metric metric) {
  showPanel(
    context,
    context.tr('Цель на день'),
    _TargetField(metric, context.diary.state.targets[metric]),
  );
}
