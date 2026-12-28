import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:bmi_calculate/core/theme/roadmap_theme.dart';
import 'package:bmi_calculate/core/profile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/primary_button.dart';
import 'measurement_field.dart';
import 'onboarding_cubit.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key, required this.onFinish});
  final ValueChanged<Profile?> onFinish;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<OnboardingCubit, SetupState>(
        builder: (context, state) {
          final model = context.read<OnboardingCubit>();
          final stage = state.stage;
          final dark = Theme.of(context).brightness == Brightness.dark;
          final duration = MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220);
          return PopScope(
            canPop: stage == Stage.overview,
            onPopInvokedWithResult: (popped, _) {
              if (!popped) model.back();
            },
            child: Scaffold(
              body: RoadmapBackground(
                gradient: RoadmapTheme.onboarding,
                child: SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 500),
                      child: Form(
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final content = Column(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    IconButton(
                                      tooltip: context.tr('Назад'),
                                      onPressed: AppHaptics.press(() {
                                        if (stage == Stage.overview) {
                                          Navigator.of(context).maybePop();
                                        } else {
                                          model.back();
                                        }
                                      }),
                                      icon: const Icon(
                                        Icons.arrow_back_ios_new_rounded,
                                        size: 21,
                                      ),
                                    ),
                                    Flexible(
                                      child: TextButton(
                                        onPressed: AppHaptics.press(
                                          () => onFinish(null),
                                        ),
                                        style: TextButton.styleFrom(
                                          foregroundColor: dark
                                              ? const Color(0xffbad5fc)
                                              : const Color(0xff324e85),
                                        ),
                                        child: Text(context.tr('Пропустить')),
                                      ),
                                    ),
                                  ],
                                ),
                                Semantics(
                                  header: true,
                                  child: Text(
                                    switch (stage) {
                                      Stage.overview => context.tr(
                                        'Ваш путь к здоровью',
                                      ),
                                      Stage.measurements => context.tr(
                                        'Ваши параметры',
                                      ),
                                      Stage.goal => context.tr('Ваша цель'),
                                    },
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 29,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -.8,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 30),
                                switch (stage) {
                                  Stage.overview => const _Overview(),
                                  Stage.measurements => MeasurementFields(
                                    key: const ValueKey(Stage.measurements),
                                    model: model,
                                  ),
                                  Stage.goal => GoalChoices(model: model),
                                },
                                const SizedBox(height: 36),

                                Semantics(
                                  label: context.tr('Шаг {0} из 3', [
                                    stage.index + 1,
                                  ]),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      for (final step in Stage.values)
                                        AnimatedContainer(
                                          duration: duration,
                                          width: 9,
                                          height: 9,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: step == stage
                                                ? (dark
                                                      ? Colors.white
                                                      : const Color(0xff345892))
                                                : (dark
                                                      ? Colors.white30
                                                      : Colors.black26),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 24),
                                PrimaryButton(
                                  label: stage == Stage.goal
                                      ? context.tr('На главную')
                                      : context.tr('Продолжить'),
                                  onPressed: AppHaptics.press(() {
                                    if (!Form.of(context).validate()) return;
                                    FocusScope.of(context).unfocus();
                                    if (stage == Stage.goal) {
                                      onFinish(model.profile);
                                    } else {
                                      model.next();
                                    }
                                  }),
                                ),
                              ],
                            );
                            return SingleChildScrollView(
                              key: ValueKey(stage),
                              padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
                              // Keep the form mounted as the keyboard changes the viewport.
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: (box.maxHeight - 28).clamp(
                                    0,
                                    double.infinity,
                                  ),
                                ),
                                child: content,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
}

class _Overview extends StatelessWidget {
  const _Overview();
  @override
  Widget build(BuildContext context) => Column(
    children: [
      _FeatureCard(
        Icons.bar_chart_rounded,
        context.tr('Расчёт ИМТ'),
        context.tr('Узнайте индекс массы тела'),
        Color(0xffa6ceff),
      ),
      _FeatureCard(
        Icons.apple_rounded,
        context.tr('Дневник питания'),
        context.tr('Учёт калорий и БЖУ'),
        Color(0xffe1acf3),
      ),
      _FeatureCard(
        Icons.directions_run_rounded,
        context.tr('Личная цель'),
        context.tr('Выберите, как менять вес'),
        Color(0xffa9acff),
      ),
    ],
  );
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard(this.icon, this.title, this.subtitle, this.tint);
  final IconData icon;
  final String title, subtitle;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: dark ? Colors.white12 : Colors.black12),
        gradient: dark
            ? RoadmapTheme.card
            : const LinearGradient(colors: [Colors.white, Color(0xfff6f9ff)]),
      ),
      child: Row(
        children: [
          Container(
            width: 78,
            height: 90,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  tint.withValues(alpha: .38),
                  tint.withValues(alpha: .06),
                ],
              ),
            ),
            child: Icon(
              icon,
              size: 39,
              color: dark ? tint : Color.lerp(tint, Colors.black, .55),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      color: dark
                          ? const Color(0xffd3def0)
                          : const Color(0xff44516a),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MeasurementFields extends StatelessWidget {
  const MeasurementFields({super.key, required this.model});
  final OnboardingCubit model;
  @override
  Widget build(BuildContext context) {
    final imperial = model.imperial;
    return Column(
      children: [
        Text(
          context.tr(
            'Можно заполнить только нужные поля. Данные сохраняются на устройстве.',
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          children: [
            for (final unit in [false, true])
              ChoiceChip(
                label: Text(
                  unit ? context.tr('дюймы, фунты') : context.tr('см, кг'),
                ),
                selected: imperial == unit,
                onSelected: (_) {
                  AppHaptics.tap();
                  model.switchUnits(unit);
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        MeasurementField(
          key: ValueKey(('height', imperial)),
          label: context.tr('Рост'),
          unit: imperial ? context.tr('дюйм') : context.tr('см'),
          icon: Icons.height_rounded,
          initialValue: model.height,
          onChanged: (value) => model.height = value,
          validator: (value) => context.errorText(
            model.validateMeasurement(value, isHeight: true),
          ),
        ),
        const SizedBox(height: 14),
        MeasurementField(
          key: ValueKey(('weight', imperial)),
          label: context.tr('Вес'),
          unit: imperial ? context.tr('фунт') : context.tr('кг'),
          icon: Icons.monitor_weight_outlined,
          initialValue: model.weight,
          onChanged: (value) => model.weight = value,
          validator: (value) => context.errorText(
            model.validateMeasurement(value, isHeight: false),
          ),
        ),
        const SizedBox(height: 14),
        MeasurementField(
          label: context.tr('Возраст'),
          unit: context.tr('лет'),
          icon: Icons.calendar_today_rounded,
          initialValue: model.age,
          onChanged: (value) => model.age = value,
          validator: (s) => context.errorText(model.validateAge(s)),
          integer: true,
        ),
      ],
    );
  }
}

class GoalChoices extends StatelessWidget {
  const GoalChoices({required this.model});
  final OnboardingCubit model;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(context.tr('Выберите цель или продолжите без неё.')),
      const SizedBox(height: 16),
      for (final goal in WeightGoal.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Theme.of(context).dividerColor),
            ),
            selected: model.state.goal == goal,
            leading: Icon(
              [
                Icons.trending_flat,
                Icons.trending_down,
                Icons.trending_up,
              ][goal.index],
            ),
            title: Text(
              [
                context.tr('Поддерживать вес'),
                context.tr('Снизить вес'),
                context.tr('Набрать вес'),
              ][goal.index],
            ),
            trailing: Icon(
              model.state.goal == goal
                  ? Icons.check_circle
                  : Icons.circle_outlined,
            ),
            onTap: AppHaptics.press(
              () => model.select(model.state.goal == goal ? null : goal),
            ),
          ),
        ),
    ],
  );
}
