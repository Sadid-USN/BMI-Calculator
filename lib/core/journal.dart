import 'package:sqflite/sqflite.dart';

/// One local measurement or diary entry. Dates retain local wall time.
class Entry {
  Entry(
    this.kind,
    this.time,
    this.amount, {
    this.label = '',
    this.details = const {},
    int? id,
  }) : id = id ?? _next++;
  static int _next = DateTime.now().microsecondsSinceEpoch;
  final int id;
  final String kind, label;
  final DateTime time;
  final double amount;
  final Map<String, String> details;
  double number(String key) => double.tryParse(details[key] ?? '') ?? 0;
  Map<String, Object> get row => {
    'id': id,
    'kind': kind,
    'time': time.toIso8601String(),
    'amount': amount,
    'label': label,
  };
}

typedef Snapshot = ({Map<String, String> prefs, List<Entry> entries});

class Journal {
  Journal._(this.db);
  final Database db;
  Map<int, Entry> _persisted = {};
  Map<String, String> _preferences = {};
  static Future<Journal> open({String name = 'wellness.db'}) async => Journal._(
    await openDatabase(
      name,
      version: 1,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE prefs (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE entries (id INTEGER PRIMARY KEY, kind TEXT NOT NULL, time TEXT NOT NULL, amount REAL NOT NULL, label TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE details (entry INTEGER, key TEXT, value TEXT NOT NULL, PRIMARY KEY(entry,key))',
        );
      },
    ),
  );
  Future<Snapshot> load() async {
    final prefs = {
      for (final row in await db.query('prefs'))
        row['key'] as String: row['value'] as String,
    };
    final details = <int, Map<String, String>>{};
    for (final r in await db.query('details')) {
      (details[r['entry'] as int] ??= {})[r['key'] as String] =
          r['value'] as String;
    }
    final entries = [
      for (final r in await db.query('entries', orderBy: 'time,id'))
        Entry(
          r['kind'] as String,
          DateTime.parse(r['time'] as String),
          (r['amount'] as num).toDouble(),
          id: r['id'] as int,
          label: r['label'] as String,
          details: details[r['id']] ?? {},
        ),
    ];
    _persisted = {for (final e in entries) e.id: e};
    _preferences = prefs;
    return (prefs: prefs, entries: entries);
  }

  Future<void> save(Snapshot data) async {
    final next = {for (final e in data.entries) e.id: e};
    final batch = db.batch();
    for (final key in _preferences.keys.where(
      (key) => !data.prefs.containsKey(key),
    )) {
      batch.delete('prefs', where: 'key = ?', whereArgs: [key]);
    }
    data.prefs.forEach((key, value) {
      if (_preferences[key] != value)
        batch.insert('prefs', {
          'key': key,
          'value': value,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
    for (final old in _persisted.values) {
      if (identical(next[old.id], old)) continue;
      batch.delete('details', where: 'entry = ?', whereArgs: [old.id]);
      batch.delete('entries', where: 'id = ?', whereArgs: [old.id]);
    }
    for (final e in data.entries) {
      if (identical(_persisted[e.id], e)) continue;
      batch.insert('entries', e.row);
      e.details.forEach(
        (k, v) =>
            batch.insert('details', {'entry': e.id, 'key': k, 'value': v}),
      );
    }
    await batch.commit(noResult: true);
    _persisted = next;
    _preferences = data.prefs;
  }
}
