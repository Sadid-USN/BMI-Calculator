import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';

import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../TabBars/BmiTabBar.dart';
import '../../core/profile.dart';
import '../../core/theme/roadmap_theme.dart';
import '../../core/widgets/primary_button.dart';
import 'calculator_cubit.dart';
import 'measurement_picker.dart';

enum _Action { reset, info }

class CalculatorPage extends HookWidget {
  const CalculatorPage({super.key, this.onCalculated});
  final ValueChanged<Profile>? onCalculated;

  @override
  Widget build(BuildContext context) {
    final scroll = useScrollController();
    final model = context.read<CalculatorCubit>();
    final extra = ((MediaQuery.sizeOf(context).height - 740) * .24).clamp(
      0.0,
      54.0,
    );
    return Scaffold(
      body: RoadmapBackground(
        gradient: RoadmapTheme.calculator,
        child: Stack(
          children: [
            const Positioned(
              left: 0,
              right: 0,
              bottom: 124,
              height: 170,
              child: IgnorePointer(child: CustomPaint(painter: _Waves())),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: BlocBuilder<CalculatorCubit, CalculatorState>(
                    builder: (context, state) {
                      return Column(
                        children: [
                          const _Header(),
                          Expanded(
                            child: SingleChildScrollView(
                              controller: scroll,
                              padding: EdgeInsets.fromLTRB(
                                22,
                                22 + extra,
                                22,
                                12,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _UnitSelector(imperial: state.imperial),
                                  SizedBox(height: 32 + extra * .3),
                                  for (final field in Measurement.values)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 18,
                                      ),
                                      child: _MeasurementCard(field, state),
                                    ),
                                  if (state.result case final result?
                                      when onCalculated == null)
                                    _InlineResult(result, state.profile.age),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 8, 24, 26),
                            child: PrimaryButton(
                              label:
                                  MediaQuery.textScalerOf(context).scale(20) >
                                      28
                                  ? context.tr('Расчёт')
                                  : context.tr('Рассчитать ИМТ'),
                              onPressed: AppHaptics.press(() {
                                final profile = model.calculate();
                                if (profile != null)
                                  onCalculated?.call(profile);
                                final reduced = MediaQuery.disableAnimationsOf(
                                  context,
                                );
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  if (!scroll.hasClients) return;
                                  final offset = profile == null
                                      ? 0.0
                                      : scroll.position.maxScrollExtent;
                                  if (reduced) {
                                    scroll.jumpTo(offset);
                                  } else {
                                    scroll.animateTo(
                                      offset,
                                      duration: const Duration(
                                        milliseconds: 240,
                                      ),
                                      curve: Curves.easeOut,
                                    );
                                  }
                                });
                              }),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();
  @override
  Widget build(BuildContext context) {
    final model = context.read<CalculatorCubit>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: context.tr('Назад'),
            onPressed: AppHaptics.press(() => Navigator.maybePop(context)),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 21),
          ),
          Expanded(
            child: Text(
              MediaQuery.textScalerOf(context).scale(22) > 30
                  ? context.tr('ИМТ')
                  : context.tr('Калькулятор ИМТ'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -.5,
              ),
            ),
          ),
          PopupMenuButton<_Action>(
            onOpened: AppHaptics.tap,
            tooltip: context.tr('Ещё'),
            icon: const Icon(Icons.more_horiz_rounded),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _Action.reset,
                child: Text(context.tr('Очистить поля')),
              ),
              PopupMenuItem(
                value: _Action.info,
                child: Text(context.tr('Об ИМТ')),
              ),
            ],
            onSelected: (action) {
              AppHaptics.tap();
              if (action == _Action.reset) {
                model.clear();
                return;
              }
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                showDragHandle: true,
                builder: (_) =>
                    FractionallySizedBox(heightFactor: .82, child: BMItabBar()),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InlineResult extends StatelessWidget {
  const _InlineResult(this.result, this.age);
  final double result;
  final int? age;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: dark ? RoadmapTheme.panel : Colors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          children: [
            Text(context.tr('Ваш ИМТ')),
            Text(
              result.toStringAsFixed(2).replaceAll('.', ','),
              style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700),
            ),
            Text(switch (adultCategory(result, age)) {
              null => context.tr(
                'Категория доступна при указанном возрасте от 20 лет.',
              ),
              BmiCategory.underweight => context.tr('Недостаточная масса тела'),
              BmiCategory.healthy => context.tr('Здоровый диапазон массы тела'),
              BmiCategory.overweight => context.tr('Избыточная масса тела'),
              BmiCategory.obesity => context.tr('Ожирение'),
            }, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              context.tr(
                'ИМТ — ориентировочный показатель. Для оценки здоровья важны и другие данные.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _UnitSelector extends StatelessWidget {
  const _UnitSelector({required this.imperial});
  final bool imperial;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: ShapeDecoration(
        color: dark ? RoadmapTheme.panel : Colors.black12,
        shape: const StadiumBorder(),
      ),
      child: Row(
        children: [
          for (final useImperial in [false, true])
            Expanded(
              child: Semantics(
                selected: imperial == useImperial,
                child: TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: imperial == useImperial
                        ? RoadmapTheme.action
                        : Colors.transparent,
                    foregroundColor: imperial == useImperial || dark
                        ? Colors.white
                        : RoadmapTheme.night,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: AppHaptics.press(
                    () => context.read<CalculatorCubit>().units(useImperial),
                  ),
                  child: Text(
                    useImperial
                        ? context.tr('Дюймы, фунты')
                        : context.tr('См, кг'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MeasurementCard extends StatelessWidget {
  const _MeasurementCard(this.field, this.state);
  final Measurement field;
  final CalculatorState state;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final missing = state.missing(field);
    final unit = context.tr(field.unit(state.imperial));
    final text = state.text(field);
    return Material(
      color: dark ? RoadmapTheme.panel : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: missing
              ? colors.error
              : dark
              ? Colors.white12
              : Colors.black12,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(gradient: dark ? RoadmapTheme.card : null),
        child: InkWell(
          onTap: AppHaptics.press(() async {
            final model = context.read<CalculatorCubit>();
            final raw = await showModalBottomSheet<String>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              useSafeArea: true,
              builder: (_) => MeasurementPicker(field: field, snapshot: state),
            );
            if (context.mounted && raw != null)
              model.setMeasurement(field, raw);
          }),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
            child: Row(
              children: [
                Icon(
                  field == Measurement.height
                      ? Icons.straighten_rounded
                      : Icons.monitor_weight_outlined,
                  size: 34,
                  color: colors.primary,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(field.label),
                        style: TextStyle(
                          fontSize: 16,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        text == null ? '— $unit' : '$text $unit',
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (missing)
                        Text(
                          field == Measurement.height
                              ? context.tr('Укажите рост')
                              : context.tr('Укажите вес'),
                          style: TextStyle(color: colors.error),
                        ),
                    ],
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Waves extends CustomPainter {
  const _Waves();
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 0; i < 24; i++) {
      pen.color = RoadmapTheme.blue.withValues(alpha: .025 + i * .002);
      final path = Path();
      for (int x = 0; x <= 120; x++) {
        final t = x / 120;
        final y =
            size.height *
            (.48 +
                .13 * math.sin(8 * t + 1.9 + i * .06) +
                .004 * i +
                .05 * math.cos(5 * t + i * .08));
        if (x == 0) {
          path.moveTo(0, y);
        } else {
          path.lineTo(size.width * t, y);
        }
      }
      canvas.drawPath(path, pen);
    }
  }

  @override
  bool shouldRepaint(_Waves old) => false;
}
