import 'package:bmi_calculate/core/theme/field_style.dart';
import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/journal.dart';
import '../../core/widgets/journal_widgets.dart';
import '../../core/widgets/page.dart';
import '../../core/widgets/primary_button.dart';
import 'diary_page.dart';

Entry portion(Entry product, double grams, String meal, DateTime time) => Entry(
  'food',
  time,
  product.amount * grams / 100,
  label: product.label,
  details: {
    'meal': meal,
    'grams': '$grams',
    for (final k in macros)
      if (product.details.containsKey(k))
        k: (product.number(k) * grams / 100).toString(),
  },
);

class AddFood extends HookWidget {
  const AddFood(this.date, {super.key});
  final DateTime date;
  @override
  Widget build(BuildContext context) {
    final name = useTextEditingController(),
        grams = useTextEditingController(text: '100'),
        energy = useTextEditingController();
    final fields = [
      useTextEditingController(),
      useTextEditingController(),
      useTextEditingController(),
    ];
    final meal = useState(meals.first);
    final save = useState(true);
    final query = useState('');
    final products = context.data
        .list('product')
        .where((p) => p.label.toLowerCase().contains(query.value.toLowerCase()))
        .toList();
    final key = useMemoized(GlobalKey<FormState>.new);
    return HealthPage(
      context.tr('Добавить еду'),
      children: [
        TextField(
          onChanged: (s) => query.value = s,
          decoration: fieldStyle(
            context,
            prefixIcon: Icon(Icons.search),
            hintText: context.tr('Поиск в моих продуктах'),
          ),
        ),
        if (products.isEmpty)
          Text(context.tr('Заполните данные с упаковки вручную.'))
        else
          Wrap(
            spacing: 8,
            children: [
              for (final p in products.reversed.take(8))
                ActionChip(
                  label: Text(p.label),
                  onPressed: AppHaptics.press(() {
                    name.text = p.label;
                    energy.text = p.amount.toString();
                    for (final (i, k) in macros.indexed) {
                      fields[i].text = p.details[k] ?? '';
                    }
                    save.value = false;
                  }),
                ),
            ],
          ),
        Wrap(
          spacing: 6,
          children: [
            for (final m in meals)
              ChoiceChip(
                label: Text(context.tr(m)),
                selected: meal.value == m,
                onSelected: (_) {
                  AppHaptics.tap();
                  meal.value = m;
                },
              ),
          ],
        ),
        Form(
          key: key,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FieldLabel(
                context.tr('Продукт'),
                child: TextFormField(
                  controller: name,
                  validator: (s) => (s ?? '').trim().isEmpty
                      ? context.tr('Введите название')
                      : null,
                  decoration: fieldStyle(context),
                ),
              ),
              const SizedBox(height: 12),
              NumberField(grams, context.tr('Порция, г')),
              const SizedBox(height: 18),
              Text(context.tr('На 100 г продукта'), style: heading),
              const SizedBox(height: 12),
              NumberField(
                energy,
                context.tr('Энергия, ккал'),
                min: 0,
                max: 1000,
              ),
              for (final (i, k) in macros.indexed)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: NumberField(
                    fields[i],
                    context.tr('{0}, г (необязательно)', [context.tr(k)]),
                    min: 0,
                    max: 100,
                    optional: true,
                  ),
                ),
              CheckboxListTile(
                value: save.value,
                onChanged: (v) {
                  AppHaptics.tap();
                  save.value = v!;
                },
                title: Text(context.tr('Сохранить в моих продуктах')),
              ),
              const SizedBox(height: 16),
              Center(
                child: PrimaryButton(
                  label: context.tr('Добавить'),
                  onPressed: AppHaptics.press(() {
                    if (!key.currentState!.validate()) return;
                    final old = context.diary.state
                        .list('product')
                        .where(
                          (e) =>
                              e.label.toLowerCase() ==
                              name.text.trim().toLowerCase(),
                        )
                        .firstOrNull;
                    final product = Entry(
                      'product',
                      DateTime.now(),
                      numeric(energy.text)!,
                      label: name.text.trim(),
                      id: old?.id,
                      details: {
                        for (final (i, k) in macros.indexed)
                          if (numeric(fields[i].text) case final n?)
                            k: n.toString(),
                      },
                    );
                    context.diary.commit(
                      add: [
                        if (save.value) product,
                        portion(
                          product,
                          numeric(grams.text)!,
                          meal.value,
                          date,
                        ),
                      ],
                    );
                    Navigator.pop(context);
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
