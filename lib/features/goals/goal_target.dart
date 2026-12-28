import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/roadmap_theme.dart';

class GoalTarget extends StatelessWidget {
  const GoalTarget({super.key, required this.shot});
  final Animation<double> shot;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: const Size.square(98),
      painter: _TargetPainter(shot),
    ),
  );
}

class _TargetPainter extends CustomPainter {
  _TargetPainter(this.shot) : super(repaint: shot);
  final Animation<double> shot;
  static const _impact = .46;
  static const _cream = Color(0xfffff0e9);
  static const _gold = Color(0xffffcb7c);
  static const _coral = Color(0xffff8179);

  @override
  void paint(Canvas canvas, Size size) {
    final time = shot.value;
    final flight = (time / _impact).clamp(0.0, 1.0);
    final decay = ((time - _impact) / (1 - _impact)).clamp(0.0, 1.0);
    final rebound = math.sin(decay * math.pi * 3) * (1 - decay) * (1 - decay);
    canvas.save();
    canvas.scale(size.width / 108);
    canvas.clipRect(const Rect.fromLTWH(0, 0, 108, 108));
    canvas.translate(46 - 4 * rebound, 61 + 3 * rebound);
    canvas.save();
    canvas.scale(.95 - .07 * rebound, 1 - .05 * rebound);
    final brush = Paint();
    canvas.drawCircle(
      const Offset(-2, 3),
      36,
      brush..color = const Color(0xffb24b66),
    );
    const rings = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xffffb180), _coral, Color(0xffe45472)],
    );
    final enamel = rings.createShader(const Rect.fromLTWH(-36, -36, 72, 72));
    for (final (i, r) in [36.0, 29.0, 22.0, 15.0, 8.0].indexed) {
      brush
        ..color = _cream
        ..shader = i.isEven ? enamel : null;
      canvas.drawCircle(Offset.zero, r, brush);
    }
    canvas.restore();
    if (decay > 0 && decay < 1) {
      final wave = Curves.easeOutCubic.transform(decay);
      canvas.drawCircle(
        Offset.zero,
        7 + wave * 35,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * (1 - decay)
          ..color = _cream.withValues(alpha: 1 - decay),
      );
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4 + .2;
        canvas.drawLine(
          Offset.fromDirection(angle, 32 + wave * 10),
          Offset.fromDirection(angle, 32 + wave * 15),
          Paint()
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round
            ..color = _gold.withValues(alpha: 1 - decay),
        );
      }
    }
    // The tip stays anchored while the shaft settles after impact.
    final wobble = math.sin(decay * math.pi * 5) * math.pow(1 - decay, 3);
    canvas.rotate(-.72 + .15 * wobble);
    canvas.translate(76 * (1 - Curves.easeInQuad.transform(flight)), 0);
    final shaft = Paint()..strokeCap = StrokeCap.round;
    canvas.drawLine(
      const Offset(1, 2),
      const Offset(56, 2),
      shaft
        ..strokeWidth = 6
        ..color = RoadmapTheme.night.withValues(alpha: .38),
    );
    canvas.drawLine(
      const Offset(2, 0),
      const Offset(60, 0),
      shaft
        ..strokeWidth = 4.5
        ..color = _gold,
    );
    canvas.drawLine(
      const Offset(3, -1),
      const Offset(56, -1),
      shaft
        ..strokeWidth = 1.3
        ..color = _cream,
    );
    final head = Path()
      ..moveTo(-1, 0)
      ..lineTo(12, -5)
      ..lineTo(10, 0)
      ..lineTo(12, 5)
      ..close();
    canvas.drawPath(head, Paint()..color = _gold);
    for (final side in [-1.0, 1.0]) {
      final feather = Path()
        ..moveTo(42, 0)
        ..lineTo(52, side * 9)
        ..lineTo(66, side * 9)
        ..lineTo(59, 0)
        ..close();
      canvas.drawPath(feather, Paint()..color = side < 0 ? _gold : _coral);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TargetPainter old) => old.shot != shot;
}
