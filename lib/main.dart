import 'package:firebase_core/firebase_core.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';

import 'features/reminders/reminders_page.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talker_bloc_logger/talker_bloc_logger.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'app/router.dart';
import 'core/journal.dart';
import 'core/sounds.dart';
import 'features/dashboard/dashboard_cubit.dart';
import 'core/theme/roadmap_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    try {
      await Firebase.initializeApp();
    } catch (_) {
      // The local diary must remain usable if the platform configuration fails.
      if (kDebugMode) debugPrint('Firebase initialization failed');
    }
  }
  final services = GetIt.instance;
  services.registerLazySingleton<ReminderService>(ReminderService.new);
  services.registerLazySingleton<Talker>(() => Talker());
  try {
    final journal = await Journal.open();
    final saved = await journal.load();
    services.registerSingleton(journal);
    services.registerSingleton(
      DashboardCubit(null, journal: journal, saved: saved),
    );
  } catch (_) {
    runApp(
      MaterialApp(
        supportedLocales: appLocales,
        localizationsDelegates: appDelegates,
        localeListResolutionCallback: resolveLanguage,
        builder: (context, _) => Scaffold(
          body: SafeArea(
            child: Center(
              child: Text(
                context.tr(
                  'Не удалось открыть дневник. Перезапустите приложение. Данные не перезаписаны.',
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return;
  }
  AppSounds.bind(services<DashboardCubit>());
  services.registerLazySingleton<AppRouter>(
    () => AppRouter(
      model: services<DashboardCubit>(),
      service: services<ReminderService>(),
    ),
  );
  Bloc.observer = TalkerBlocObserver(
    talker: services<Talker>(),
    settings: const TalkerBlocLoggerSettings(
      enabled: kDebugMode,
      printEventFullData: false,
      printStateFullData: false,
      printCreations: true,
      printClosings: true,
    ),
  );
  runApp(MyApp(router: services<AppRouter>()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.router, this.themeMode, this.locale});
  final Locale? locale;
  final ThemeMode? themeMode;
  final AppRouter router;

  @override
  Widget build(BuildContext context) {
    final config = router.config();
    return BlocSelector<
      DashboardCubit,
      DashboardState,
      ({bool light, String? language})
    >(
      bloc: router.diary,
      selector: (s) =>
          (light: s.prefs['light'] == '1', language: s.prefs['language']),
      builder: (_, prefs) => MaterialApp.router(
        title: 'BMI Calculator',
        locale:
            locale ??
            (languages.containsKey(prefs.language)
                ? Locale(prefs.language!)
                : null),
        supportedLocales: appLocales,
        localizationsDelegates: appDelegates,
        localeListResolutionCallback: resolveLanguage,
        theme: ThemeData.light(),
        darkTheme: RoadmapTheme.dark,
        themeMode:
            themeMode ?? (prefs.light ? ThemeMode.light : ThemeMode.dark),
        color: RoadmapTheme.night,
        debugShowCheckedModeBanner: false,
        routerConfig: config,
      ),
    );
  }
}
