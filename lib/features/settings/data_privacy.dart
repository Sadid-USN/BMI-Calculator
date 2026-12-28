import 'package:url_launcher/url_launcher.dart';
import 'package:auto_route/auto_route.dart';
import 'package:file_selector/file_selector.dart' show XTypeGroup, openFile;
import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/haptics.dart';
import '../../core/journal.dart';
import '../../core/l10n/strings.dart';
import '../../core/widgets/journal_widgets.dart';
import '../../core/widgets/page.dart';
import '../dashboard/dashboard_cubit.dart';
import '../reminders/reminder_service.dart';
import 'backup.dart';
import 'diary_report.dart';

Future<Uint8List?> _pickBackup() async {
  final file = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(
        label: 'BMI Calculator',
        extensions: ['json'],
        mimeTypes: ['application/json'],
        uniformTypeIdentifiers: ['public.json'],
      ),
    ],
  );
  if (file == null) return null;
  if (await file.length() > maxBackupBytes) throw const FormatException();
  return file.readAsBytes();
}

bool _active(Map<String, String> prefs) =>
    Reminder.values.any((r) => prefs[r.key] == '1');

Future<void> replaceDiary(
  DashboardCubit diary,
  DashboardState old,
  Snapshot data,
  ReminderService reminders,
  String language,
) async {
  final sync = _active(old.prefs) || _active(data.prefs);
  try {
    if (sync)
      await reminders.sync(data.prefs, data.prefs['language'] ?? language);
    await diary.replaceData(data, old);
  } catch (_) {
    if (sync)
      await reminders.sync(old.prefs, old.prefs['language'] ?? language);
    rethrow;
  }
}

class RestoreDialog extends HookWidget {
  const RestoreDialog(this.backup, this.count, {super.key});
  final Backup backup;
  final int count;
  @override
  Widget build(BuildContext context) {
    final enabled = useState(false);
    return AlertDialog(
      scrollable: true,
      title: Text(context.tr('Восстановить данные')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (backup.created case final date?)
            Text(stamp(date), style: heading),
          Text(
            context.tr(
              'Записей в копии: {0}. На устройстве: {1}. Текущие данные и настройки будут заменены.',
              [backup.data.entries.length, count],
            ),
          ),
          if (_active(backup.data.prefs))
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('Включить напоминания из копии')),
              value: enabled.value,
              onChanged: (v) {
                AppHaptics.tap();
                enabled.value = v;
              },
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: AppHaptics.press(() => Navigator.pop(context)),
          child: Text(context.tr('Отмена')),
        ),
        FilledButton(
          onPressed: AppHaptics.press(() {
            final prefs = {...backup.data.prefs};
            if (!enabled.value) {
              for (final r in Reminder.values) {
                prefs.remove(r.key);
              }
            }
            Navigator.pop<Snapshot>(context, (
              prefs: prefs,
              entries: backup.data.entries,
            ));
          }),
          child: Text(context.tr('Восстановить данные')),
        ),
      ],
    );
  }
}

Uri privacyUrl(String language) => Uri.https(
  'bmi-calculator-c44ad.web.app',
  language == 'ru' ? '/privacy/ru' : '/privacy/en',
);

class DataPrivacy extends HookWidget {
  const DataPrivacy(this.reminders, {super.key, this.pickBackup = _pickBackup});
  final ReminderService reminders;
  final Future<Uint8List?> Function() pickBackup;

