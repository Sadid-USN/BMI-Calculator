import 'package:intl/intl.dart' show NumberFormat;

import '../l10n/strings.dart';
import 'page.dart';

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../journal.dart';

class HistoryPlot extends CustomPainter {
  HistoryPlot(this.rows, this.tint, {this.selected});
  final int? selected;
  static double xPosition(List<Entry> rows, int index, double width) {
    if (rows.length == 1) return width / 2;
    final length = rows.last.time.difference(rows.first.time).inMilliseconds;
    final fraction = length == 0
        ? index / (rows.length - 1)
        : rows[index].time.difference(rows.first.time).inMilliseconds / length;
    return 10 + (width - 20) * fraction;
  }

  final List<Entry> rows;
  final Color tint;
  @override
  void paint(Canvas c, Size s) {
    final numbers = rows.map((e) => e.amount);
    final low = numbers.reduce(math.min),
        range = numbers.reduce(math.max) - low;

    final path = Path();
    final paint = Paint()..color = tint.withValues(alpha: .14);
    for (int i = 0; i < 5; i++) {
      final y = 8 + i * (s.height - 16) / 4;
      c.drawLine(Offset(0, y), Offset(s.width, y), paint);
    }
    final points = [
      for (final (i, e) in rows.indexed)
        Offset(
          xPosition(rows, i, s.width),
          8 +
              (s.height - 16) *
                  (range == 0 ? 0.5 : 1 - (e.amount - low) / range),
        ),
    ];
    path.addPolygon(points, false);
    c.drawPath(
      path,
      Paint()
        ..color = tint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
    if (selected == null || points.length <= 40)
      for (final p in points) {
        c.drawCircle(p, 3.5, Paint()..color = tint);
      }
    path.lineTo(points.last.dx, s.height);
    path.lineTo(points.first.dx, s.height);
    c.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tint.withValues(alpha: .28), tint.withValues(alpha: 0)],
        ).createShader(Offset.zero & s),
    );
    if (selected case final index?) {
      final point = points[index];
      c.drawLine(
        Offset(point.dx, 0),
        Offset(point.dx, s.height),
        Paint()
          ..color = tint.withValues(alpha: .5)
          ..strokeWidth = 1.4,
      );
      c.drawCircle(point, 8, Paint()..color = tint.withValues(alpha: .2));
      c.drawCircle(point, 5, Paint()..color = tint);
      c.drawCircle(point, 2.5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(HistoryPlot old) =>
      old.rows != rows || old.tint != tint || old.selected != selected;
}

class MeasurementGraph extends StatelessWidget {
  const MeasurementGraph(
    this.rows,
    this.format, {
    super.key,
    required this.title,
    required this.unit,
    required this.accent,
    this.height = 170,
  });
  final String title, unit;
  final Color accent;
  final double height;
  final List<Entry> rows;
  final NumberFormat format;
  @override
  Widget build(BuildContext context) {
    final values = rows.map((e) => e.amount);
    final low = values.reduce(math.min), high = values.reduce(math.max);
    final colors = Theme.of(context).colorScheme;
    final tint = Theme.of(context).brightness == Brightness.dark
        ? accent
        : colors.primary;
    final date = MaterialLocalizations.of(context).formatShortDate;
    return Panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            children: [
              Text(
                rows.length == 1 ? context.tr('Первый замер') : title,
                style: heading,
              ),
              Text(
                '${format.format(rows.last.amount)} $unit',
                style: heading.copyWith(color: tint),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: height,
            child: Row(
              textDirection: TextDirection.ltr,
              children: [
                Column(
                  mainAxisAlignment: high == low
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.spaceBetween,
                  children: [
                    for (final value
                        in high == low ? [low] : [high, (high + low) / 2, low])
                      Text(
                        format.format(value),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: HistoryPlot(rows, tint),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            textDirection: TextDirection.ltr,
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              Text(date(rows.first.time)),
              if (!DateUtils.isSameDay(rows.first.time, rows.last.time))
                Text(date(rows.last.time)),
            ],
          ),
        ],
      ),
    );
  }
}
