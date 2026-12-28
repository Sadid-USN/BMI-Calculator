import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/journal.dart';
import '../../core/profile.dart';
import '../../core/widgets/journal_widgets.dart';
import '../../core/widgets/page.dart';
import '../dashboard/dashboard_cubit.dart';
import '../dashboard/dashboard_dock.dart';
import '../../core/theme/roadmap_theme.dart';
import 'trend_chart.dart';

enum Series {
  weight('Вес', 'кг', 'weight'),
  bmi('ИМТ', '', 'weight'),
  energy('Питание', 'ккал', 'energy'),
  water('Вода', 'мл', 'water'),
  steps('Шаги', 'шагов', 'steps'),
  workout('Тренировки', 'мин', 'workout');

  const Series(this.label, this.unit, this.kind);
  final String label, unit, kind;
}

List<Entry> dailySeries(DashboardState state, Series series, int days) {
  final start = DateTime(
    state.day.year,
    state.day.month,
    state.day.day - days + 1,
  );
  final totals = <DateTime, double>{}, foods = <DateTime, double>{};
  for (final e in state.entries) {
    final day = dayOf(e.time);
    if (day.isBefore(start) || day.isAfter(state.day)) continue;
    if (e.kind == 'food' && series == Series.energy) {
      foods[day] = (foods[day] ?? 0) + e.amount;
      continue;
    }
    if (e.kind != series.kind) continue;
    if (series == Series.bmi) {
      final bmi = bmiFor(e.number('height'), e.amount);
      if (bmi != null) totals[day] = bmi;
    } else if (series == Series.weight) {
      totals[day] = e.amount;
    } else {
      totals[day] = (totals[day] ?? 0) + e.amount;
    }
  }
  totals.addAll(foods);
  return [
    for (final day in totals.keys.toList()..sort())
      Entry(series.kind, day, totals[day]!),
  ];
}

class AnalyticsPage extends HookWidget {
  const AnalyticsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final series = useState(Series.weight);
    final days = useState(30);
    final rows = dailySeries(context.data, series.value, days.value);
    final scroll = useScrollController();
    final unit = context.tr(series.value.unit);
    final format = NumberFormat.decimalPattern(
      Localizations.localeOf(context).languageCode,
    )..maximumFractionDigits = 2;
    String displayValue(double n) => '${format.format(n)} $unit'.trimRight();
    return HealthPage(
      context.tr('Аналитика'),
      scrollController: scroll,
      bottomNavigationBar: DashboardDock(scroll, tab: DockTab.analytics),
      children: [
        _Filters(
          options: {
            for (final item in Series.values) item: context.tr(item.label),
          },
          selection: series,
          columns: 3,
        ),
        _Filters(
          options: {
            7: context.tr('7 дн.'),
            30: context.tr('30 дн.'),
            90: context.tr('90 дн.'),
            365: context.tr('Год'),
          },
          selection: days,
          columns: 4,
        ),
        if (rows.isEmpty)
          Panel(
            Text(
              context.tr('За этот период записей нет.'),
              textAlign: TextAlign.center,
            ),
          )
        else ...[
          TrendChart(
            key: ValueKey((series.value, days.value)),
            rows: rows,
            title: context.tr('Динамика · {0}', [
              context.tr(series.value.label),
            ]),
            format: format,
            unit: unit,
          ),
          Panel(
            Wrap(
              alignment: WrapAlignment.spaceAround,
              runSpacing: 12,
              spacing: 16,
              children: [
                for (final item in [
                  (
                    context.tr('Среднее'),
                    displayValue(
                      rows.fold<double>(0, (v, e) => v + e.amount) /
                          rows.length,
                    ),
                  ),
                  (
                    context.tr('Дней с записями'),
                    context.tr('{0} из {1}', [rows.length, days.value]),
                  ),
                ])
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.$1,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(item.$2, style: heading),
                    ],
                  ),
              ],
            ),
          ),
          Text(context.tr('По дням'), style: heading),
          for (final e in rows.reversed)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              children: [
                Text(
                  MaterialLocalizations.of(context).formatMediumDate(e.time),
                ),
                Text(displayValue(e.amount), style: heading),
              ],
            ),
        ],
      ],
    );
  }
}

class _Filters<T> extends StatelessWidget {
  const _Filters({
    required this.options,
    required this.selection,
    required this.columns,
  });
  final Map<T, String> options;
  final ValueNotifier<T> selection;
  final int columns;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final scale = MediaQuery.textScalerOf(context).scale(14);
        final count = scale > 24
            ? 1
            : scale > 18 || box.maxWidth < 315
            ? 2
            : columns;
        final items = options.entries.toList();
        return Material(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(
              children: [
                for (int i = 0; i < items.length; i += count)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final item in items.skip(i).take(count))
                          Expanded(
                            child: Semantics(
                              selected: item.key == selection.value,
                              button: true,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: AppHaptics.press(
                                  () => selection.value = item.key,
                                ),
                                child: AnimatedContainer(
                                  duration: reduced
                                      ? Duration.zero
                                      : const Duration(milliseconds: 180),
                                  alignment: Alignment.center,
                                  constraints: const BoxConstraints(
                                    minHeight: 46,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    color: item.key == selection.value
                                        ? RoadmapTheme.action
                                        : Colors.transparent,
                                    border: Border.all(
                                      color: item.key == selection.value
                                          ? RoadmapTheme.blue.withValues(
                                              alpha: .65,
                                            )
                                          : Colors.transparent,
                                    ),
                                  ),
                                  child: Text(
                                    item.value,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: item.key == selection.value
                                          ? Colors.white
                                          : colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
