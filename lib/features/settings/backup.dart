import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../../core/journal.dart';
import '../../core/l10n/strings.dart';
import '../../core/profile.dart';
import '../dashboard/dashboard_cubit.dart';
import '../nutrition/diary_page.dart' show meals, macros;
import '../reminders/reminder_service.dart';

const maxBackupBytes = 32 * 1024 * 1024;

Uint8List createBackup(Snapshot data) {
  final content = {
    'version': 2,
    'created': DateTime.now().toIso8601String(),
    'settings': data.prefs,
    'entries': [
      for (final row in data.entries) {...row.row, 'details': row.details},
    ],
  };
  final checksum = sha256.convert(utf8.encode(jsonEncode(content))).toString();
  final bytes = utf8.encode(jsonEncode({...content, 'checksum': checksum}));
  if (bytes.length > maxBackupBytes) throw const FormatException();
  return bytes;
}

typedef Backup = ({Snapshot data, DateTime? created});

void _require(bool valid) {
  if (!valid) throw const FormatException('Invalid backup');
}

DateTime _date(Object? raw) {
  if (raw is! String) throw const FormatException();
  final value = DateTime.tryParse(raw);
  if (value == null ||
      value.isUtc ||
      value.year < 1900 ||
      value.toIso8601String() != raw)
    throw const FormatException();
  return value;
}

Map<String, String> _strings(Object? value) {
  if (value is! Map<String, dynamic> || value.values.any((v) => v is! String))
    throw const FormatException();
  return Map<String, String>.from(value);
}

bool _number(String raw, num min, num max, {bool whole = false}) {
  final value = whole ? int.tryParse(raw) : double.tryParse(raw);
  return value != null && value.isFinite && value >= min && value <= max;
}

bool _validSetting(String key, String value) {
  if (const {'started', 'imperial', 'light', 'haptics', 'sounds'}.contains(key))
    return value == '1' || value == '0';
  if (key == 'language') return languages.containsKey(value);
  if (key == 'goal') return WeightGoal.values.any((g) => g.name == value);
  if (key == 'meters') return _number(value, .01, 3);
  if (key == 'age') return _number(value, 1, 130, whole: true);
  if (key == 'startWeight' || key == 'targetWeight')
    return _number(value, 1, 1000);
  for (final m in Metric.values) {
    if (key == m.name) return _number(value, .01, m.max);
  }
  for (final reminder in Reminder.values) {
    if (key == reminder.key) return value == '1';
    if (key == '${reminder.key}.time')
      return _number(value, 0, 1439, whole: true);
    if (key == '${reminder.key}.weekday')
      return _number(value, 1, 7, whole: true);
  }
  if (key == 'reminder.water.extra') {
    final times = value.split(',');
    return times.length < ReminderSchedule.maxTimes &&
        times.every((v) => _number(v, 0, 1439, whole: true));
  }
  return false;
}

Backup parseBackup(Uint8List bytes) {
  _require(bytes.length <= maxBackupBytes);
  final root = jsonDecode(utf8.decode(bytes));
  if (root is! Map<String, dynamic>) throw const FormatException();
  DateTime? created;
  if (root['version'] == 2) {
    final checksum = root.remove('checksum');
    _require(
      checksum == sha256.convert(utf8.encode(jsonEncode(root))).toString(),
    );
    created = _date(root['created']);
  } else {
    // Files exported by the original "Export JSON" action.
    _require(root['version'] == 1 && root.length == 3);
  }
  final prefs = _strings(root['settings']);
  for (final p in prefs.entries) {
    _require(_validSetting(p.key, p.value));
  }
  final raw = root['entries'];
  if (raw is! List) throw const FormatException();
  _require(prefs.isNotEmpty || raw.isNotEmpty);
  final entries = <Entry>[];
  final ids = <int>{};
  for (final row in raw) {
    if (row is! Map<String, dynamic>) throw const FormatException();
    final id = row['id'],
        kind = row['kind'],
        label = row['label'],
        amount = row['amount'];
    if (id is! int ||
        id <= 0 ||
        !ids.add(id) ||
        kind is! String ||
        label is! String ||
        amount is! num ||
        !amount.isFinite)
      throw const FormatException();
    final details = _strings(row['details']);
    final valid = switch (kind) {
      'weight' => amount >= 1 && amount <= 1000,
      'waist' ||
      'chest' ||
      'hips' ||
      'arm' ||
      'thigh' => amount > 0 && amount <= 1000,
      'workout' => amount > 0 && amount <= 1440 && amount % 1 == 0,
      'product' => amount >= 0 && amount <= 1000,
      'food' =>
        amount >= 0 &&
            amount <= 1000000 &&
            meals.contains(details['meal']) &&
            details.containsKey('grams'),
      'water' ||
      'energy' ||
      'steps' ||
      'meals' => amount >= 0 && amount <= Metric.values.byName(kind).max,
      _ => false,
    };
    _require(valid);
    for (final d in details.entries) {
      _require(switch (d.key) {
        'height' => _number(d.value, .01, 3),
        'km' || 'kcal' => _number(d.value, 0, 100000),
        'meal' => meals.contains(d.value),
        'grams' => _number(d.value, .01, 100000),
        _ => macros.contains(d.key) && _number(d.value, 0, 100000),
      });
    }
    entries.add(
      Entry(
        kind,
        _date(row['time']),
        amount.toDouble(),
        id: id,
        label: label,
        details: details,
      ),
    );
  }
  entries.sort(
    (a, b) =>
        a.time == b.time ? a.id.compareTo(b.id) : a.time.compareTo(b.time),
  );
  return (data: (prefs: prefs, entries: entries), created: created);
}
