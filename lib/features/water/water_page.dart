import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' show NumberFormat;

import 'liquid_water.dart';

import '../../core/journal.dart';
import '../../core/widgets/journal_widgets.dart';
import '../../core/widgets/page.dart';
import '../dashboard/dashboard_cubit.dart';
import '../dashboard/dashboard_sheets.dart';

class WaterPage extends StatelessWidget {
  const WaterPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.data;
    final value = s.values[Metric.water] ?? 0;
    final saved = s.targets[Metric.water];
    final target = saved != null && saved.isFinite && saved > 0 ? saved : null;
    final progress = value / (target ?? 2500);
    final rows = s.list('water');
    void edit([Entry? entry]) => showPanel(
      context,
      context.tr('Количество воды'),
      EntryEditor('water', context.tr('мл'), entry: entry, max: 100000),
    );
    return HealthPage(
      context.tr('Вода'),
      action: const TargetButton(Metric.water),
      children: [
        const SizedBox(height: 8),
        WaterDial(
          value: _volume(context, value),
          caption: target == null
              ? context.tr('Шкала · {0}', [_volume(context, 2500)])
              : context.tr('из {0}', [_volume(context, target)]),
          fraction: progress,
        ),
        const SizedBox(height: 0),
        const _Portions(),
        Panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (target != null) ...[
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  children: [
                    Text(context.tr('Сегодня'), style: heading),
                    Text('${(progress * 100).floor()}%', style: heading),
                  ],
                ),
                const SizedBox(height: 12),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0)),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 1250),
                  curve: Curves.easeInOutCubic,
                  builder: (_, v, _) => LinearProgressIndicator(
                    value: v,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(12),
                    color: Metric.water.accent,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              TextButton.icon(
                onPressed: AppHaptics.press(() => edit()),
                icon: const Icon(Icons.add),
                label: Text(context.tr('Другой объём')),
              ),
              if (target == null)
                TextButton.icon(
                  onPressed: AppHaptics.press(
                    () => showTarget(context, Metric.water),
                  ),
                  icon: const Icon(Icons.flag_outlined),
                  label: Text(context.tr('Задать цель')),
                ),
            ],
          ),
        ),
        Text(context.tr('История'), style: heading),
        if (rows.isEmpty) Text(context.tr('Добавьте первый стакан воды.')),
        for (final e in rows.reversed)
          EntryRow(
            e,
            context.tr('{0} мл', [display(e.amount)]),
            onEdit: () => edit(e),
          ),
      ],
    );
  }
}

String _volume(BuildContext context, double ml) {
  final liters = ml >= 1000 && ml % 10 == 0;
  final format = NumberFormat(
    '0.##',
    Localizations.localeOf(context).languageCode,
  );
  return context.tr(liters ? '{0} л' : '{0} мл', [
    format.format(liters ? ml / 1000 : ml),
  ]);
}

class _Portions extends StatelessWidget {
  const _Portions();
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns =
          box.maxWidth < 340 || MediaQuery.textScalerOf(context).scale(14) > 17
          ? 2
          : 4;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final ml in [250, 500, 750, 1000])
            SizedBox(
              width: (box.maxWidth - 8 * (columns - 1)) / columns,
              child: WaterPortion(
                ml: ml,
                label: _volume(context, ml.toDouble()),
                onAdd: () => context.diary.addWater(ml),
              ),
            ),
        ],
      );
    },
  );
}
