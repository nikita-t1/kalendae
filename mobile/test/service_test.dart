import 'dart:io';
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
      final store = CalendarStore(db)..url = origin;
      final auth = await store.call('login', {
        'name': 'alex',
        'password': 'test-password-only',
        'mobile': true,
      });
      store.token = auth['token'];
      await store.sync();
      expect(store.status, isEmpty);
      final event = store.events.firstWhere(
        (e) => e['title'] == 'Climbing updated',
      );
      store.token = '';
      await store.change('update', event, {'location': 'Boulder hall'});
      expect(store.pending, 1);
      expect(
        store.events.firstWhere((e) => e['id'] == event['id'])['pending'],
        true,
      );
      final second = CalendarStore(db)
        ..url = origin
        ..token = auth['token'];
      await second.refresh();
      await second.sync();
      expect(second.status, isEmpty);
      expect(second.pending, 0);
      final saved = second.events.firstWhere((e) => e['id'] == event['id']);
      expect(saved['location'], 'Boulder hall');
      expect(saved['zone'], 'Europe/Berlin');
      await second.call('logout', {});
    },
    skip: origin == null
        ? 'Requires the disposable tests/service.mjs seed'
        : false,
  );
}
