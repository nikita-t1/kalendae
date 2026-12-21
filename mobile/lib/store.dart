import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

typedef Json = Map<String, dynamic>;

class Cache extends GeneratedDatabase {
  Cache(super.e);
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
  Future<void> put(Json data) => customStatement(
    'insert or replace into snapshot values(1,?)',
    [jsonEncode(data)],
  );
  Future<Json?> read() async {
    final row = await customSelect(
      'select payload from snapshot',
    ).getSingleOrNull();
    return row == null ? null : jsonDecode(row.read<String>('payload')) as Json;
  }

  Future<List<QueryRow>> jobs() =>
      customSelect('select * from jobs order by seq').get();
  Future<void> append(Json op) =>
      customStatement('insert into jobs(payload) values(?)', [jsonEncode(op)]);
}

class RequestFailed implements Exception {
  final int status;
  final String message;
  RequestFailed(this.status, this.message);
  @override
  String toString() => message;
}

class CalendarStore extends ChangeNotifier {
  final Cache db;
  final storage = const FlutterSecureStorage();
  String url = '', token = '', status = '';
  bool syncing = false, rerun = false;
  Json? data;
  int pending = 0;
  List<Json> get calendars => (data?['calendars'] as List? ?? []).cast<Json>();
  List<Json> get events => (data?['events'] as List? ?? []).cast<Json>();
  CalendarStore(this.db);
  static Future<CalendarStore> open() async {
    final dir = await getApplicationSupportDirectory();
    final s = CalendarStore(
      Cache(NativeDatabase(File('${dir.path}/kalendae.sqlite'))),
    );
    s.url = await s.storage.read(key: 'url') ?? '';
    s.token = await s.storage.read(key: 'token') ?? '';
    await s.refresh();
    return s;
  }

  Future<Json> call(String path, [Json? payload]) async {
    final uri = Uri.parse('$url/api/v1/$path');
    final headers = {
      'X-Kalendae': 'android',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
    final response =
        await (payload == null
                ? http.get(uri, headers: headers)
                : http.post(uri, body: jsonEncode(payload), headers: headers))
            .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw RequestFailed(
        response.statusCode,
        'HTTP ${response.statusCode} · $path',
      );
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Json;
  }

  Future<void> login(String address, String user, String password) async {
    final u = Uri.parse(address.trim());
    if (u.scheme != 'https' ||
        u.host.isEmpty ||
        u.userInfo.isNotEmpty ||
        u.hasQuery ||
        u.hasFragment ||
        u.path.length > 1) {
      throw const FormatException('Use https://host');
    }
    if (data != null &&
        (url != u.origin || data!['user']['name'] != user.toLowerCase())) {
      throw StateError('Sign in with the same account');
    }
    url = u.origin;
    final res = await call('login', {
      'name': user,
      'password': password,
      'mobile': true,
    });
    token = res['token'];
    await storage.write(key: 'url', value: url);
    await storage.write(key: 'token', value: token);
    await sync();
    if (data == null || status.isNotEmpty) throw StateError(status);
  }

  Future<void> logout() async {
    if (pending > 0 || syncing) throw StateError('Sync first');
    if (token.isNotEmpty) {
      try {
        await call('logout', {});
      } on RequestFailed catch (e) {
        if (e.status != 401) rethrow;
      }
    }
    await db.customStatement('delete from snapshot');
    await storage.deleteAll();
    token = '';
    data = null;
    status = '';
    notifyListeners();
  }

  Future<void> refresh() async {
    final s = await db.read();
    final jobs = await db.jobs();
    if (s != null) {
      final items = s['events'] as List;
      for (final row in jobs) {
        final op = jsonDecode(row.read<String>('payload')) as Json;
        final i = items.indexWhere((e) => e['id'] == op['id']);
        final old = i < 0 ? <String, dynamic>{} : items[i] as Json;
        final merged = <String, dynamic>{
          ...old,
          ...?op['changes'] as Json?,
          'id': op['id'],
          'calendarId': op['calendarId'],
          'pending': true,
          'deleted': op['kind'] == 'delete' ? 'pending' : null,
        };
        if (i < 0) {
          items.add(merged);
        } else {
          items[i] = merged;
        }
      }
    }
    pending = jobs.length;
    data = s;
    notifyListeners();
  }

  Future<void> change(String kind, Json event, [Json? fields]) async {
    await db.append({
      'kind': kind,
      'opId': const Uuid().v4(),
      'id': event['id'] ?? const Uuid().v4(),
      'calendarId': event['calendarId'],
      'changes': ?fields,
    });
    await refresh();
    unawaited(sync());
  }

  Future<void> sync() async {
    if (token.isEmpty) return;
    if (syncing) {
      rerun = true;
      return;
    }
    syncing = true;
    notifyListeners();
    try {
      final done = <int>[];
      var warning = '';
      for (final row in await db.jobs()) {
        final op = jsonDecode(row.read<String>('payload')) as Json;
        try {
          await call('events', op);
        } on RequestFailed catch (e) {
          if (![403, 404, 410].contains(e.status)) rethrow;
          warning = e.status == 410
              ? 'Deleted event kept in Trash'
              : 'Calendar no longer writable';
        }
        done.add(row.read<int>('seq'));
      }
      final fresh = await call('state');
      await db.transaction(() async {
        await db.put(fresh);
        for (final seq in done) {
          await db.customStatement('delete from jobs where seq=?', [seq]);
        }
      });
      status = warning;
      await refresh();
    } on RequestFailed catch (e) {
      status = e.status == 401 ? 'Sign in again' : e.message;
    } catch (_) {
      status = 'Offline';
    } finally {
      syncing = false;
      notifyListeners();
      if (rerun) {
        rerun = false;
        unawaited(sync());
      }
    }
  }
}
