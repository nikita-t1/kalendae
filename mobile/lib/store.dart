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

  // Changes made by another SQLite connection, including the headless engine.
  Future<int> dataVersion() async => (await customSelect(
    'PRAGMA data_version',
  ).getSingle()).read<int>('data_version');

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

Uri serverOrigin(String address, {bool allowLan = false}) {
  final u = Uri.parse(address.trim());
  final ip = InternetAddress.tryParse(u.host);
  final local =
      ip != null &&
      ip.type == InternetAddressType.IPv4 &&
      ip.address == u.host &&
      RegExp(
        r'^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.|127\.)',
      ).hasMatch(u.host);
  if ((u.scheme != 'https' && !(allowLan && u.scheme == 'http' && local)) ||
      u.host.isEmpty ||
      u.userInfo.isNotEmpty ||
      u.hasQuery ||
      u.hasFragment ||
      (u.path.isNotEmpty && u.path != '/') ||
      u.port < 1 ||
      u.port > 65535) {
    throw const FormatException(
      'Use HTTPS or enable HTTP for a private IPv4 address',
    );
  }
  return u;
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
  Future<void> Function(bool pending)? scheduleRetry;
  final bool _background;
  int? _openedVersion;
  bool _retryable = false;
  CalendarStore(this.db, {bool background = false}) : _background = background;
  static Future<CalendarStore> open({bool background = false}) async {
    final dir = await getApplicationSupportDirectory();
    final s = CalendarStore(
      Cache(NativeDatabase(File('${dir.path}/kalendae.sqlite'))),
      background: background,
    );
    if (background) s._openedVersion = await s.db.dataVersion();
    s.url = await s.storage.read(key: 'url') ?? '';
    s.token = await s.storage.read(key: 'token') ?? '';
    await s.refresh();
    return s;
  }

  Future<http.Response> request(String path, [Json? payload]) async {
    final origin = serverOrigin(url, allowLan: true);
    final req =
        http.Request(
            payload == null ? 'GET' : 'POST',
            Uri.parse('${origin.origin}/api/v1/$path'),
          )
          ..followRedirects = false
          ..headers.addAll({
            'X-Kalendae': 'android',
            'Content-Type': 'application/json',
            if (path != 'login' && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          });
    if (payload != null) req.bodyBytes = utf8.encode(jsonEncode(payload));
    final response = await req
        .send()
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw RequestFailed(
        response.statusCode,
        'HTTP ${response.statusCode} · $path',
      );
    }
    return response;
  }

  Future<Json> call(String path, [Json? payload]) async {
    final response = await request(path, payload);
    return jsonDecode(utf8.decode(response.bodyBytes)) as Json;
  }

  Future<void> createCalendar(String name, String color) async {
    await call('calendars', {'name': name.trim(), 'color': color});
    await sync();
  }

  Future<void> login(
    String address,
    String user,
    String password, {
    bool allowLan = false,
  }) async {
    final u = serverOrigin(address, allowLan: allowLan);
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
    await scheduleRetry?.call(true);
    await refresh();
    unawaited(sync());
  }

  // Android retries transient failures. Authentication and rejected edits
  // require the foreground UI, which owns user-facing conflict messages.
  Future<bool> drainOutbox() async {
    if (token.isEmpty || pending == 0) return false;
    await sync();
    return pending > 0 && _retryable;
  }

  Future<void> sync() async {
    if (token.isEmpty) return;
    if (syncing) {
      rerun = true;
      return;
    }
    syncing = true;
    _retryable = true;
    notifyListeners();
    try {
      final version = _openedVersion ?? await db.dataVersion();
      final queue = await db.jobs();
      if (queue.isEmpty && pending != 0) await refresh();
      if (_background && (queue.isEmpty || await db.dataVersion() != version)) {
        return;
      }
      final done = <int>[];
      var warning = '';
      for (final row in queue) {
        final op = jsonDecode(row.read<String>('payload')) as Json;
        try {
          await call('events', op);
        } on RequestFailed catch (e) {
          if (_background || ![403, 404, 410].contains(e.status)) rethrow;
          warning = e.status == 410
              ? 'Deleted event kept in Trash'
              : 'Calendar no longer writable';
        }
        done.add(row.read<int>('seq'));
      }
      final fresh = await call('state');
      await db.transaction(() async {
        // An overlapping writer may have reconciled this batch already.
        // Leave its snapshot intact. Server receipts make replay safe.
        if (await db.dataVersion() != version) {
          if (!_background) rerun = true;
          return;
        }
        await db.put(fresh);
        for (final seq in done) {
          await db.customStatement('delete from jobs where seq=?', [seq]);
        }
      });
      status = warning;
      await refresh();
      if (done.isNotEmpty && pending == 0) await scheduleRetry?.call(false);
    } on RequestFailed catch (e) {
      _retryable = e.status == 408 || e.status == 429 || e.status >= 500;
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
