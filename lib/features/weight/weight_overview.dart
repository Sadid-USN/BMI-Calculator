import 'package:bmi_calculate/core/widgets/primary_button.dart';

import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/haptics.dart';
import '../../core/journal.dart';
import '../../core/l10n/strings.dart';
import '../../core/widgets/history_plot.dart';
import '../../core/widgets/page.dart';

import '../dashboard/dashboard_cubit.dart';
import '../dashboard/dashboard_sheets.dart';

class WeightOverview extends StatelessWidget {
  const WeightOverview({
    super.key,
    required this.current,
    required this.rows,
    required this.days,
    required this.onAdd,
    required this.onMeasurements,
  });
  final double? current;
  final List<Entry> rows;
  final ValueNotifier<int> days;
  final VoidCallback onAdd, onMeasurements;

  @override
  Widget build(BuildContext context) {
    final format = NumberFormat(
      '0.##',
      Localizations.localeOf(context).languageCode,
    );
    final delta = rows.length > 1 ? rows.last.amount - rows.first.amount : null;
    final unit = context.tr('кг');
    final period = context.tr(switch (days.value) {
      7 => '7 дн.',
      30 => '30 дн.',
      90 => '90 дн.',
      _ => 'Год',
    });
    final currentCard = _Stat(
      context.tr('Текущий вес'),
      current == null ? '—' : '${format.format(current)} $unit',
    );
    final changeCard = _Stat(
      '${context.tr("Изменение")} · $period',
      delta == null
          ? '—'
          : '${delta > 0 ? "+" : ""}${format.format(delta)} $unit',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth < 320 ||
                MediaQuery.textScalerOf(context).scale(16) > 20) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [currentCard, const SizedBox(height: 10), changeCard],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: currentCard),
                  const SizedBox(width: 10),
                  Expanded(child: changeCard),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        if (rows.isEmpty)
          Panel(
            Text(
              context.tr('За этот период записей нет.'),
              textAlign: TextAlign.center,
            ),
          )
        else
          MeasurementGraph(
            rows,
            format,
            title: context.tr('Вес'),
            unit: unit,
            accent: Metric.weight.accent,
          ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, box) {
            final columns =
                box.maxWidth < 330 ||
                    MediaQuery.textScalerOf(context).scale(14) > 17
                ? 2
                : 4;
            return Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final entry in const {
                  7: '7 дн.',
                  30: '30 дн.',
                  90: '90 дн.',
                  365: 'Год',
                }.entries)
                  SizedBox(
                    width: (box.maxWidth - 6 * (columns - 1)) / columns,
                    child: Semantics(
                      selected: days.value == entry.key,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          minimumSize: const Size(0, 46),
                          backgroundColor: days.value == entry.key
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerLow,
                          foregroundColor: days.value == entry.key
                              ? Theme.of(context).colorScheme.onPrimary
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                        onPressed: AppHaptics.press(
                          () => days.value = entry.key,
                        ),
                        child: Text(
                          context.tr(entry.value),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          onPressed: AppHaptics.press(onAdd),
          label: context.tr('Добавить замер'),
        ),
        const SizedBox(height: 6),
        TextButton.icon(
          onPressed: AppHaptics.press(onMeasurements),
          icon: const Icon(Icons.straighten),
          label: Text(context.tr('Замеры тела')),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Panel(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: headline.copyWith(fontSize: 26)),
        ),
      ],
    ),
  );
}
