import 'package:bmi_calculate/core/widgets/primary_button.dart';
import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/journal_widgets.dart';
import '../../core/widgets/page.dart';
import '../dashboard/dashboard_cubit.dart';
import '../dashboard/dashboard_sheets.dart';

const meals = ['Завтрак', 'Обед', 'Ужин', 'Перекус'];
const macros = ['Белки', 'Углеводы', 'Жиры'];

class DiaryPage extends HookWidget {
  const DiaryPage({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.data;
    final date = useState(state.day);
    final items = state.list('food', date: date.value);
    final calories = state.total('food', date.value);
    return HealthPage(
      context.tr('Дневник питания'),
      children: [
        Row(
          children: [
            IconButton(
              onPressed: AppHaptics.press(
                () => date.value = DateTime(
                  date.value.year,
                  date.value.month,
                  date.value.day - 1,
                ),
              ),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                date.value == state.day
                    ? context.tr('Сегодня')
                    : stamp(date.value),
                textAlign: TextAlign.center,
                style: heading,
              ),
            ),
            IconButton(
              onPressed: AppHaptics.optional(
                date.value == state.day
                    ? null
                    : () => date.value = DateTime(
                        date.value.year,
                        date.value.month,
                        date.value.day + 1,
                      ),
              ),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('{0} ккал', [display(calories)]),
                style: headline,
              ),
              const SizedBox(height: 12),
              for (final (i, key) in macros.indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(
                    Icons.circle,
                    size: 14,
                    color: [
                      Metric.water.accent,
                      Metric.energy.accent,
                      Metric.meals.accent,
                    ][i],
                  ),
                  title: Text(context.tr(key)),
                  trailing: Text(
                    items.isEmpty ||
                            items.any((e) => !e.details.containsKey(key))
                        ? '—'
                        : context.tr('{0} г', [
                            display(
                              items.fold<double>(
                                0,
                                (v, e) => v + e.number(key),
                              ),
                            ),
                          ]),
                  ),
                ),
            ],
          ),
        ),
        PrimaryButton(
          onPressed: AppHaptics.press(
            () => context.router.push(
              PageRouteInfo<DateTime>('Food', args: date.value),
            ),
          ),
          label: context.tr('Добавить еду'),
        ),
        if (items.isEmpty)
          Text(
            context.tr('За этот день пока нет записей.'),
            textAlign: TextAlign.center,
          ),
        for (final meal in meals)
          Panel(
            Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text(context.tr(meal), style: heading)),
                    Text(
                      context.tr('{0} ккал', [
                        display(
                          items
                              .where((e) => e.details["meal"] == meal)
                              .fold<double>(0, (v, e) => v + e.amount),
                        ),
                      ]),
                    ),
                  ],
                ),
                for (final e in items.where((e) => e.details['meal'] == meal))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(e.label),
                    subtitle: Text(
                      context.tr('{0} г · {1} ккал', [
                        display(e.number("grams")),
                        display(e.amount),
                      ]),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: AppHaptics.press(() async {
                        if (await confirmDelete(
                              context,
                              context.tr('Удалить запись?'),
                            ) &&
                            context.mounted)
                          context.diary.commit(remove: [e.id]);
                      }),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