  @override
  Widget build(BuildContext context) {
    final busy = useState(false);
    final diary = context.diary;
    final language = Localizations.localeOf(context).languageCode;
    void message(String key) {
      if (context.mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.tr(key))));
    }

    Future<void> run(Future<void> Function() action, String error) async {
      if (busy.value) return;
      busy.value = true;
      try {
        await action();
      } catch (_) {
        message(error);
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    Future<void> export({bool report = false}) async {
      int? days;
      if (report) {
        days = await showModalBottomSheet<int>(
          context: context,
          builder: (ctx) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                ListTile(
                  title: Text(
                    ctx.tr('Экспортировать отчёт PDF'),
                    style: heading,
                  ),
                ),
                for (final p in const {
                  7: '7 дн.',
                  30: '30 дн.',
                  90: '90 дн.',
                  365: 'Год',
                }.entries)
                  ListTile(
                    title: Text(ctx.tr(p.value)),
                    onTap: AppHaptics.press(() => Navigator.pop(ctx, p.key)),
                  ),
              ],
            ),
          ),
        );
        if (days == null || !context.mounted) return;
      }
      diary.refreshDay();
      final state = diary.state;
      final snapshot = (prefs: state.prefs, entries: state.entries);
      if (!report && state.prefs.isEmpty && state.entries.isEmpty) {
        message('За этот период записей нет.');
        return;
      }
      final bytes = report
          ? await diaryReport(state, days!, language)
          : await compute(createBackup, snapshot);
      if (!context.mounted) return;
      final box = context.findRenderObject()! as RenderBox;
      final date = state.day.toIso8601String().split('T').first;
      final name = report ? 'bmi-report-$date.pdf' : 'bmi-backup-$date.json';
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: report ? 'application/pdf' : 'application/json',
            ),
          ],
          fileNameOverrides: [name],
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
      if (result.status == ShareResultStatus.unavailable)
        message('Не удалось открыть экспорт.');
    }

    Future<void> replace({bool delete = false}) async {
      Backup? backup;
      if (!delete) {
        final bytes = await pickBackup();
        if (bytes == null) return;
        backup = bytes.length < 65536
            ? parseBackup(bytes)
            : await compute(parseBackup, bytes);
      }
      if (!context.mounted) return;
      final old = diary.state;
      Snapshot? data;
      if (backup != null) {
        data = await showDialog<Snapshot>(
          context: context,
          builder: (_) => RestoreDialog(backup!, old.entries.length),
        );
      } else if (await confirmDelete(
        context,
        context.tr('Удалить профиль, записи и напоминания с устройства?'),
      )) {
        data = (prefs: {}, entries: []);
      }
      if (data == null || !context.mounted) return;
      final nav = Navigator.of(context, rootNavigator: true);
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const PopScope(
          canPop: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
      try {
        await replaceDiary(
          diary,
          old,
          data,
          reminders,
          resolveLanguage(
            View.of(context).platformDispatcher.locales,
            appLocales,
          ).languageCode,
        );
      } finally {
        if (nav.mounted) nav.pop();
      }
      if (!context.mounted) return;
      if (delete) {
        context.router.replaceAll([const PageRouteInfo('Welcome')]);
      } else {
        message('Данные восстановлены');
      }
    }

    Widget action(
      String key,
      IconData icon,
      Future<void> Function() callback, {
      String error = 'Не удалось открыть экспорт.',
      bool danger = false,
    }) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(context.tr(key)),
      textColor: danger ? Theme.of(context).colorScheme.error : null,
      iconColor: danger
          ? Theme.of(context).colorScheme.error
          : Theme.of(context).colorScheme.primary,
      onTap: busy.value ? null : AppHaptics.press(() => run(callback, error)),
    );
    return Panel(
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        shape: const Border(),
        collapsedShape: const Border(),
        onExpansionChanged: (_) => AppHaptics.tap(),
        leading: const Icon(Icons.lock_outline),
        title: Text(context.tr('Данные и приватность')),
        children: [
          if (busy.value && ModalRoute.isCurrentOf(context) == true)
            const LinearProgressIndicator(),
          action(
            'Политика конфиденциальности',
            Icons.privacy_tip_outlined,
            () async {
              if (!await launchUrl(
                privacyUrl(language),
                mode: LaunchMode.externalApplication,
              )) {
                message('Не удалось открыть ссылку');
              }
            },
            error: 'Не удалось открыть ссылку',
          ),
          const Divider(),
          Text(context.tr('Файлы содержат личные данные и не зашифрованы.')),
          action('Создать резервную копию', Icons.save_alt, export),
          action(
            'Восстановить данные',
            Icons.restore,
            replace,
            error:
                'Не удалось восстановить данные. Проверьте файл и разрешения.',
          ),
          action(
            'Экспортировать отчёт PDF',
            Icons.picture_as_pdf_outlined,
            () => export(report: true),
          ),
          const Divider(),
          action(
            'Удалить все данные',
            Icons.delete_outline,
            () => replace(delete: true),
            error: 'Не удалось завершить удаление.',
            danger: true,
          ),
        ],
      ),
    );
  }
}
