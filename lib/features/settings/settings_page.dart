import 'package:url_launcher/url_launcher.dart';
import 'package:bmi_calculate/core/haptics.dart';
import 'package:bmi_calculate/core/l10n/strings.dart';

import 'package:material_ui/material_ui.dart';

import 'data_privacy.dart';

import '../../core/widgets/journal_widgets.dart';
import '../../core/widgets/page.dart';
import '../dashboard/dashboard_sheets.dart';
import '../reminders/reminders_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage(this.reminders, {super.key});
  final ReminderService reminders;
  @override
  Widget build(BuildContext context) {
    final state = context.data;
    final diary = context.diary;
    final profile = state.profile;
    final accent = Theme.of(context).colorScheme.primary;
    final imperial = state.prefs['imperial'] == '1';
    return HealthPage(
      context.tr('Профиль и настройки'),
      children: [
        Panel(
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: accent.withValues(alpha: .18),
              foregroundColor: accent,
              child: const Icon(Icons.person_outline),
            ),
            title: Text(context.tr('Мой профиль'), style: heading),
            subtitle: Text(
              context.tr('{0} см · {1} кг', [
                display(profile.meters == null ? null : profile.meters! * 100),
                display(profile.kg),
              ]),
            ),
            trailing: const Icon(Icons.edit_outlined),
            onTap: AppHaptics.press(
              () => showPanel(
                context,
                context.tr('Мой профиль'),
                const ProfileForm(),
              ),
            ),
          ),
        ),
        Panel(
          Column(
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(Icons.light_mode_outlined, color: accent),
                activeTrackColor: accent,
                title: Text(context.tr('Светлая тема')),
                value: state.prefs['light'] == '1',
                onChanged: (v) {
                  AppHaptics.tap();
                  diary.commit(settings: {'light': v ? '1' : null});
                },
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(Icons.straighten_rounded, color: accent),
                activeTrackColor: accent,
                title: Text(context.tr('Дюймы и фунты')),
                subtitle: Text(context.tr('Единицы калькулятора')),
                value: imperial,
                onChanged: (v) {
                  AppHaptics.tap();
                  diary.commit(settings: {'imperial': v ? '1' : null});
                },
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(Icons.volume_up_outlined, color: accent),
                title: Text(context.tr('Звуковые эффекты')),
                activeTrackColor: accent,
                value: state.prefs['sounds'] != '0',
                onChanged: (value) {
                  AppHaptics.tap();
                  diary.commit(settings: {'sounds': value ? '1' : '0'});
                },
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(Icons.vibration_rounded, color: accent),
                title: Text(context.tr('Тактильный отклик')),
                activeTrackColor: accent,
                value: state.prefs['haptics'] != '0',
                onChanged: (value) {
                  diary.commit(settings: {'haptics': value ? '1' : '0'});
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.language, color: accent),
                title: Text(context.tr('Язык')),
                subtitle: Text(
                  languages[state.prefs['language']] ??
                      '${context.tr("Как в системе")} · ${languages[Localizations.localeOf(context).languageCode]}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: AppHaptics.press(() async {
                  final choice = await showModalBottomSheet<String>(
                    context: context,
                    showDragHandle: true,
                    useSafeArea: true,
                    isScrollControlled: true,
                    builder: (_) => _LanguageSheet(state.prefs['language']),
                  );
                  if (choice != null && context.mounted) {
                    diary.commit(
                      settings: {'language': choice.isEmpty ? null : choice},
                    );
                  }
                }),
              ),
            ],
          ),
        ),
        Panel(
          Column(
            children: [
              for (final item in [
                (
                  'Reminders',
                  context.tr('Напоминания'),
                  Icons.notifications_outlined,
                ),
                ('Measurements', context.tr('Замеры тела'), Icons.straighten),
                ('Goals', context.tr('Моя цель'), Icons.flag_outlined),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(item.$3, color: accent),
                  title: Text(item.$2),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: AppHaptics.press(() => context.openPage(item.$1)),
                ),
            ],
          ),
        ),
        DataPrivacy(reminders),
        Panel(
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.help_outline, color: accent),
            title: Text(context.tr('Поддержка')),
            trailing: const Icon(Icons.open_in_new),
            onTap: AppHaptics.press(() async {
              final language = Localizations.localeOf(context).languageCode;
              final url = Uri.https(
                'bmi-calculator-c44ad.web.app',
                language == 'ru' ? '/support/ru' : '/support/en',
              );
              try {
                if (await launchUrl(url, mode: LaunchMode.externalApplication))
                  return;
              } catch (_) {
                // Show the same fallback when a browser cannot be opened.
              }
              if (context.mounted)
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(context.tr('Не удалось открыть ссылку')),
                  ),
                );
            }),
          ),
        ),
        Text(
          context.tr(
            'Перед принятием медицинских решений проконсультируйтесь с врачом.',
          ),
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _LanguageSheet extends StatelessWidget {
  const _LanguageSheet(this.language);
  final String? language;
  @override
  Widget build(BuildContext context) {
    final selected = languages.containsKey(language) ? language : '';
    return SafeArea(
      child: FractionallySizedBox(
        heightFactor: .93,
        child: Column(
          children: [
            Text(context.tr('Язык'), style: heading),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final item in {
                    '': context.tr('Как в системе'),
                    ...languages,
                  }.entries)
                    ListTile(
                      selected: item.key == selected,
                      leading: item.key.isEmpty
                          ? const Icon(Icons.language)
                          : null,
                      title: Text(item.value),
                      trailing: item.key == selected
                          ? const Icon(Icons.check_rounded)
                          : null,
                      onTap: AppHaptics.press(
                        () => Navigator.pop(context, item.key),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
