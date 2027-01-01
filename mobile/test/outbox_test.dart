import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/store.dart';

class Worker extends CalendarStore {
  Worker(super.db) : super(background: true) {
    token = 'fixture';
  }
  final submitted = <Json>[];
  int? failure;
  String? failId;
  Future<void> Function()? beforePull;

  @override
  Future<Json> call(String path, [Json? payload]) async {
    if (path == 'events') {
      submitted.add(payload!);
      if (failure != null && (failId == null || payload['id'] == failId)) {
        throw RequestFailed(failure!, 'HTTP $failure');
      }
      return {
        'id': payload['id'],
        'calendarId': 'one',
        'uid': 'fixture',
        'ics': 'fixture',
        'title': 'Example',
        'start': '2027-01-01',
        'end': '2027-01-02',
        'rule': '',
        'zone': '',
        'notes': '',
        'location': '',
        'url': '',
        'exceptions': [],
        'reminders': [],
        'rev': '1',
      };
    }
    expect(path, 'sync');
    await beforePull?.call();
    return {
      'events': [],
      'cursor': {'scope': 'server', 'rev': '1'},
      'reset': true,
      'more': false,
      'cutoff': '2026-01-01',
      'user': {
        'id': 'one',
        'name': 'user',
        'admin': false,
        'displayName': 'User',
        'avatarColor': '#3F51B5',
      },
      'calendars': [
        {'id': 'one', 'role': 'owner', 'color': '#3F51B5', 'name': 'Fixture'},
      ],
      'inbox': [],
    };
  }
}

void main() {
  test(
    'a malformed persisted operation is retained without blocking other events',
    () async {
      final db = Cache(NativeDatabase.memory());
      addTearDown(db.close);
      await db.put({'events': []});
      await db.append({
        'calendarId': 'one',
        'id': 'bad',
        'kind': 'create',
        'changes': 42,
      });
      await db.append({
        'calendarId': 'one',
        'id': 'good',
        'kind': 'create',
        'opId': 'fixture',
      });
      final worker = Worker(db);
      await worker.sync();
      expect(worker.submitted.single['id'], 'good');
      expect(worker.rejected.single.operation['_error'], 400);
      expect(worker.rejected.single.operation['changes'], 42);
    },
  );
  test('a rejected event blocks only dependent edits until retry', () async {
    final db = Cache(NativeDatabase.memory());
    addTearDown(db.close);
    await db.put({'events': []});
    for (final id in ['a', 'a', 'b']) {
      await db.append({
        'opId': 'fixture',
        'calendarId': 'one',
        'id': id,
        'kind': 'create',
      });
    }
    final worker = Worker(db)
      ..failure = 422
      ..failId = 'a';
    await worker.sync();
    expect(worker.submitted.map((e) => e['id']), ['a', 'b']);
    expect(worker.rejected.map((j) => j.operation['_error']), [422, 424]);
    worker.failure = null;
    await worker.resolve(worker.rejected.first, true);
    expect(worker.submitted.map((e) => e['id']), ['a', 'b', 'a', 'a']);
    expect(await db.jobs(), isEmpty);
  });
  test(
    'offline save schedules work, transient retry reuses IDs and clears the queue',
    () async {
      final db = Cache(NativeDatabase.memory());
      addTearDown(db.close);
      await db.put({'events': []});
      final scheduled = <bool>[];
      final app = CalendarStore(db)
        ..scheduleRetry = (pending) async {
          expect(await db.jobs(), isNotEmpty);
          scheduled.add(pending);
        };
      await app.change(
        'create',
        {'calendarId': 'one'},
        {'title': 'Saved offline'},
      );
      expect(scheduled, [true]);
      final worker = Worker(db)..failure = 503;
      await worker.refresh();
      expect(await worker.drainOutbox(), isTrue);
      expect(await db.jobs(), hasLength(1));
      worker.failure = null;
      expect(await worker.drainOutbox(), isFalse);
      expect(worker.submitted[0], worker.submitted[1]);
      expect(worker.submitted[1]['changes']['title'], 'Saved offline');
      expect(await db.jobs(), isEmpty);
      expect((await db.read())!['cursor']['scope'], 'server');
      expect(await worker.drainOutbox(), isFalse);
      expect(worker.submitted, hasLength(2));
    },
  );

  test(
    'background sign-in and permission errors retain edits for the user',
    () async {
      final db = Cache(NativeDatabase.memory());
      addTearDown(db.close);
      await db.put({'events': []});
      await db.append({
        'opId': 'fixture',
        'calendarId': 'one',
        'id': 'offline',
        'kind': 'create',
      });
      final worker = Worker(db);
      await worker.refresh();
      for (final code in [401, 403, 410, 413]) {
        final job = (await db.jobs()).single;
        await db.resolve(job.sequence, job.operation..remove('_error'));
        worker.failure = code;
        expect(await worker.drainOutbox(), isFalse);
        expect(await db.jobs(), hasLength(1));
        expect(
          (await db.jobs()).single.operation['_error'],
          code == 401 ? null : code,
        );
      }
    },
  );

  test(
    'a background pull cannot overwrite another connection’s newer snapshot',
    () async {
      final dir = Directory.systemTemp.createTempSync('kalendae-sync-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/test.sqlite');
      final db = Cache(NativeDatabase(file));
      addTearDown(db.close);
      await db.put({'events': []});
      await db.append({
        'opId': 'fixture',
        'calendarId': 'one',
        'id': 'first',
        'kind': 'create',
      });
      final worker = Worker(db);
      await worker.refresh();
      worker.beforePull = () async {
        final app = Cache(NativeDatabase(file));
        try {
          await app.put({'events': [], 'version': 'newer'});
          await app.append({'id': 'second', 'kind': 'create'});
        } finally {
          await app.close();
        }
      };
      expect(await worker.drainOutbox(), isTrue);
      expect((await db.read())!['version'], 'newer');
      expect(await db.jobs(), hasLength(2));
    },
  );
}
