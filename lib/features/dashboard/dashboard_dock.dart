import 'package:auto_route/auto_route.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/haptics.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/roadmap_theme.dart';
import '../../core/widgets/journal_widgets.dart';
import 'dashboard_sheets.dart';

enum DockTab { home, analytics, profile }

class DashboardDock extends StatelessWidget {
  const DashboardDock(this.scroll, {super.key, this.tab = DockTab.home});
  final ScrollController scroll;
  final DockTab tab;

  @override
  Widget build(BuildContext context) {
    final analytics = tab == DockTab.analytics;
    final profile = tab == DockTab.profile;
    final colors = Theme.of(context).colorScheme;
    final lavender = RoadmapTheme.dockLavender(colors.brightness);
    void scrollToTop() {
      if (!scroll.hasClients) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        scroll.jumpTo(0);
      } else {
        scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    }

    return Material(
      color: colors.surface,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: colors.onSurface.withValues(alpha: .1)),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              _Tab(
                _Glyph.home,
                context.tr('Главная'),
                tooltip: context.tr('Сегодня'),
                selected: tab == DockTab.home,
                onTap: tab == DockTab.home
                    ? scrollToTop
                    : () => context.router.popUntilRouteWithName('Dashboard'),
              ),
              _Tab(
                _Glyph.weight,
                context.tr('Трекер'),
                tooltip: context.tr('Записать вес'),
                onTap: () => context.openPage('Weight'),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        lavender.withValues(alpha: .25),
                        lavender.withValues(alpha: .09),
                      ],
                    ),
                    border: Border.fromBorderSide(
                      BorderSide(color: lavender.withValues(alpha: .45)),
                    ),
                  ),
                  child: IconButton(
                    tooltip: context.tr('Внести данные'),
                    style: IconButton.styleFrom(
                      fixedSize: const Size.square(50),
                      foregroundColor: lavender,
                    ),
                    onPressed: AppHaptics.press(
                      () => showPanel(context, null, const MetricMenu()),
                    ),
                    icon: SvgPicture.asset(
                      'assets/svg/icons/add.svg',
                      colorFilter: ColorFilter.mode(lavender, BlendMode.srcIn),
                      width: 30,
                      height: 30,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
              _Tab(
                _Glyph.analytics,
                context.tr('Аналитика'),
                selected: analytics,
                onTap: analytics
                    ? scrollToTop
                    : () {
                        if (profile)
                          context.router.popUntilRouteWithName('Dashboard');
                        context.openPage('Analytics');
                      },
              ),
              _Tab(
                _Glyph.profile,
                context.tr('Профиль'),
                selected: profile,
                onTap: profile
                    ? () => Navigator.maybePop(context)
                    : () => context.openPage('Settings'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _Glyph { home, weight, analytics, profile }

class _Tab extends StatelessWidget {
  const _Tab(
    this.glyph,
    this.label, {
    required this.onTap,
    this.tooltip,
    this.selected = false,
  });
  final _Glyph glyph;
  final bool selected;
  final String label;
  final String? tooltip;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final tint = selected ? colors.onSurface : colors.onSurfaceVariant;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: Tooltip(
          message: tooltip ?? label,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: AppHaptics.press(onTap),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgPicture.asset(
                    'assets/svg/icons/${glyph.name}.svg',
                    width: 26,
                    height: 26,
                    excludeFromSemantics: true,
                    colorFilter: ColorFilter.mode(
                      RoadmapTheme.dockLavender(colors.brightness),
                      BlendMode.srcIn,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.2,
                        color: tint,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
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
}
