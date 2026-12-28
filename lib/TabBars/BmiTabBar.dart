import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:material_ui/material_ui.dart';

class BMItabBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(22),
    children: [
      Text(context.tr('Об ИМТ'), style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 16),
      Text(context.tr('ИМТ = вес (кг) / рост (м)²')),
      const SizedBox(height: 16),
      Text(
        context.tr(
          'Взрослая шкала доступна с 20 лет. Для детей и подростков ИМТ оценивают с учётом возраста и пола.',
        ),
      ),
      const SizedBox(height: 16),
      for (final row in [
        (context.tr('Недостаточная масса'), '< 18.5'),
        (context.tr('Здоровый диапазон'), '18.5 – < 25'),
        (context.tr('Избыточная масса'), '25 – < 30'),
        (context.tr('Ожирение'), '≥ 30'),
      ])
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(row.$1),
          trailing: Text(row.$2, textDirection: TextDirection.ltr),
        ),
      const SizedBox(height: 16),
      Text(
        context.tr(
          'ИМТ — скрининговый показатель. Он не различает мышечную и жировую массу и не определяет состояние здоровья сам по себе.',
        ),
      ),
    ],
  );
}
