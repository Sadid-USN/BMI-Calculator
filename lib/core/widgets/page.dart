import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/roadmap_theme.dart';

class HealthPage extends StatelessWidget {
  const HealthPage(
    this.title, {
    super.key,
    required this.children,
    this.action,
    this.onBack,
    this.bottomNavigationBar,
    this.scrollController,
  });
  final String title;
  final List<Widget> children;
  final Widget? action, bottomNavigationBar;
  final ScrollController? scrollController;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: bottomNavigationBar,
    body: RoadmapBackground(
      gradient: RoadmapTheme.dashboard,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: context.tr('Назад'),
                        onPressed: AppHaptics.press(
                          onBack ?? () => Navigator.maybePop(context),
                        ),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 21,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      action ?? const SizedBox(width: 48),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    // Keep form keys attached while the keyboard reduces the viewport.
                    scrollCacheExtent: const ScrollCacheExtent.pixels(1600),
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 32),
                    children: [
                      for (final child in children)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 15),
                          child: child,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel(this.child, {super.key, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(
        color: Theme.of(context).dividerColor.withValues(alpha: .15),
      ),
    ),
    child: Ink(
      decoration: BoxDecoration(
        gradient: Theme.of(context).brightness == Brightness.dark
            ? RoadmapTheme.card
            : null,
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    ),
  );
}

const headline = TextStyle(
  fontSize: 30,
  fontWeight: FontWeight.w700,
  letterSpacing: -.7,
);
const heading = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);
