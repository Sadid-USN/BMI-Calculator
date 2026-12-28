import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';

import '../../core/widgets/primary_button.dart';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'artwork.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key, required this.onStart});
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: CustomPaint(
          painter: MountainSky(dark),
          child: SafeArea(
            minimum: const EdgeInsets.fromLTRB(24, 24, 24, 28),
            child: LayoutBuilder(
              builder: (context, box) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: box.maxWidth,
                      minHeight: box.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          const Spacer(flex: 3),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: reduced ? 1 : 0, end: 1),
                            duration: reduced
                                ? Duration.zero
                                : const Duration(milliseconds: 500),
                            curve: Curves.easeOutCubic,
                            builder: (_, t, child) => Opacity(
                              opacity: t,
                              child: Transform.scale(
                                scale: .9 + .1 * t,
                                child: child,
                              ),
                            ),
                            child: CustomPaint(
                              size: Size.square(
                                (box.maxHeight * .21).clamp(88, 160),
                              ),
                              painter: const GaugeMark(),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'BMI Calculator',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: box.maxWidth < 320 ? 32 : 40,
                              letterSpacing: -1.3,
                              fontWeight: FontWeight.w800,
                              color: dark
                                  ? Colors.white
                                  : const Color(0xff182441),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            context.tr(
                              'Узнайте свой индекс массы тела\nпо росту и весу',
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                              shadows: dark
                                  ? const [
                                      Shadow(
                                        color: Colors.black54,
                                        blurRadius: 8,
                                      ),
                                    ]
                                  : null,
                              color: dark
                                  ? Colors.white
                                  : const Color(0xff263654),
                            ),
                          ),
                          const Spacer(flex: 5),
                          const SizedBox(height: 40),
                          PrimaryButton(
                            label: context.tr('Начать'),
                            onPressed: AppHaptics.press(onStart),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
