import 'dart:convert';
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
      await store.useDevice('Local');
      await store.change(
        'create',
        {'calendarId': store.calendars.single['id']},
        {
          'title': 'Private fixture',
          'start': '2027-01-03',
          'end': '2027-01-04',
        },
      );
      await store.login(origin, 'alex', 'test-password-only', allowLan: true);
      expect(store.deviceOnly, isFalse);
      expect(
        store.events.any((event) => event['title'] == 'Private fixture'),
        isFalse,
      );
      final token = store.token;
      expect(store.status, isEmpty);
      final event = store.events.firstWhere(
        (e) => e['title'] == 'Climbing updated',
      );
      final export = utf8.decode(
        await store.exportCalendar(event['calendarId']),
      );
      expect(export, contains('BEGIN:VCALENDAR'));
      expect(export, contains('Climbing updated'));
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
      await store.saveProfile('  Phone user  ', '#BE185D');
      expect(store.data!['user']['displayName'], 'Phone user');
      expect(store.data!['user']['avatarColor'], '#BE185D');
      await store.createCalendar('  Phone calendar  ', '#008577');
      final created = store.calendars.singleWhere(
        (c) => c['name'] == 'Phone calendar',
      );
      expect(created['color'], '#008577');
      expect(created['role'], 'owner');
      await store.logout();
      expect(store.deviceOnly, isTrue);
      expect(store.events.single['title'], 'Private fixture');
    },
    skip: origin == null
        ? 'Requires the disposable tests/service.mjs seed'
        : false,
  );
}
