import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

import 'calendar_models.dart';
import 'json.dart';

Json _payload(String source) {
  final value = jsonDecode(source);
  if (value is! Json) throw const FormatException('Invalid cached object');
  return value;
}

Json _queuedEdit(String source) {
  final value = _payload(source);
  if (value.containsKey('_error')) return value;
  try {
    ApiMutation.fromJson(value);
    return value;
  } on FormatException {
    return {...value, '_error': 400};
  }
}

typedef PendingEdit = ({int sequence, Json operation});

class Cache extends GeneratedDatabase {
  Cache(super.e);

  static Future<Cache> open() async {
    final dir = await getApplicationSupportDirectory();
    return Cache(NativeDatabase(File('${dir.path}/kalendae.sqlite')));
  }

  @override
  int get schemaVersion => 1;
  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await customStatement(
        'create table snapshot (id integer primary key, payload text not null)',
      );
      await customStatement(
        'create table jobs (seq integer primary key autoincrement, payload text not null)',
      );
    },
  );
  Future<void> put(Json data, {int id = 1}) => customStatement(
    'insert or replace into snapshot values(?,?)',
    [id, jsonEncode(data)],
  );
  Future<Json?> read({int id = 1}) async {
    final row = await customSelect(
      'select payload from snapshot where id=?',
      variables: [Variable.withInt(id)],
    ).getSingleOrNull();
    return row == null ? null : _payload(row.read<String>('payload'));
  }

  // Changes made by another SQLite connection, including the headless engine.
  Future<int> dataVersion() async => (await customSelect(
    'PRAGMA data_version',
  ).getSingle()).read<int>('data_version');

  Future<List<PendingEdit>> jobs() async {
    final rows = await customSelect('select * from jobs order by seq').get();
    return [
      for (final row in rows)
        (
          sequence: row.read<int>('seq'),
          operation: _queuedEdit(row.read<String>('payload')),
        ),
    ];
  }

  Future<void> clearSnapshot() =>
      customStatement('delete from snapshot where id=1');

  // Never replace another connection's newer snapshot. A skipped batch is
  // safe to replay because its operation IDs remain in the queue.
  Future<bool> reconcile(
    Json snapshot,
    List<int> completed,
    int expectedVersion, [
    Map<int, Json> rejected = const {},
  ]) => transaction(() async {
    if (await dataVersion() != expectedVersion) return false;
    await put(snapshot);
    for (final item in rejected.entries) {
      await resolve(item.key, item.value);
    }
    for (final seq in completed) {
      await customStatement('delete from jobs where seq=?', [seq]);
    }
    return true;
  });

  Future<void> resolve(int seq, Json? op) => op == null
      ? customStatement('delete from jobs where seq=?', [seq])
      : customStatement('update jobs set payload=? where seq=?', [
          jsonEncode(op),
          seq,
        ]);

  Future<void> append(Json op) =>
      customStatement('insert into jobs(payload) values(?)', [jsonEncode(op)]);
}
