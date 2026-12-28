import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:bmi_calculate/core/theme/field_style.dart';
import 'package:bmi_calculate/core/widgets/primary_button.dart';
import 'package:bmi_calculate/core/l10n/local_digits.dart';
import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../onboarding/onboarding_cubit.dart';
import '../onboarding/onboarding_page.dart';
import 'dashboard_cubit.dart';

extension MetricVisuals on Metric {
  String format(BuildContext context, double? value) {
    if (value == null) return '—';
    final n = value.toInt();
    final form = Localizations.localeOf(context).languageCode != 'ru'
        ? (n == 1 ? 0 : 2)
        : (n % 100 >= 11 && n % 100 <= 14)
        ? 2
        : switch (n % 10) {
            1 => 0,
            2 || 3 || 4 => 1,
            _ => 2,
          };
    final suffix = switch (this) {
      Metric.steps => ['шаг', 'шага', 'шагов'][form],
      Metric.meals => ['приём', 'приёма', 'приёмов'][form],
      _ => unit,
    };
    return '${display(value)} ${context.tr(suffix)}';
  }

  IconData get icon => switch (this) {
    Metric.weight => Icons.monitor_weight_outlined,
    Metric.water => Icons.water_drop_rounded,
    Metric.steps => Icons.directions_walk_rounded,
    Metric.energy => Icons.local_fire_department_rounded,
    Metric.meals => Icons.restaurant_rounded,
  };
  Color get accent => switch (this) {
    Metric.weight => const Color(0xffb2acfa),
    Metric.water => const Color(0xff86caff),
    Metric.steps => const Color(0xff83d1cc),
    Metric.energy => const Color(0xffffbf82),
    Metric.meals => const Color(0xffefa2bd),
  };
}

String display(num? value) => value == null
    ? '—'
    : value
          .toStringAsFixed(2)
          .replaceFirst(RegExp(r'\.?0+$'), '')
          .replaceAll('.', ',');

Future<void> showPanel(BuildContext context, String? title, Widget body) {
  final model = context.read<DashboardCubit>();
  model.refreshDay();
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => BlocProvider.value(
      value: model,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          22,
          0,
          22,
          MediaQuery.viewInsetsOf(context).bottom + 30,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 20),
            ],
            body,
          ],
        ),
      ),
    ),
  );
}

class _MetricIcon extends StatelessWidget {
  const _MetricIcon(this.metric);
  final Metric metric;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tint = colors.brightness == Brightness.dark
        ? metric.accent
        : colors.primary;
    if (metric != Metric.weight) return Icon(metric.icon, color: tint);
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SvgPicture.asset(
        'assets/svg/icons/scale.svg',
        width: 30,
        height: 30,
        excludeFromSemantics: true,
        colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
      ),
    );
  }
}

class MetricForm extends StatelessWidget {
  const MetricForm(this.metric, {super.key, required this.onSaved});
  final VoidCallback onSaved;
  final Metric metric;
  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DashboardCubit>();
    final weight = metric == Metric.weight;
    final value = weight ? cubit.state.profile.kg : cubit.state.values[metric];
    final target = cubit.state.targets[metric];
    final fromFood =
        (metric == Metric.energy || metric == Metric.meals) &&
        cubit.state.list('food', date: cubit.state.day).isNotEmpty;
    double? amount, goal;
    return Form(
      child: Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (fromFood)
              Text(
                context.tr(
                  'Итог рассчитан по дневнику питания. Измените продукты в дневнике или задайте цель здесь.',
                ),
              ),
            for (final isTarget in [if (!fromFood) false, if (!weight) true])
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: FieldLabel(
                  isTarget
                      ? context.tr('Цель (необязательно)')
                      : weight
                      ? context.tr('Текущий вес')
                      : context.tr('Всего за сегодня'),
                  child: TextFormField(
                    initialValue: (isTarget ? target : value)
                        ?.toString()
                        .replaceFirst(RegExp(r'\.0$'), ''),
                    inputFormatters: const [LocalDigits()],
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: weight,
                    ),
                    decoration: fieldStyle(
                      context,
                      prefixIcon: _MetricIcon(metric),
                      suffixText: context.tr(metric.unit),
                    ),
                    validator: (raw) =>
                        !isTarget &&
                            metric == Metric.water &&
                            (metric.parse(raw ?? '') ?? double.infinity) <
                                (value ?? 0)
                        ? context.tr('Уменьшите порцию в истории воды')
                        : isTarget && (raw ?? '').trim().isEmpty
                        ? null
                        : metric.parse(raw ?? '') == null
                        ? context.tr('Проверьте значение')
                        : null,
                    onSaved: (raw) {
                      if (isTarget) {
                        goal = metric.parse(raw ?? '');
                      } else {
                        amount = metric.parse(raw ?? '');
                      }
                    },
                  ),
                ),
              ),
            PrimaryButton(
              onPressed: AppHaptics.press(() {
                final form = Form.of(context);
                if (!form.validate()) return;
                form.save();
                if (fromFood) {
                  cubit.commit(settings: {metric.name: goal?.toString()});
                } else {
                  cubit.record(metric, amount!, target: goal);
                }
                onSaved();
              }),
              label: context.tr('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileForm extends StatelessWidget {
  const ProfileForm({super.key});
  @override
  Widget build(BuildContext context) {
    final dashboard = context.read<DashboardCubit>();
    final p = dashboard.state.profile;
    return BlocProvider(
      create: (_) => OnboardingCubit()
        ..age = p.age?.toString() ?? ''
        ..height = p.meters == null ? '' : display(p.meters! * 100)
        ..weight = p.kg == null ? '' : display(p.kg)
        ..select(p.goal),
      child: BlocBuilder<OnboardingCubit, SetupState>(
        builder: (context, _) {
          final model = context.read<OnboardingCubit>();
          return Form(
            child: Builder(
              builder: (context) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MeasurementFields(model: model),
                  const SizedBox(height: 18),
                  GoalChoices(model: model),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    onPressed: AppHaptics.press(() {
                      if (!Form.of(context).validate()) return;
                      dashboard.updateProfile(model.profile);
                      Navigator.pop(context);
                    }),
                    label: context.tr('Сохранить'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class MetricMenu extends HookWidget {
  const MetricMenu({super.key, this.summary = false});
  final bool summary;

  @override
  Widget build(BuildContext context) {
    final selected = useState<Metric?>(null);
    final metric = selected.value;
    final state = context.watch<DashboardCubit>().state;
    void back() {
      FocusScope.of(context).unfocus();
      selected.value = null;
    }

    return PopScope<void>(
      canPop: metric == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && metric != null) back();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (metric != null)
                IconButton(
                  tooltip: context.tr('Назад'),
                  onPressed: AppHaptics.press(back),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                ),
              Expanded(
                child: Text(
                  context.tr(
                    metric?.label ??
                        (summary ? 'Сводка за сегодня' : 'Внести данные'),
                  ),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              if (metric == null)
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: AppHaptics.press(() => Navigator.pop(context)),
                  icon: const Icon(Icons.close_rounded),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (metric != null)
            MetricForm(metric, onSaved: back)
          else
            for (final m in Metric.values)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                leading: _MetricIcon(m),
                title: Text(context.tr(m.label)),
                subtitle: Text(
                  m.format(
                    context,
                    m == Metric.weight ? state.profile.kg : state.values[m],
                  ),
                ),
                trailing: Icon(
                  summary ? Icons.edit_outlined : Icons.chevron_right,
                ),
                onTap: AppHaptics.press(() => selected.value = m),
              ),
        ],
      ),
    );
  }
}
