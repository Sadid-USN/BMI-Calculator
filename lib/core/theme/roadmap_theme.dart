import 'package:material_ui/material_ui.dart';

abstract final class RoadmapTheme {
  static const night = Color(0xff091521);
  static const panel = Color(0xff1c2c43);
  static const input = Color(0xff233650);
  static const blue = Color(0xffa7cbff);
  static const action = Color(0xff445e9d);
  static Color dockLavender(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xffb4aef2)
      : const Color(0xff6857ac);

  static final dark = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: night,
    canvasColor: night,
    colorScheme: const ColorScheme.dark(
      primary: blue,
      onPrimary: Color(0xff102139),
      primaryContainer: Color(0xff304b76),
      secondary: Color(0xffb4a3ec),
      secondaryContainer: Color(0xff314770),
      onSecondaryContainer: Color(0xffedf3ff),
      surface: night,
      onSurface: Color(0xfff1f5ff),
      onSurfaceVariant: Color(0xffc1cde1),
      surfaceContainerLow: panel,
      surfaceContainer: panel,
      surfaceContainerHigh: input,
      surfaceContainerHighest: Color(0xff2c405b),
      surfaceTint: Colors.transparent,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: panel,
      modalBackgroundColor: panel,
      surfaceTintColor: Colors.transparent,
    ),
  );

  static const dashboard = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xff13243d), Color(0xff0e1b32), Color(0xff061221)],
    stops: [0, .53, 1],
  );
  static const onboarding = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xff203754), Color(0xff152741), Color(0xff0c192e), night],
    stops: [0, .32, .72, 1],
  );
  static const calculator = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xff1c2f44), Color(0xff14233c), night],
  );
  static const card = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xff283c56), panel],
  );
  static const light = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xffdce9fb), Color(0xfff6f7fc), Color(0xffebeafb)],
  );
}

class RoadmapBackground extends StatelessWidget {
  const RoadmapBackground({
    super.key,
    required this.gradient,
    required this.child,
  });
  final Gradient gradient;
  final Widget child;
  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: Theme.of(context).brightness == Brightness.dark
            ? gradient
            : RoadmapTheme.light,
      ),
      child: child,
    ),
  );
}
