import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/haptics.dart';
import '../../core/journal.dart';
import '../../core/widgets/history_plot.dart';
import '../../core/widgets/page.dart';
import '../dashboard/dashboard_cubit.dart';
import '../dashboard/dashboard_sheets.dart';

class TrendChart extends HookWidget {
  const TrendChart({
    super.key,
    required this.rows,
    required this.title,
    required this.format,
    required this.unit,
  });
  final List<Entry> rows;
  final String title, unit;
  final NumberFormat format;

  @override
  Widget build(BuildContext context) {
    final cursor = useState<DateTime?>(null);
    final index = rows.indexWhere((e) => e.time == cursor.value);
    final selected = index < 0 ? rows.length - 1 : index;

    final colors = Theme.of(context).colorScheme;
    final accent = colors.brightness == Brightness.dark
        ? Metric.steps.accent
        : colors.primary;
    final delta = ((rows.last.amount - rows.first.amount) * 100).round() / 100;
    final values = rows.map((e) => e.amount);
    final low = values.reduce(math.min), high = values.reduce(math.max);
    final date = MaterialLocalizations.of(context).formatShortDate;
    String describe(Entry current) =>
        '${date(current.time)} · ${format.format(current.amount)} $unit'
            .trimRight();
    final readout = describe(rows[selected]);
    void choose(int i) {
      if (i != selected) AppHaptics.tap();
      cursor.value = rows[i].time;
    }

    return Panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: heading),
          const SizedBox(height: 6),
          if (rows.length > 1)
            Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(
                  delta == 0
                      ? Icons.trending_flat_rounded
                      : delta < 0
                      ? Icons.south_rounded
                      : Icons.north_rounded,
                  color: accent,
                  size: 26,
                ),
                Text(
                  '${delta > 0 ? "+" : ""}${format.format(delta)} $unit'
                      .trimRight(),
                  style: headline,
                ),
              ],
            ),
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              readout,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 170,
            child: Row(
              textDirection: TextDirection.ltr,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 72),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1),
                    child: Column(
                      mainAxisAlignment: low == high
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.spaceBetween,
                      children: [
                        for (final n
                            in low == high
                                ? [low]
                                : [high, (high + low) / 2, low])
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              format.format(n),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      void inspect(double x) {
                        var nearest = 0;
                        var distance = double.infinity;
                        for (var i = 0; i < rows.length; i++) {
                          final d =
                              (HistoryPlot.xPosition(rows, i, box.maxWidth) - x)
                                  .abs();
                          if (d < distance) {
                            nearest = i;
                            distance = d;
                          }
                        }
                        choose(nearest);
                      }

                      return Semantics(
                        label: title,
                        value: readout,
                        increasedValue: selected < rows.length - 1
                            ? describe(rows[selected + 1])
                            : null,
                        decreasedValue: selected > 0
                            ? describe(rows[selected - 1])
                            : null,
                        onIncrease: selected < rows.length - 1
                            ? () => choose(selected + 1)
                            : null,
                        onDecrease: selected > 0
                            ? () => choose(selected - 1)
                            : null,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          excludeFromSemantics: true,
                          onTapUp: (e) => inspect(e.localPosition.dx),
                          onHorizontalDragUpdate: (e) =>
                              inspect(e.localPosition.dx),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 600),
                            curve: Curves.easeOutCubic,
                            builder: (context, t, child) =>
                                ClipRect(clipper: _Reveal(t), child: child),
                            child: CustomPaint(
                              size: Size.infinite,
                              painter: HistoryPlot(
                                rows,
                                accent,
                                selected: selected,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          if (rows.length > 1) ...[
            const SizedBox(height: 8),
            Wrap(
              textDirection: TextDirection.ltr,
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              children: [
                Text(
                  date(rows.first.time),
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                Text(
                  date(rows.last.time),
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Reveal extends CustomClipper<Rect> {
  const _Reveal(this.progress);
  final double progress;
  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * progress, size.height);
  @override
  bool shouldReclip(_Reveal oldClipper) => progress != oldClipper.progress;
}
