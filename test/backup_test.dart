import 'dart:convert';

import 'package:bmi_calculate/core/journal.dart';
import 'package:bmi_calculate/features/dashboard/dashboard_cubit.dart';
import 'package:bmi_calculate/features/settings/backup.dart';
import 'package:bmi_calculate/features/settings/data_privacy.dart';
import 'package:bmi_calculate/features/reminders/reminder_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FailedJournal implements Journal {
  @override
  Future<void> save(Snapshot data) async => throw StateError('write failed');
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class TestReminders extends ReminderService {
  final calls = <Map<String, String>>[];
  @override
  Future<void> sync(Map<String, String> prefs, String language) async {
    calls.add(prefs);
  }
}

void main() {
  final time = DateTime(2026, 2, 15, 14, 23);
  final row = Entry('weight', time, 72.6, details: {'height': '1.75'});
  final data = (
    prefs: {
      'meters': '1.75',
      'reminder.water': '1',
      'reminder.water.extra': '720,840',
      'language': 'en',
    },
    entries: [
      row,
      Entry(
        'food',
        time,
        201.2,
        label: 'Обед',
        details: {'meal': 'Обед', 'grams': '125', 'Белки': '20'},
      ),
      Entry('workout', time, 32, details: {'km': '5.4'}),
    ],
  );
  test('backup preserves settings, ids, details and local time', () {
    final backup = parseBackup(createBackup(data));
    expect(backup.created, isNotNull);
    expect(backup.data.prefs, data.prefs);
    for (final (i, item) in backup.data.entries.indexed) {
      expect(item.row, data.entries[i].row);
      expect(item.details, data.entries[i].details);
    }
  });
  test('legacy file accepted, invalid or damaged files rejected', () {
    final item = {...row.row, 'details': row.details};
    final legacy = {
      'version': 1,
      'settings': data.prefs,
      'entries': [item],
    };
    expect(parseBackup(utf8.encode(jsonEncode(legacy))).created, isNull);
    final damaged = jsonDecode(utf8.decode(createBackup(data)));
    damaged['entries'][0]['amount'] = 75;
    for (final bad in [
      damaged,
      {},
      {...legacy, 'version': 3},
      {
        ...legacy,
        'entries': [item, item],
      },
      {
        ...legacy,
        'settings': {'language': 'xx'},
      },
      for (final override in [
        {'time': '2026-02-31'},
        {'amount': -5},
        {'kind': 'unknown'},
        {
          'details': {'height': 2},
        },
      ])
        {
          ...legacy,
          'entries': [
            {...item, ...override},
          ],
        },
    ]) {
      expect(
        () => parseBackup(utf8.encode(jsonEncode(bad))),
        throwsFormatException,
      );
    }
  });
  test(
    'failed write preserves diary and rolls back reminder changes',
    () async {
      final diary = DashboardCubit(null, journal: FailedJournal());
      addTearDown(diary.close);
      final old = diary.state;
      final service = TestReminders();
      await expectLater(
        replaceDiary(diary, old, data, service, 'en'),
        throwsStateError,
      );
      expect(diary.state, same(old));
      expect(service.calls, [data.prefs, old.prefs]);
    },
  );
  testWidgets(
    'cancel keeps data, confirmation replaces it with reminders off by default',
    (t) async {
      final diary = DashboardCubit(null)
        ..commit(add: [Entry('water', time, 250)]);
      addTearDown(diary.close);
      final old = diary.state;
      var invalid = true;
      await t.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: diary,
            child: Scaffold(
              body: SingleChildScrollView(
                child: DataPrivacy(
                  TestReminders(),
                  pickBackup: () async =>
                      invalid ? utf8.encode('bad file') : createBackup(data),
                ),
              ),
            ),
          ),
        ),
      );
      Future<void> tap(String key) async {
        await t.tap(find.text(key).last);
        await t.pumpAndSettle();
      }

      await tap('Data & privacy');
      expect(find.text('Privacy policy'), findsOneWidget);
      expect(privacyUrl('ru').path, '/privacy/ru');
      expect(privacyUrl('en').path, '/privacy/en');
      expect(privacyUrl('zh'), privacyUrl('en'));
      await tap('Export PDF report');
      for (final title in ['7 days', '30 days', '90 days', 'Year']) {
        expect(find.text(title), findsOneWidget);
      }
      await t.tapAt(const Offset(10, 10));
      await t.pumpAndSettle();
      await tap('Restore data');
      expect(find.textContaining('Restore failed'), findsOneWidget);
      expect(diary.state, same(old));
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      invalid = false;
      await tap('Restore data');
      expect(find.textContaining('Backup entries: 3'), findsOneWidget);
      await tap('Cancel');
      expect(diary.state, same(old));
      await tap('Restore data');
      await tap('Restore data');
      expect(diary.state.entries.length, 3);
      expect(diary.state.prefs['reminder.water'], isNull);
      expect(diary.state.prefs['reminder.water.extra'], '720,840');
      expect(find.text('Data restored'), findsOneWidget);
    },
  );
}
