import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/haptics.dart';
import '../../core/journal.dart';
import '../../core/l10n/strings.dart';
import '../../core/widgets/journal_widgets.dart';
import '../../core/widgets/page.dart';
import '../dashboard/dashboard_cubit.dart';
import '../dashboard/dashboard_sheets.dart';

const _parts = {
  'waist': ('Талия', Icons.straighten_rounded),
  'chest': ('Грудь', Icons.accessibility_new_rounded),
  'hips': ('Бёдра', Icons.accessibility_rounded),
  'arm': ('Рука', Icons.fitness_center_rounded),
  'thigh': ('Бедро', Icons.directions_walk_rounded),
};

class MeasurementsPage extends HookWidget {
  const MeasurementsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final selected = useState('waist');
    final state = context.data;
    final name = context.tr(_parts[selected.value]!.$1);
    final format = NumberFormat(
      '0.##',
      Localizations.localeOf(context).languageCode,
    );
    return HistoryPage(
      selected.value,
      'Замеры тела',
      'см',
      measurementName: name,
      selector: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Panel(
            Column(
              children: [
                for (final part in _parts.entries)
                  _MeasurementRow(
                    label: context.tr(part.value.$1),
                    icon: part.value.$2,
                    active: selected.value == part.key,
                    rows: state.list(part.key),
                    format: format,
                    onTap: () => selected.value = part.key,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(context.tr('Динамика · {0}', [name]), style: heading),
        ],
      ),
    );
  }
}

class _MeasurementRow extends StatelessWidget {
  const _MeasurementRow({
    required this.label,
    required this.icon,
    required this.active,
    required this.rows,
    required this.format,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool active;
  final List<Entry> rows;
  final NumberFormat format;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = colors.brightness == Brightness.dark
        ? Metric.weight.accent
        : colors.primary;
    final change = rows.length < 2
        ? null
        : rows.last.amount - rows[rows.length - 2].amount;
    final radius = BorderRadius.circular(14);
    final value = rows.isEmpty
        ? '—'
        : context.tr('{0} см', [format.format(rows.last.amount)]);
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? accent.withValues(alpha: .14) : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: AppHaptics.press(onTap),
          borderRadius: radius,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                Icon(icon, color: accent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        value,
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (change != null)
                  Expanded(
                    child: Text(
                      context.tr('{0}{1} см', [
                        change > 0 ? '+' : '',
                        format.format(change),
                      ]),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: colors.brightness == Brightness.dark
                            ? Metric.steps.accent
                            : colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(width: 6),
                Icon(
                  active
                      ? Icons.check_circle_rounded
                      : Icons.chevron_right_rounded,
                  size: 18,
                  color: active ? accent : colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
