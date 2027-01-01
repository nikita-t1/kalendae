import 'data/pull.dart';
import 'dart:async';
import 'dart:math';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import 'data/api.dart';
import 'data/calendar_api.dart';
import 'data/device_calendar.dart';
import 'events/split_series.dart';
import 'data/cache.dart';
import 'data/json.dart';

export 'data/api.dart' show RequestFailed, serverOrigin;
export 'data/cache.dart' show Cache;
export 'data/json.dart';

class CalendarStore extends ChangeNotifier {
  final Cache db;
  late final api = CalendarApi(call, request);
  final storage = const FlutterSecureStorage();
  String url = '', token = '', status = '';
  bool syncing = false, rerun = false;
  Json? data;
  bool get deviceOnly => data?['deviceOnly'] == true;
  late final device = DeviceCalendar(db);

  Future<void> useDevice(String name) async {
    if (data != null || pending != 0 || token.isNotEmpty || syncing) return;
    await device.start(name);
    await refresh();
  }

  int pending = 0;
  List<PendingEdit> rejected = [];
  Future<void> resolve(PendingEdit job, bool retry) async {
    if (syncing) return;
    await db.resolve(
      job.sequence,
      retry
          ? (Map<String, dynamic>.from(job.operation)..remove('_error'))
          : null,
    );
    await refresh();
    await sync();
  }

