import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/haptics.dart';
import '../../core/l10n/strings.dart';
import '../../core/widgets/page.dart';
import '../dashboard/dashboard_cubit.dart';
import '../dashboard/dashboard_sheets.dart';

const _fillTime = Duration(milliseconds: 1250);

class WaterDial extends HookWidget {
  const WaterDial({
    super.key,
    required this.value,
    required this.caption,
    required this.fraction,
  });
  final String value, caption;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final animation = useAnimationController(duration: _fillTime);
    final level = useMemoized(() => Tween<double>(begin: 0, end: 0));
    useEffect(() {
      // Start at the visible surface even when another portion arrives mid-pour.
      level.begin = level.transform(
        Curves.easeInOutCubic.transform(animation.value),
      );
      level.end = fraction.clamp(0.0, 1.0);
      if (reduced || level.begin == level.end) {
        animation.value = 1;
      } else {
        animation.forward(from: 0);
      }
      return null;
    }, [fraction, reduced]);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Semantics(
        liveRegion: true,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _Reservoir(animation, level.begin!, level.end!, dark),
            child: SizedBox.square(
              dimension: 236,
              child: Center(
                child: SizedBox(
                  width: 164,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Metric.water.icon,
                          size: 34,
                          color: dark
                              ? Metric.water.accent
                              : Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 6),
                        Text(value, style: headline.copyWith(fontSize: 34)),
                        const SizedBox(height: 3),
                        Text(
                          caption,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WaterPortion extends HookWidget {
  const WaterPortion({
    super.key,
    required this.ml,
    required this.label,
    required this.onAdd,
  });
  final int ml;
  final String label;
  final VoidCallback onAdd;
  @override
  Widget build(BuildContext context) {
    final animation = useAnimationController(
      duration: const Duration(milliseconds: 980),
    );
    final reduced = MediaQuery.disableAnimationsOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: context.tr('Добавить {0}', [label]),
      child: FilledButton.tonal(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 3),
        ),
        onPressed: AppHaptics.press(() {
          if (reduced) {
            animation.value = 1;
          } else {
            animation.forward(from: 0);
          }
          onAdd();
        }),
        child: Column(
          children: [
            RepaintBoundary(
              child: CustomPaint(
                key: ValueKey('water-portion-$ml'),
                size: const Size.square(39),
                painter: _Vessel(animation, ml, dark),
              ),
            ),
            const SizedBox(height: 7),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

abstract class _Liquid extends CustomPainter {
  _Liquid(this.motion, this.dark) : super(repaint: motion);
  final Animation<double> motion;
  final bool dark;
  double get eased => Curves.easeInOutCubic.transform(motion.value);
  double get phase => motion.value * math.pi * 2;
  Color get accent => dark ? Metric.water.accent : const Color(0xff2363ad);

  void pour(
    Canvas c,
    Path mask,
    Rect bounds,
    double amount, {
    bool small = false,
  }) {
    if (amount <= 0) return;
    c.save();
    c.clipPath(mask, doAntiAlias: true);
    final wave = math.sin(math.pi * motion.value);
    final height = bounds.height;
    final y = bounds.bottom - height * amount;
    final amplitude = math.min(
      height * (.012 + .032 * wave),
      height * math.min(amount, 1 - amount),
    );
    final surface = dark ? const Color(0xff428fca) : const Color(0xff83cbff);
    final deep = dark ? const Color(0xff164783) : const Color(0xff539fec);
    for (final back in [true, false]) {
      final path = Path()..moveTo(bounds.left, bounds.bottom + 1);
      final shift = (back ? -1 : 1) * phase + (back ? 1.4 : 0);
      for (int i = 0; i <= 48; i++) {
        final x = i / 48;
        final dy =
            amplitude *
            (math.sin(x * math.pi * 2 + shift) +
                .22 * math.sin(x * math.pi * 4 - shift));
        path.lineTo(
          bounds.left + bounds.width * x,
          y + dy - (back ? amplitude * .5 : 0),
        );
      }
      path.lineTo(bounds.right, bounds.bottom + 1);
      path.close();
      final paint = Paint();
      if (back) {
        paint.color = accent.withValues(alpha: .55);
      } else {
        paint.shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: small
                  ? [Metric.water.accent, const Color(0xff2777df)]
                  : [surface, deep],
            ).createShader(
              Rect.fromLTRB(
                bounds.left,
                y - amplitude,
                bounds.right,
                bounds.bottom,
              ),
            );
      }
      c.drawPath(path, paint);
    }
    if (wave > 0) {
      for (int i = 0; i < (small ? 3 : 8); i++) {
        final p = (motion.value * 1.8 + i * .37) % 1;
        final x =
            bounds.left +
            bounds.width *
                (.16 + ((i * .23) % .68) + .025 * math.sin(phase + i));
        final by = lerpDouble(bounds.bottom, y, p)!;
        c.drawCircle(
          Offset(x, by),
          height * (small ? .033 : .013) * (1 - .35 * p),
          Paint()
            ..color = Colors.white.withValues(
              alpha: .52 * wave * math.sin(p * math.pi),
            ),
        );
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _Liquid old) =>
      old.motion != motion || old.dark != dark;
}

class _Vessel extends _Liquid {
  _Vessel(Animation<double> animation, this.ml, bool dark)
    : super(animation, dark);
  final int ml;
  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.scale(s.width / 40, s.height / 40);
    final drop = ml == 1000;
    final path = drop
        ? (Path()
            ..moveTo(20, 2)
            ..cubicTo(17, 7, 6, 17, 6, 24)
            ..cubicTo(6, 42, 34, 42, 34, 24)
            ..cubicTo(34, 17, 23, 7, 20, 2)
            ..close())
        : (Path()
            ..moveTo(8, 4)
            ..lineTo(32, 4)
            ..quadraticBezierTo(34, 4, 33.6, 6)
            ..lineTo(30, 34)
            ..quadraticBezierTo(29.6, 37, 27, 37)
            ..lineTo(13, 37)
            ..quadraticBezierTo(10.4, 37, 10, 34)
            ..lineTo(6.4, 6)
            ..quadraticBezierTo(6, 4, 8, 4)
            ..close());
    c.drawPath(path, Paint()..color = accent.withValues(alpha: .13));
    pour(
      c,
      path,
      path.getBounds().intersect(const Rect.fromLTWH(0, 2, 40, 35.6)),
      eased * ml / 1000,
      small: true,
    );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.3
      ..color = accent;
    c.drawPath(path, stroke);
    stroke
      ..color = (dark ? Colors.white : accent).withValues(alpha: .78)
      ..strokeWidth = 2;
    if (drop) {
      c.drawArc(const Rect.fromLTWH(11, 15, 18, 18), 1.84, 1.18, false, stroke);
    } else {
      c.drawLine(const Offset(12, 10), const Offset(13.4, 21), stroke);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_Vessel old) => old.ml != ml || super.shouldRepaint(old);
}

class _Reservoir extends _Liquid {
  _Reservoir(Animation<double> animation, this.start, this.end, bool dark)
    : super(animation, dark);
  final double start, end;

  // Invert circular segment area so 10% of the goal covers 10% of the disc.
  double _height(double area) {
    if (area <= 0 || area >= 1) return area;
    double low = 0, high = math.pi;
    for (int i = 0; i < 14; i++) {
      final a = (low + high) / 2;
      if ((a - math.sin(a) * math.cos(a)) / math.pi < area) {
        low = a;
      } else {
        high = a;
      }
    }
    return (1 - math.cos((low + high) / 2)) / 2;
  }

  @override
  void paint(Canvas c, Size s) {
    final progress = lerpDouble(start, end, eased)!;
    final center = s.center(Offset.zero);
    final radius = s.shortestSide / 2 - 9;
    final ring = Rect.fromCircle(center: center, radius: radius);
    final inner = ring.deflate(10);
    final mask = Path()..addOval(inner);
    c.drawPath(mask, Paint()..color = accent.withValues(alpha: .07));
    pour(c, mask, inner, _height(progress));
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 12
      ..color = accent.withValues(alpha: .19);
    c.drawCircle(center, radius, pen);
    if (progress > 0) {
      pen.color = accent;
      c.drawArc(ring, -math.pi / 2, math.pi * 2 * progress, false, pen);
    }
  }

  @override
  bool shouldRepaint(_Reservoir old) =>
      old.start != start || old.end != end || super.shouldRepaint(old);
}
