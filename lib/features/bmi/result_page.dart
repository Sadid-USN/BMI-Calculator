import '../../core/sounds.dart';

import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/haptics.dart';
import '../../core/l10n/strings.dart';
import '../../core/profile.dart';
import '../../core/theme/roadmap_theme.dart';
import '../../core/widgets/page.dart';
import '../../core/widgets/primary_button.dart';
import '../onboarding/measurement_field.dart';

const _tones = [
  Color(0xff8296f4),
  Color(0xff7cd9dc),
  Color(0xffffbf80),
  Color(0xffee879d),
];
const _names = [
  'Недостаточная масса',
  'Здоровый диапазон',
  'Избыточная масса',
  'Ожирение',
];
const _shortNames = ['Ниже нормы', 'Норма', 'Выше нормы', 'Ожирение'];

class ResultPage extends HookWidget {
  const ResultPage(this.profile, {super.key, required this.onHome});
  final Profile profile;
  final VoidCallback onHome;
  @override
  Widget build(BuildContext context) {
    final value = bmiFor(profile.meters, profile.kg);
    useEffect(() {
      if (value != null) AppSounds.play(Cue.bmi);
      return null;
    }, [value]);
    final age = useState<int?>(null);
    final category = adultCategory(value, profile.age ?? age.value);
    final locale = Localizations.localeOf(context).languageCode;
    final decimal = NumberFormat('0.0', locale);
    final square = math.pow(profile.meters ?? 0, 2);
    return HealthPage(
      context.tr('Ваш ИМТ'),
      children: [
        if (value != null) ...[
          _ResultGauge(value, category),
          if (category != null) ...[
            Panel(
              Row(
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? _tones[category.index]
                        : Theme.of(context).colorScheme.primary,
                    size: 30,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.tr(_names[category.index]),
                      style: heading,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Text(
                  context.tr('Ориентир массы по ИМТ для взрослых'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr('от {0} до < {1} кг', [
                    decimal.format(18.5 * square),
                    decimal.format(25 * square),
                  ]),
                  style: heading,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            _Legend(category, decimal),
          ] else
            Panel(
              Column(
                children: [
                  Text(
                    context.tr(
                      profile.age == null && age.value == null
                          ? 'Категория доступна при указанном возрасте от 20 лет.'
                          : 'Взрослая шкала доступна с 20 лет. Для детей и подростков ИМТ оценивают с учётом возраста и пола.',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (profile.age == null) ...[
                    const SizedBox(height: 10),
                    _AgeInput(onApply: (n) => age.value = n),
                  ],
                ],
              ),
            ),
          Text(
            context.tr(
              'ИМТ — скрининговый показатель. Он не различает мышечную и жировую массу и не определяет состояние здоровья сам по себе.',
            ),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ] else
          Text(context.tr('Укажите рост и вес.')),
        Center(
          child: PrimaryButton(
            label: context.tr('На главную'),
            onPressed: AppHaptics.press(onHome),
          ),
        ),
        TextButton(
          onPressed: AppHaptics.press(() => Navigator.maybePop(context)),
          child: Text(context.tr('Изменить значения')),
        ),
      ],
    );
  }
}

class _AgeInput extends HookWidget {
  const _AgeInput({required this.onApply});
  final ValueChanged<int> onApply;
  @override
  Widget build(BuildContext context) {
    final raw = useRef('');
    final form = useMemoized(GlobalKey<FormState>.new);
    return Form(
      key: form,
      child: Column(
        children: [
          MeasurementField(
            label: context.tr('Возраст'),
            unit: context.tr('лет'),
            integer: true,
            icon: Icons.calendar_today_rounded,
            initialValue: raw.value,
            onChanged: (v) => raw.value = v,
            validator: (s) {
              final n = int.tryParse(s?.trim() ?? '') ?? 0;
              return n < 1 || n > 130 ? context.tr('Проверьте возраст') : null;
            },
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            onPressed: AppHaptics.press(() {
              if (!form.currentState!.validate()) return;
              FocusScope.of(context).unfocus();
              onApply(int.parse(raw.value.trim()));
            }),
            label: context.tr('Рассчитать ИМТ'),
          ),
        ],
      ),
    );
  }
}

class _ResultGauge extends StatelessWidget {
  const _ResultGauge(this.value, this.category);
  final double value;
  final BmiCategory? category;
  @override
  Widget build(BuildContext context) {
    final number = NumberFormat(
      '0.00',
      Localizations.localeOf(context).languageCode,
    ).format(value);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 410),
        child: AspectRatio(
          aspectRatio: 1.75,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Positioned.fill(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey((value, category)),
                  tween: Tween(begin: 0, end: 1),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 850),
                  curve: Curves.easeOutCubic,
                  builder: (_, progress, _) => CustomPaint(
                    key: const ValueKey('bmi-result-arc'),
                    painter: _Scale(
                      progress,
                      ((value - 10) / 30).clamp(0.0, 1.0),
                      category != null,
                    ),
                  ),
                ),
              ),
              FractionallySizedBox(
                widthFactor: .64,
                heightFactor: .68,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomCenter,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(context.tr('ИМТ'), style: heading),
                      Text(
                        number,
                        style: const TextStyle(
                          fontSize: 54,
                          height: 1.17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.5,
                        ),
                      ),
                      if (category != null)
                        Text(
                          context.tr(_shortNames[category!.index]),
                          style: heading,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Scale extends CustomPainter {
  const _Scale(this.progress, this.position, this.adult);
  final double progress, position;
  final bool adult;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 18);
    final radius = math.min(center.dx, center.dy) - 16;
    if (radius <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = radius * .15
      ..color = RoadmapTheme.blue.withValues(alpha: .18);
    canvas.drawArc(rect, math.pi, math.pi, false, pen);
    // Keep the gradient seam below the arc, away from both round caps.
    final gradient = SweepGradient(
      startAngle: math.pi / 2,
      endAngle: 3 * math.pi / 2,
      transform: const GradientRotation(math.pi / 2),
      colors: adult
          ? _tones
          : const [RoadmapTheme.action, RoadmapTheme.blue, Color(0xffb4a3ec)],
      stops: adult ? const [0, .38, .59, 1] : null,
    );
    pen.color = Colors.white;
    pen.shader = gradient.createShader(rect);
    canvas.drawArc(rect, math.pi, math.pi * progress, false, pen);
    final point =
        center +
        Offset.fromDirection(math.pi * (1 + position * progress), radius);
    canvas.drawCircle(point, radius * .074, Paint()..color = Colors.white);
    canvas.drawCircle(
      point,
      radius * .044,
      Paint()..color = RoadmapTheme.panel,
    );
  }

  @override
  bool shouldRepaint(_Scale old) =>
      old.progress != progress ||
      old.position != position ||
      old.adult != adult;
}

class _Legend extends StatelessWidget {
  const _Legend(this.selected, this.format);
  final BmiCategory selected;
  final NumberFormat format;
  @override
  Widget build(BuildContext context) {
    final low = format.format(18.5);
    final ranges = ['< $low', '$low – <25', '25 – <30', '≥ 30'];
    return LayoutBuilder(
      builder: (context, box) {
        final scale = MediaQuery.textScalerOf(context).scale(12);
        final columns = scale > 22
            ? 1
            : box.maxWidth < 330 || scale > 14
            ? 2
            : 4;
        return Wrap(
          spacing: 8,
          runSpacing: 14,
          children: [
            for (final (i, color) in _tones.indexed)
              Semantics(
                selected: selected.index == i,
                child: SizedBox(
                  width: (box.maxWidth - 8 * (columns - 1)) / columns,
                  child: Column(
                    children: [
                      Container(
                        key: ValueKey('bmi-range-$i'),
                        alignment: Alignment.center,
                        height: MediaQuery.textScalerOf(context).scale(14) + 34,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: color.withValues(
                            alpha: selected.index == i ? .27 : .14,
                          ),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: selected.index == i
                                ? color
                                : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            ranges[i],
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        context.tr(_shortNames[i]),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: selected.index == i
                              ? Theme.of(context).colorScheme.onSurface
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 13,
                          height: 1.2,
                          fontWeight: selected.index == i
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
