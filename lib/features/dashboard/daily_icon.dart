import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'dashboard_cubit.dart';
import 'dashboard_sheets.dart';

/// All four icons share one finite animation. Only their canvases repaint.
class DailyIcon extends StatelessWidget {
  const DailyIcon(this.metric, this.motion, {super.key});
  final Metric metric;
  final Animation<double> motion;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = metric.accent;
    return RepaintBoundary(
      child: CustomPaint(
        size: const Size.square(34),
        painter: _DailyPainter(
          metric,
          motion,
          dark ? accent : Color.lerp(accent, Colors.black, .45)!,
        ),
      ),
    );
  }
}

class _DailyPainter extends CustomPainter {
  _DailyPainter(this.metric, this.motion, this.tint) : super(repaint: motion);
  final Metric metric;
  final Animation<double> motion;
  final Color tint;
  static const turn = 2 * math.pi;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 32, size.height / 32);
    final delay = switch (metric) {
      Metric.energy => 0.0,
      Metric.water => .045,
      Metric.steps => .09,
      Metric.meals => .135,
      Metric.weight => throw StateError('Weight has a separate chart'),
    };
    final t = Interval(delay, delay + .86).transform(motion.value);
    // Ease in and settle in exactly the same resting pose.
    final envelope = Curves.easeInOut.transform(
      (math.min(t, 1 - t) * 6).clamp(0.0, 1.0),
    );
    switch (metric) {
      case Metric.energy:
        _flame(canvas, t, envelope);
      case Metric.water:
        _water(canvas, t, envelope);
      case Metric.steps:
        _run(canvas, t, envelope);
      case Metric.meals:
        _apple(canvas, t, envelope);
      case Metric.weight:
        break;
    }
    canvas.restore();
  }

  Paint _fill(Color top, Color bottom) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [top, bottom],
    ).createShader(const Rect.fromLTRB(4, 2, 28, 30));

  void _flame(Canvas c, double t, double amplitude) {
    final phase = t * turn * 3;
    final sway =
        amplitude * (3.6 * math.sin(phase) + 1.3 * math.sin(phase * 2.3));
    final rise = amplitude * 1.6 * math.sin(phase * 2);
    final fire = Path()
      ..moveTo(14 + sway, 2 + rise)
      ..cubicTo(20 + sway, 5, 23, 11 - rise, 21, 15)
      ..quadraticBezierTo(24, 14, 24.5 - sway * .28, 10 + rise)
      ..cubicTo(33, 22, 24, 30, 16, 30)
      ..cubicTo(7, 30, 1, 21, 7, 13)
      ..quadraticBezierTo(8, 16, 10, 16.5)
      ..cubicTo(8, 10, 15 + sway, 8, 14 + sway, 2 + rise)
      ..close();
    c.drawPath(
      fire,
      _fill(tint, Color.lerp(tint, const Color(0xffff723d), .92)!),
    );
    final heart = Path()
      ..moveTo(16 - sway * .48, 13 - rise)
      ..cubicTo(16, 18, 10, 20, 11, 25)
      ..cubicTo(13, 31, 22, 29, 22, 23)
      ..quadraticBezierTo(22, 19, 16 - sway * .48, 13 - rise);
    c.drawPath(heart, _fill(Colors.white, const Color(0xffffd36a)));
  }

  void _water(Canvas c, double t, double amplitude) {
    final drop = Path()
      ..moveTo(16, 2)
      ..cubicTo(14, 5, 5, 13, 5, 19)
      ..cubicTo(5, 33.5, 27, 33.5, 27, 19)
      ..cubicTo(27, 13, 18, 5, 16, 2)
      ..close();
    c.drawPath(drop, _fill(Color.lerp(tint, Colors.white, .48)!, tint));
    c.save();
    c.clipPath(drop);
    final phase = turn * 2 * t;
    final y = 17 + amplitude * 3.4 * math.cos(phase);
    final crest = 2 + amplitude * 4.8 * math.sin(phase * 1.6);
    final water = Path()
      ..moveTo(3, y)
      ..cubicTo(11, y - crest, 19, y + crest, 29, y - 1)
      ..lineTo(29, 31)
      ..lineTo(3, 31)
      ..close();
    c.drawPath(
      water,
      _fill(tint, Color.lerp(tint, const Color(0xff2266db), .86)!),
    );
    for (final i in [0, 1]) {
      final p = (t * 2 + i * .5) % 1;
      c.drawCircle(
        Offset(17 + i * 4 + math.sin(p * turn), 27 - p * 15),
        1.35,
        Paint()
          ..color = Colors.white.withValues(
            alpha: .8 * amplitude * math.sin(p * math.pi),
          ),
      );
    }
    c.restore();
    c.drawArc(
      const Rect.fromLTWH(9, 12, 14, 14),
      1.85,
      1.15,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: .87)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2,
    );
  }

  void _run(Canvas c, double t, double amplitude) {
    final phase = 4 * (t * turn - .48 * math.sin(t * turn));
    final stride = math.cos(phase);
    final lift = math.sin(phase);
    c.translate(0, -amplitude * math.cos(2 * phase));
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const hip = Offset(14, 16.6);
    const shoulder = Offset(17, 10);
    // Opposite arm and leg swing together. The trailing heel folds up.
    for (final side in [-1, 1]) {
      final swing = side * stride;
      final bend = side * lift;
      pen.color = side < 0 ? Color.lerp(tint, Colors.black, .23)! : tint;
      // Rotate fixed-length limbs. The shin trails the knee during recovery.
      final knee =
          hip + Offset.fromDirection(math.pi / 2 - (.26 + .87 * swing), 6.1);
      final foot =
          knee +
          Offset.fromDirection(
            math.pi / 2 - (-.62 + .96 * swing + .92 * bend),
            6.6,
          );
      final elbow =
          shoulder +
          Offset.fromDirection(
            math.pi / 2 - (-.27 - .98 * swing + .32 * bend),
            5.6,
          );
      final hand =
          elbow +
          Offset.fromDirection(
            math.pi / 2 - (1.19 - .99 * swing + .22 * bend),
            5.0,
          );
      c.drawPath(
        Path()
          ..moveTo(hip.dx, hip.dy)
          ..lineTo(knee.dx, knee.dy)
          ..lineTo(foot.dx, foot.dy),
        pen,
      );
      c.drawPath(
        Path()
          ..moveTo(shoulder.dx, shoulder.dy)
          ..lineTo(elbow.dx, elbow.dy)
          ..lineTo(hand.dx, hand.dy),
        pen,
      );
    }
    c.drawLine(shoulder, hip, pen..strokeWidth = 4.7);
    c.drawCircle(const Offset(20, 4.8), 3.1, Paint()..color = tint);
  }

  void _apple(Canvas c, double t, double amplitude) {
    final phase = t * turn * 2;
    c.translate(16, 28 - amplitude * 3 * math.pow(math.sin(phase), 2));
    c.rotate(.19 * amplitude * math.sin(phase));
    c.translate(-16, -28);
    final fruit = Path()
      ..moveTo(16, 11)
      ..cubicTo(5, 5, 1, 17, 7, 26)
      ..cubicTo(11, 32, 13, 28, 16, 28)
      ..cubicTo(19, 28, 21, 32, 25, 26)
      ..cubicTo(31, 17, 27, 5, 16, 11)
      ..close();
    c.drawPath(
      fruit,
      _fill(
        Color.lerp(tint, Colors.white, .22)!,
        Color.lerp(tint, const Color(0xffcf4566), .83)!,
      ),
    );
    c.drawPath(
      Path()
        ..moveTo(9, 18)
        ..quadraticBezierTo(9, 15, 12, 14),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: .8),
    );
    c.translate(16, 9);
    c.rotate(.48 * amplitude * math.sin(phase * 1.5));
    c.drawPath(
      Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(1, -7, 9, -7)
        ..quadraticBezierTo(8, 0, 0, 0),
      Paint()..color = tint,
    );
  }

  @override
  bool shouldRepaint(_DailyPainter old) =>
      metric != old.metric || motion != old.motion || tint != old.tint;
}
