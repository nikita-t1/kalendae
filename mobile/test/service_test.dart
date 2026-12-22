import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/store.dart';

void main() {
  final origin = Platform.environment['TEST_CALENDAR_URL'];
  test(
    'sync an offline Flutter change through the production API',
    () async {
      final uri = Uri.parse(origin!);
      expect(uri.host, '127.0.0.1');
      final db = Cache(NativeDatabase.memory());
      addTearDown(db.close);
      FlutterSecureStorage.setMockInitialValues({});
      final store = CalendarStore(db);
      await store.login(origin, 'alex', 'test-password-only', allowLan: true);
      final token = store.token;
      expect(store.status, isEmpty);
      final event = store.events.firstWhere(
        (e) => e['title'] == 'Climbing updated',
      );
      final export = await store.request('export?id=${event['calendarId']}');
      expect(export.headers['content-type'], startsWith('text/calendar'));
      expect(export.body, contains('BEGIN:VCALENDAR'));
      expect(export.body, contains('Climbing updated'));
      store.token = '';
      await store.change('update', event, {'location': 'Boulder hall'});
      expect(store.pending, 1);
      expect(
        store.events.firstWhere((e) => e['id'] == event['id'])['pending'],
        true,
      );
      final second = CalendarStore(db, background: true)
        ..url = origin
        ..token = token;
      await second.refresh();
      expect(await second.drainOutbox(), isFalse);
      expect(second.status, isEmpty);
      expect(second.pending, 0);
      final saved = second.events.firstWhere((e) => e['id'] == event['id']);
      expect(saved['location'], 'Boulder hall');
      expect(saved['zone'], 'Europe/Berlin');
      store.token = token;
      await store.call('profile', {
        'displayName': 'Phone user',
        'avatarColor': '#BE185D',
      });
      await store.sync();
      expect(store.data!['user']['displayName'], 'Phone user');
      expect(store.data!['user']['avatarColor'], '#BE185D');
      await store.createCalendar('  Phone calendar  ', '#008577');
      final created = store.calendars.singleWhere(
        (c) => c['name'] == 'Phone calendar',
      );
      expect(created['color'], '#008577');
      expect(created['role'], 'owner');
      await second.call('logout', {});
    },
    skip: origin == null
        ? 'Requires the disposable tests/service.mjs seed'
        : false,
  );
}
