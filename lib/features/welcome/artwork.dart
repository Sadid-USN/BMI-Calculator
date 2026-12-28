import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class MountainSky extends CustomPainter {
  const MountainSky(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final sky = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: const [0, .23, .48, .63, .71, 1],
      colors: dark
          ? const [
              Color(0xff122442),
              Color(0xff37466d),
              Color(0xff716188),
              Color(0xff987b99),
              Color(0xffe3b7b8),
              Color(0xff24325c),
            ]
          : const [
              Color(0xffbdd8f5),
              Color(0xffe2ebff),
              Color(0xffe7dff8),
              Color(0xffffd8ca),
              Color(0xffffedce),
              Color(0xffa2acd0),
            ],
    );
    canvas.drawRect(bounds, Paint()..shader = sky.createShader(bounds));
    final random = math.Random(17);
    if (dark) {
      for (var i = 0; i < 115; i++) {
        canvas.drawCircle(
          Offset(
            random.nextDouble() * size.width,
            random.nextDouble() * size.height * .42,
          ),
          .25 + random.nextDouble() * .65,
          Paint()
            ..color = Colors.white.withValues(alpha: random.nextDouble() * .55),
        );
      }
    }
    const ridges = [
      [.74, .73, .75, .72, .74, .71, .75, .76, .74, .75, .73],
      [.75, .77, .76, .75, .77, .74, .76, .79, .77, .76, .75],
      [.79, .78, .8, .77, .79, .78, .8, .79, .81, .78, .77],
      [.80, .81, .83, .82, .81, .83, .84, .83, .82, .81, .79],
      [.83, .84, .85, .86, .85, .86, .87, .85, .84, .85, .83],
    ];
    const tones = [
      Color(0xff9581a6),
      Color(0xff676594),
      Color(0xff404f7a),
      Color(0xff28345a),
      Color(0xff111c36),
    ];
    for (var i = 0; i < ridges.length; i++) {
      final heights = ridges[i];
      final path = Path()..moveTo(0, size.height);
      for (var x = 0; x <= 600; x++) {
        final t = x / 60;
        final j = math.min(9, t.floor());
        final y =
            heights[j] +
            (heights[j + 1] - heights[j]) * (t - j) +
            (.003 * math.sin(x * .17 + i) +
                    .002 * math.cos(x * .43) +
                    .004 * random.nextDouble()) *
                (1 - i * .15);
        path.lineTo(x / 600 * size.width, y * size.height);
      }
      path.lineTo(size.width, size.height);
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [.74, 1],
            colors: [tones[i], const Color(0xff080e1e)],
          ).createShader(bounds),
      );
    }
  }

  @override
  bool shouldRepaint(MountainSky oldDelegate) => dark != oldDelegate.dark;
}

class GaugeMark extends CustomPainter {
  const GaugeMark();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);
    const rect = Rect.fromLTWH(0, 0, 100, 100);
    final tile = RRect.fromRectAndRadius(rect, const Radius.circular(24));
    canvas.drawShadow(Path()..addRRect(tile), Colors.black54, 8, false);
    canvas.clipRRect(tile);
    drawBackground(canvas);
    drawDial(canvas);
    canvas.restore();
  }

  static const bounds = Rect.fromLTWH(0, 0, 100, 100);
  static void drawBackground(Canvas canvas) {
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.85, -1.2),
          radius: 1.28,
          colors: [
            Color(0xff679dd6),
            Color(0xff233c66),
            Color(0xff101b34),
            Color(0xff080e20),
          ],
          stops: [0, .35, .68, 1],
        ).createShader(bounds),
    );
  }

  static void drawDial(Canvas canvas) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const arc = Rect.fromLTWH(17, 20, 66, 66);
    paint
      ..strokeWidth = 12
      ..shader = const LinearGradient(
        colors: [
          Color(0xff54b6ff),
          Color(0xffb5dfff),
          Color(0xffbcadfa),
          Color(0xffae7cde),
        ],
        stops: [0, .41, .69, 1],
      ).createShader(arc);
    canvas.drawArc(arc, math.pi, math.pi, false, paint);
    paint
      ..strokeWidth = 8
      ..shader = const LinearGradient(
        colors: [Color(0xff70bdfa), Color(0xffc0d8ff), Color(0xffac96f1)],
      ).createShader(arc);
    canvas.drawPath(
      Path()
        ..moveTo(24, 75)
        ..cubicTo(37, 85, 63, 85, 76, 75),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(45, 50)
        ..lineTo(62, 34)
        ..quadraticBezierTo(65, 32, 64, 35)
        ..lineTo(55, 56)
        ..close(),
      Paint()..color = const Color(0xfff4f8ff),
    );
    canvas.drawCircle(
      const Offset(50, 53),
      6.5,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xffc5d9ff)],
        ).createShader(const Rect.fromLTWH(43, 46, 14, 14)),
    );
  }

  @override
  bool shouldRepaint(GaugeMark oldDelegate) => false;
}
