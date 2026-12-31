import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

void main() {
  test(
    'device calendars persist across restart and server snapshot replacement',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final db = Cache(NativeDatabase.memory());
      addTearDown(db.close);
      final store = CalendarStore(db);
      await store.useDevice('Local');
      await store.createCalendar('Home', '#112233');
      await store.change(
        'create',
        {'calendarId': store.calendars.last['id']},
        {'title': 'Private'},
      );
      final restarted = CalendarStore(db);
      await restarted.refresh();
      expect(restarted.deviceOnly, isTrue);
      await restarted.change('update', restarted.events.single, {
        'title': 'Updated',
      });
      await restarted.change('delete', restarted.events.single);
      expect(restarted.events.single['deleted'], isNotNull);
      await restarted.change('restore', restarted.events.single);
      expect(restarted.events.single['deleted'], isNull);
      expect(await db.jobs(), isEmpty);
      await db.put({'events': [], 'calendars': []});
      await restarted.refresh();
      expect(restarted.events, isEmpty);
      await restarted.logout();
      expect(restarted.events.single['title'], 'Updated');
    },
  );
}
