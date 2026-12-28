import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoDatePicker,
        CupertinoDatePickerMode,
        CupertinoTheme,
        CupertinoThemeData;
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/haptics.dart';
import '../../core/l10n/strings.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/page.dart';
import 'reminder_service.dart';

String clockLabel(BuildContext context, int minutes) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      alwaysUse24HourFormat: true,
    );

String repeatLabel(BuildContext context, int day) => day == 0
    ? context.tr('Ежедневно')
    : DateFormat.EEEE(Localizations.localeOf(context).languageCode)
          .format(DateTime(2024, 1, day));

class ReminderEditor extends HookWidget {
  const ReminderEditor(this.item, this.initial, {super.key});
  final Reminder item;
  final ReminderSchedule initial;
  @override
  Widget build(BuildContext context) {
    final times = useState([...initial.times]);
    final index = useState(0);
    final day = useState(initial.weekday);
    final value = times.value[index.value];
    final duplicate = times.value.toSet().length != times.value.length;
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr(item.label),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                IconButton(
                  tooltip: context.tr('Отмена'),
                  onPressed: AppHaptics.press(() => Navigator.pop(context)),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Text(context.tr('Повтор'), style: heading)),
                Expanded(
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: day.value,
                    borderRadius: BorderRadius.circular(18),
                    items: [
                      for (int i = 0; i <= 7; i++)
                        DropdownMenuItem(
                          value: i,
                          child: Text(
                            repeatLabel(context, i),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        AppHaptics.tap();
                        day.value = v;
                      }
                    },
                  ),
                ),
              ],
            ),
            if (item == Reminder.water) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final (i, t) in times.value.indexed)
                    InputChip(
                      label: Text(clockLabel(context, t)),
                      selected: i == index.value,
                      showCheckmark: false,
                      onSelected: (_) {
                        AppHaptics.tap();
                        index.value = i;
                      },
                      onDeleted: times.value.length == 1
                          ? null
                          : AppHaptics.press(() {
                              times.value = [...times.value]..removeAt(i);
                              if (index.value >= i && index.value > 0)
                                index.value--;
                            }),
                    ),
                  if (times.value.length < ReminderSchedule.maxTimes)
                    TextButton.icon(
                      onPressed: AppHaptics.press(() {
                        var next = (value + 120) % 1440;
                        while (times.value.contains(next)) {
                          next = (next + 1) % 1440;
                        }
                        times.value = [...times.value, next];
                        index.value = times.value.length - 1;
                      }),
                      icon: const Icon(Icons.add_rounded),
                      label: Text(context.tr('Добавить')),
                    ),
                ],
              ),
            ],
            SizedBox(
              height: 194,
              child: CupertinoTheme(
                data: CupertinoThemeData(brightness: colors.brightness),
                child: CupertinoDatePicker(
                  key: ValueKey((index.value, times.value.length)),
                  mode: CupertinoDatePickerMode.time,
                  use24hFormat: true,
                  initialDateTime: DateTime(
                    2024,
                    1,
                    1,
                    value ~/ 60,
                    value % 60,
                  ),
                  onDateTimeChanged: (d) {
                    times.value = [...times.value]
                      ..[index.value] = d.hour * 60 + d.minute;
                  },
                ),
              ),
            ),
            if (duplicate)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  context.tr('Выберите разное время'),
                  style: TextStyle(color: colors.error),
                ),
              ),
            const SizedBox(height: 10),
            AbsorbPointer(
              absorbing: duplicate,
              child: Opacity(
                opacity: duplicate ? .45 : 1,
                child: PrimaryButton(
                  label: context.tr('Готово'),
                  onPressed: AppHaptics.press(() {
                    if (!duplicate)
                      Navigator.pop(
                        context,
                        ReminderSchedule(
                          [...times.value]..sort(),
                          weekday: day.value,
                        ),
                      );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
