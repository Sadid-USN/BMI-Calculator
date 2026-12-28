import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';

import '../../core/widgets/journal_widgets.dart';

import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';

import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:bmi_calculate/core/theme/roadmap_theme.dart';

import '../../core/profile.dart';
import 'dashboard_cubit.dart';
import 'daily_icon.dart';
import 'dashboard_dock.dart';
import 'dashboard_sheets.dart';

const _blue = Color(0xff91baff);
const _purple = Color(0xffb4a3ec);

class DashboardPage extends HookWidget {
  const DashboardPage({super.key, required this.onCalculate});
  final ValueChanged<DashboardCubit> onCalculate;

  @override
  Widget build(BuildContext context) {
    final model = context.read<DashboardCubit>();
    final scroll = useScrollController();
    final icons = useAnimationController(
      duration: const Duration(milliseconds: 3200),
    );
    final current = ModalRoute.isCurrentOf(context) ?? true;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    useEffect(() {
      if (reduceMotion) {
        icons.value = 1;
      } else if (current) {
        icons.forward(from: 0);
      } else {
        icons.stop();
      }
      return null;
    }, [current, reduceMotion]);
    useEffect(() {
      final timer = Timer.periodic(
        const Duration(minutes: 1),
        (_) => model.refreshDay(),
      );
      final lifecycle = AppLifecycleListener(onResume: model.refreshDay);
      return () {
        timer.cancel();
        lifecycle.dispose();
      };
    }, [model]);
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        final p = state.profile;
        final now = DateTime.now();
        final greeting = switch (now.hour) {
          < 6 => context.tr('Доброй ночи'),
          < 12 => context.tr('Доброе утро'),
          < 18 => context.tr('Добрый день'),
          _ => context.tr('Добрый вечер'),
        };
        return Scaffold(
          bottomNavigationBar: DashboardDock(scroll),
          body: RoadmapBackground(
            gradient: RoadmapTheme.dashboard,
            child: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  greeting,
                                  style: const TextStyle(
                                    fontSize: 27,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -.7,
                                  ),
                                ),
                                Text(
                                  MaterialLocalizations.of(context)
                                      .formatMediumDate(state.day),
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: context.tr('Сводка за день'),
                            onPressed: AppHaptics.press(
                              () => showPanel(
                                context,
                                null,
                                const MetricMenu(summary: true),
                              ),
                            ),
                            icon: const Icon(Icons.calendar_month_outlined),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      _Pair(
                        _Tile(
                          onTap: AppHaptics.press(() => onCalculate(model)),
                          child: _Ring(state),
                        ),
                        _Tile(
                          onTap: AppHaptics.press(
                            () => context.openPage('Weight'),
                          ),
                          child: _Weight(state),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _Tile(
                        onTap: AppHaptics.press(
                          () => context.openPage('Goals'),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.flag_outlined),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                switch (p.goal) {
                                  null => context.tr('Выбрать цель'),
                                  WeightGoal.lose => context.tr('Снизить вес'),
                                  WeightGoal.gain => context.tr('Набрать вес'),
                                  WeightGoal.maintain => context.tr(
                                    'Поддерживать вес',
                                  ),
                                },
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        context.tr('Сегодня'),
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _Pair(
                        _Daily(Metric.energy, icons),
                        _Daily(Metric.water, icons),
                      ),
                      const SizedBox(height: 12),
                      _Pair(
                        _Daily(Metric.steps, icons),
                        _Daily(Metric.meals, icons),
                      ),
                      if (state.saveFailed) ...[
                        const SizedBox(height: 16),
                        Text(
                          context.tr('Не удалось сохранить данные'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Pair extends StatelessWidget {
  const _Pair(this.left, this.right);
  final Widget left, right;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (box.maxWidth < 320 ||
          MediaQuery.textScalerOf(context).scale(16) > 19) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [left, const SizedBox(height: 12), right],
        );
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: left),
            const SizedBox(width: 12),
            Expanded(child: right),
          ],
        ),
      );
    },
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: dark ? RoadmapTheme.panel : const Color(0xfffbfcff),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: dark ? Colors.white10 : Colors.black12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(gradient: dark ? RoadmapTheme.card : null),
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(14), child: child),
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring(this.state);
  final DashboardState state;
  @override
  Widget build(BuildContext context) {
    final bmi = state.bmi;
    final label = switch (state.category) {
      null => bmi == null ? context.tr('Рассчитать') : context.tr('Подробнее'),
      BmiCategory.healthy => context.tr('Норма'),
      BmiCategory.underweight => context.tr('Ниже нормы'),
      BmiCategory.overweight => context.tr('Выше нормы'),
      BmiCategory.obesity => context.tr('Ожирение'),
    };
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            TweenAnimationBuilder<double>(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              tween: Tween(
                begin: 0,
                end: bmi == null ? 0 : (bmi / 40).clamp(0, 1).toDouble(),
              ),
              builder: (_, t, _) =>
                  CustomPaint(size: const Size.square(122), painter: _Gauge(t)),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.tr('ИМТ'),
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  bmi == null
                      ? '—'
                      : bmi.toStringAsFixed(1).replaceAll('.', ','),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _Gauge extends CustomPainter {
  const _Gauge(this.value);
  final double value;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(6);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 10
      ..color = _blue.withValues(alpha: .25);
    canvas.drawOval(rect, line);
    if (value > 0) {
      line.color = Colors.white;
      line.shader = const LinearGradient(colors: [_blue, _purple])
          .createShader(rect);
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, line);
    }
  }

  @override
  bool shouldRepaint(_Gauge old) => value != old.value;
}

class _Weight extends StatelessWidget {
  const _Weight(this.state);
  final DashboardState state;
  @override
  Widget build(BuildContext context) {
    final history = state.weights;
    final delta = history.length > 1 ? history.last - history.first : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            Icon(Icons.monitor_weight_outlined),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                context.tr('Вес'),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          context.tr('{0} кг', [display(state.profile.kg)]),
          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          delta == null
              ? history.isEmpty
                    ? context.tr('Добавить вес')
                    : context.tr('Первый замер')
              : context.tr('{0}{1} кг', [delta > 0 ? '+' : '', display(delta)]),
        ),
        const SizedBox(height: 14),
        if (delta != null)
          CustomPaint(
            size: const Size(double.infinity, 34),
            painter: _Trend(history),
          )
        else
          const Icon(Icons.add_circle_outline_rounded),
      ],
    );
  }
}

class _Trend extends CustomPainter {
  const _Trend(this.values);
  final List<double> values;
  @override
  void paint(Canvas canvas, Size size) {
    final low = values.reduce(math.min), spread = values.reduce(math.max) - low;
    final points = [
      for (var i = 0; i < values.length; i++)
        Offset(
          i * size.width / (values.length - 1),
          size.height * (spread == 0 ? 0.5 : 1 - (values[i] - low) / spread),
        ),
    ];
    canvas.drawPath(
      Path()..addPolygon(points, false),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..color = _blue,
    );
    canvas.drawCircle(points.last, 4, Paint()..color = _purple);
  }

  @override
  bool shouldRepaint(_Trend old) => values != old.values;
}

class _Daily extends StatelessWidget {
  const _Daily(this.metric, this.motion);
  final Animation<double> motion;
  final Metric metric;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<DashboardCubit>().state;
    final amount = state.values[metric], target = state.targets[metric];
    final color = metric.accent;
    return _Tile(
      onTap: AppHaptics.press(
        () => metric == Metric.meals
            ? context.openPage('Nutrition')
            : metric == Metric.energy
            ? context.openPage('Energy')
            : metric == Metric.water
            ? context.openPage('Water')
            : context.openPage('Activity'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DailyIcon(metric, motion),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  context.tr(metric.label),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            amount == null
                ? context.tr('＋ Внести')
                : metric.format(context, amount),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: amount == null ? 16 : 19,
            ),
          ),
          if (target != null) ...[
            Text(context.tr('из {0}', [display(target)])),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: ((amount ?? 0) / target).clamp(0, 1).toDouble(),
              color: color,
              backgroundColor: color.withValues(alpha: .2),
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ],
      ),
    );
  }
}