  List<Json> get calendars => (data?['calendars'] as List? ?? []).cast<Json>();
  List<Json> get events => (data?['events'] as List? ?? []).cast<Json>();
  Future<void> Function(bool pending)? scheduleRetry;
  final bool _background;
  int? _openedVersion;
  Timer? _retry;
  int _attempt = 0;
  bool _disposed = false;
  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    super.dispose();
  }

  void _backoff() {
    if (_disposed ||
        _background ||
        !_retryable ||
        pending <= rejected.length ||
        _attempt >= 6) {
      return;
    }
    final floor = min(30000, 1000 << _attempt++);
    _retry = Timer(
      Duration(milliseconds: floor + Random().nextInt(floor)),
      sync,
    );
  }

  bool _retryable = false;
  CalendarStore(this.db, {bool background = false}) : _background = background;
  static Future<CalendarStore> open({bool background = false}) async {
    final store = CalendarStore(await Cache.open(), background: background);
    if (background) store._openedVersion = await store.db.dataVersion();
    store.url = await store.storage.read(key: 'url') ?? '';
    store.token = await store.storage.read(key: 'token') ?? '';
    await store.refresh();
    return store;
  }

  Future<http.Response> request(String path, [Json? payload]) =>
      sendRequest(path, url: url, token: token, payload: payload);

  Future<Json> call(String path, [Json? payload]) async {
    final response = await request(path, payload);
    return jsonDecode(utf8.decode(response.bodyBytes)) as Json;
  }

  Future<void> editCalendar(String id, String name, String color) async {
    final changes = {'id': id, 'name': name.trim(), 'color': color};
    if (deviceOnly) {
      await device.update(
        (s) => (s['calendars'] as List)
            .cast<Json>()
            .singleWhere((c) => c['id'] == id)
            .addAll(changes),
      );
      return refresh();
    }
    await api.saveCalendar(
      ApiSaveCalendarRequest(id: id, name: name.trim(), color: color),
    );
    await sync();
  }

  Future<void> createCalendar(String name, String color) async {
    if (deviceOnly) {
      await device.update(
        (s) => s['calendars'].add(device.calendar(name, color)),
      );
      return refresh();
    }
    await api.saveCalendar(
      ApiSaveCalendarRequest(name: name.trim(), color: color),
    );
    await sync();
  }

  Future<void> saveProfile(String displayName, String avatarColor) async {
    await api.saveProfile(
      ApiSaveProfileRequest(
        displayName: displayName.trim(),
        avatarColor: avatarColor,
      ),
    );
    await sync();
  }

  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    await api.changePassword(
      ApiChangePasswordRequest(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
    );
  }

  Future<List<Json>> searchCities(String city, String language) async {
    final data = await api.weatherSearch(
      ApiWeatherSearchRequest(city: city.trim(), language: language),
    );
    return data.places.map((p) => p.toJson()).toList();
  }

  Future<Json> forecast(Json place) async {
    final data = await api.weatherForecast(
      ApiWeatherForecastRequest.fromJson(place),
    );
    return data.days.map((k, v) => MapEntry(k, v.toJson()));
  }

  Future<void> dismissInbox(String revision) async {
    await api.dismiss(ApiDismissRequest(rev: revision));
    await sync();
  }

  Future<Uint8List> exportCalendar(String id) => api.exportCalendar(id);

  Future<void> login(
    String address,
    String user,
    String password, {
    bool allowLan = false,
  }) async {
    final u = serverOrigin(address, allowLan: allowLan);
    if (!deviceOnly &&
        data != null &&
        (url != u.origin || data!['user']['name'] != user.toLowerCase())) {
      throw StateError('Sign in with the same account');
    }
    url = u.origin;
    final res = await api.login(
      ApiLoginRequest(name: user, password: password, mobile: true),
    );
    if (deviceOnly) {
      final session = CalendarApi((path, [body]) async {
        final response = await sendRequest(
          path,
          url: url,
          token: res.token!,
          payload: body,
        );
        return jsonDecode(utf8.decode(response.bodyBytes)) as Json;
      }, request);
      final snapshot = await pull(session, null);
      await storage.write(key: 'url', value: url);
      await storage.write(key: 'token', value: res.token!);
      await db.put(snapshot);
      token = res.token!;
      status = '';
      return refresh();
    }
    token = res.token!;
    await storage.write(key: 'url', value: url);
    await storage.write(key: 'token', value: token);
    await sync();
    if (data == null || status.isNotEmpty) throw StateError(status);
  }

  Future<void> logout() async {
    if (deviceOnly) return;
    if (pending > 0 || syncing) throw StateError('Sync first');
    if (token.isNotEmpty) {
      try {
        await api.logout();
      } on RequestFailed catch (e) {
        if (e.status != 401) rethrow;
      }
    }
    _retry?.cancel();
    _attempt = 0;
    await db.clearSnapshot();
    await storage.deleteAll();
    token = '';
    data = await device.read();
    status = '';
    notifyListeners();
  }

  Future<void> refresh() async {
    final s = await db.read();
    final jobs = await db.jobs();
    rejected = jobs.where((j) => j.operation.containsKey('_error')).toList();
    if (s != null) {
      final items = s['events'] as List;
      for (final row in jobs) {
        final op = row.operation;
        if (op.containsKey('_error')) continue;
        final i = items.indexWhere((e) => e['id'] == op['id']);
        if (i < 0 && op['kind'] != 'create') continue;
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
    data = s ?? (jobs.isEmpty && token.isEmpty ? await device.read() : null);
    notifyListeners();
  }

  Future<void> revise(
    Json event,
    Json fields, {
    String? futureFrom,
    String? moveTo,
  }) async {
    final op = const Uuid().v4();
    if (deviceOnly) {
      await device.update((snapshot) {
        final events = (snapshot['events'] as List).cast<Json>();
        final row = events.singleWhere((e) => e['id'] == event['id']);
        if (moveTo != null) {
          row.addAll({...fields, 'calendarId': moveTo});
        } else {
          events.add(splitSeries(row, fields, futureFrom!, op));
        }
      });
      return refresh();
    }
    if (pending != 0) throw StateError('Sync first');
    await api.mutate(
      ApiMutation(
        id: event['id'],
        calendarId: event['calendarId'],
        kind: 'update',
        changes: ApiMutationChanges.fromJson(fields),
        opId: op,
        expectedRev: event['rev'],
        futureFrom: futureFrom,
        moveTo: moveTo,
      ),
    );
    await sync();
  }

  Future<void> change(String kind, Json event, [Json? fields]) async {
    if (deviceOnly) {
      await device.change(kind, event, fields);
      return refresh();
    }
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
    if (token.isEmpty || deviceOnly) return;
    if (syncing) {
      rerun = true;
      return;
    }
    _retry?.cancel();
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
      final failed = <int, Json>{};
      final blocked = <String>{};
      for (final row in queue) {
        final op = row.operation;
        final id = op['id'] is String ? op['id'] as String : null;
        if (op['_error'] == 424) op.remove('_error');
        if (op.containsKey('_error') || blocked.contains(id)) {
          if (id != null) blocked.add(id);
          failed[row.sequence] = {...op, '_error': op['_error'] ?? 424};
          continue;
        }
        try {
          await api.mutate(ApiMutation.fromJson(op));
        } on RequestFailed catch (e) {
          if (![400, 403, 404, 409, 410, 413, 422].contains(e.status)) rethrow;
          failed[row.sequence] = {...op, '_error': e.status};
          if (id != null) blocked.add(id);
          continue;
        }
        done.add(row.sequence);
      }
      final fresh = await pull(api, await db.read());

      final allowed = (fresh['calendars'] as List?)
          ?.map((c) => c['id'])
          .toSet();
      if (allowed != null) {
        failed.updateAll(
          (_, op) => allowed.contains(op['calendarId'])
              ? op
              : {'_error': 403, '_removed': true},
        );
      }
      final applied = await db.reconcile(fresh, done, version, failed);
      _attempt = 0;
      if (!applied && !_background) rerun = true;
      status = failed.isEmpty ? '' : 'Review unsent edits';
      if (failed.isNotEmpty) _retryable = false;
      await refresh();
      if (done.isNotEmpty && pending == 0) await scheduleRetry?.call(false);
    } on RequestFailed catch (e) {
      _retryable = e.status == 408 || e.status == 429 || e.status >= 500;
      status = e.status == 401 ? 'Sign in again' : e.message;
      _backoff();
    } catch (_) {
      status = 'Offline';
      _backoff();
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
