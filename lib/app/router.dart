import '../features/settings/settings_page.dart';
import '../features/reminders/reminders_page.dart';
import '../features/analytics/analytics_page.dart';
import '../features/goals/goals_page.dart';
import '../features/measurements/measurements_page.dart';
import '../features/activity/activity_page.dart';
import '../features/water/water_page.dart';
import '../features/nutrition/energy_page.dart';
import '../features/nutrition/add_food.dart';
import '../features/nutrition/diary_page.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../HomePage.dart';
import '../core/widgets/journal_widgets.dart';

import 'package:material_ui/material_ui.dart';

import '../features/bmi/result_page.dart';
import '../core/profile.dart';
import '../features/dashboard/dashboard_cubit.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/onboarding/onboarding_cubit.dart';
import '../features/onboarding/onboarding_page.dart';
import '../features/welcome/welcome_page.dart';

class AppRouter extends RootStackRouter {
  AppRouter({DashboardCubit? model, ReminderService? service})
    : diary = model ?? DashboardCubit(null),
      reminders = service ?? ReminderService();
  final ReminderService reminders;
  final DashboardCubit diary;
  NamedRouteDef screen(String name, Widget page) => NamedRouteDef(
    name: name,
    path: '/${name.toLowerCase()}',
    builder: (_, data) => BlocProvider.value(
      value: data.argsAs<DashboardCubit?>(orElse: () => null) ?? diary,
      child: page,
    ),
  );
  @override
  List<AutoRoute> get routes => [
    NamedRouteDef(
      name: 'Welcome',
      path: '/',
      builder: (context, _) => WelcomePage(
        onStart: () {
          if (diary.state.prefs['started'] == '1') {
            replacePath('/home');
          } else {
            context.router.pushPath('/onboarding');
          }
        },
      ),
    ),
    NamedRouteDef(
      name: 'Onboarding',
      path: '/onboarding',
      builder: (context, _) => BlocProvider(
        create: (_) => OnboardingCubit(),
        child: OnboardingPage(
          onFinish: (profile) {
            diary.updateProfile(
              profile ?? (meters: null, kg: null, age: null, goal: null),
            );
            context.router.replaceAll([const PageRouteInfo('Dashboard')]);
          },
        ),
      ),
    ),
    NamedRouteDef(
      name: 'Dashboard',
      path: '/home',
      builder: (_, data) => BlocProvider.value(
        value: diary,
        child: DashboardPage(
          onCalculate: (cubit) =>
              push(PageRouteInfo<DashboardCubit>('Calculator', args: cubit)),
        ),
      ),
    ),
    NamedRouteDef(
      name: 'Calculator',
      path: '/calculator',
      builder: (_, data) {
        final model = data.argsAs<DashboardCubit?>(orElse: () => null);
        return HomePage(
          profile: model?.state.profile,
          imperial: diary.state.prefs['imperial'] == '1',
          onCalculated: (profile) {
            model?.updateProfile(profile);
            push(PageRouteInfo<Profile>('Result', args: profile));
          },
        );
      },
    ),
    NamedRouteDef(
      name: 'Result',
      path: '/result',
      builder: (_, data) => ResultPage(
        data.argsAs<Profile>(
          orElse: () => (meters: null, kg: null, age: null, goal: null),
        ),
        onHome: () => popUntilRouteWithName('Dashboard'),
      ),
    ),
    screen('Weight', const HistoryPage('weight', 'История веса', 'кг')),
    screen('Nutrition', const DiaryPage()),
    NamedRouteDef(
      name: 'Food',
      path: '/food',
      builder: (_, data) => BlocProvider.value(
        value: diary,
        child: AddFood(data.argsAs<DateTime>(orElse: DateTime.now)),
      ),
    ),
    screen('Energy', const EnergyPage()),
    screen('Water', const WaterPage()),
    screen('Activity', const ActivityPage()),
    screen('Measurements', const MeasurementsPage()),
    screen('Goals', const GoalsPage()),
    screen('Analytics', const AnalyticsPage()),
    screen('Reminders', RemindersPage(reminders)),
    screen('Settings', SettingsPage(reminders)),
  ];
}
