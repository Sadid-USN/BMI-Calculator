import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/haptics.dart';
import '../../core/l10n/strings.dart';
import '../../core/widgets/journal_widgets.dart';
import '../../core/widgets/page.dart';
import '../dashboard/dashboard_cubit.dart';
import '../dashboard/dashboard_dock.dart';
import '../dashboard/dashboard_sheets.dart';
import 'reminder_editor.dart';
import 'reminder_service.dart';
export 'reminder_service.dart';

class RemindersPage extends HookWidget {
  const RemindersPage(this.service, {super.key});
  final ReminderService service;
  @override
  Widget build(BuildContext context) {
    final state = context.data;
    final pending = useState<Reminder?>(null);
    final error = useState<Reminder?>(null);
    final scroll = useScrollController();
    Future<void> update(
      Reminder item,
      ReminderSchedule schedule,
      bool enabled,
    ) async {
      if (pending.value != null) return;
      pending.value = item;
      error.value = null;
      try {
        await service.change(
          context.diary,
          item,
          schedule,
          enabled,
          Localizations.localeOf(context).languageCode,
        );
      } catch (_) {
        if (context.mounted) error.value = item;
      } finally {
        if (context.mounted) pending.value = null;
      }
    }

    return HealthPage(
      context.tr('Напоминания'),
      scrollController: scroll,
      bottomNavigationBar: DashboardDock(scroll, tab: DockTab.profile),
      children: [
        for (final item in Reminder.values)
          _ReminderCard(
            item: item,
            schedule: ReminderSchedule.load(item, state.prefs),
            enabled: state.prefs[item.key] == '1',
            busy: pending.value == item,
            failed: error.value == item,
            onChange: pending.value == null
                ? (schedule, enabled) => update(item, schedule, enabled)
                : null,
          ),
        Text(
          context.tr('Нажмите на карточку, чтобы изменить время.'),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.item,
    required this.schedule,
    required this.enabled,
    required this.busy,
    required this.failed,
    required this.onChange,
  });
  final Reminder item;
  final ReminderSchedule schedule;
  final bool enabled, busy, failed;
  final void Function(ReminderSchedule, bool)? onChange;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = switch (item) {
      Reminder.weight => Metric.weight.accent,
      Reminder.water => Metric.water.accent,
      Reminder.meal => Metric.meals.accent,
      Reminder.walk => Metric.weight.accent,
    };
    final tint = colors.brightness == Brightness.dark
        ? accent
        : Color.alphaBlend(Colors.black45, accent);
    final label = context.tr(item.label);
    final times = schedule.times.map((m) => clockLabel(context, m)).join(' · ');
    return Panel(
      Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: item == Reminder.weight
                    ? SvgPicture.asset(
                        'assets/svg/icons/scale.svg',
                        width: 31,
                        height: 31,
                        excludeFromSemantics: true,
                        colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
                      )
                    : Icon(item.icon, color: tint, size: 29),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: heading),
                    const SizedBox(height: 6),
                    Text(
                      '${repeatLabel(context, schedule.weekday)} · $times',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              if (busy)
                const SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Semantics(
                  label: label,
                  child: Switch.adaptive(
                    activeTrackColor: colors.primary,
                    value: enabled,
                    onChanged: onChange == null
                        ? null
                        : (v) {
                            AppHaptics.tap();
                            onChange!(schedule, v);
                          },
                  ),
                ),
            ],
          ),
          if (failed)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  context.tr(
                    'Не удалось настроить уведомление. Проверьте разрешение в настройках телефона.',
                  ),
                  style: TextStyle(color: colors.error),
                ),
              ),
            ),
        ],
      ),
      onTap: AppHaptics.optional(
        onChange == null
            ? null
            : () async {
                final result = await showModalBottomSheet<ReminderSchedule>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  showDragHandle: true,
                  builder: (_) => ReminderEditor(item, schedule),
                );
                if (context.mounted && result != null)
                  onChange!(result, enabled);
              },
      ),
    );
  }
}
