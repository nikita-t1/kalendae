import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/store.dart';
import 'package:kalendae/data/import_events.dart';

void main() {
  test(
    'ICS queue preserves series and skips existing and repeated UIDs',
    () async {
      final db = Cache(NativeDatabase.memory());
      addTearDown(db.close);
      await db.put({
        'events': [
          {'calendarId': 'one', 'uid': 'old', 'deleted': 'yesterday'},
        ],
        'calendars': [
          {'id': 'one', 'role': 'owner'},
        ],
      });
      final store = CalendarStore(db);
      await store.refresh();
      await store.queueImport('one', [
        for (final uid in ['old', 'new', 'new'])
          {
            'uid': uid,
            'ics': 'original',
            'data': {'exceptions': []},
          },
      ]);
      expect((await db.jobs()).single.operation['ics'], 'original');
      expect(store.events.last['uid'], 'new');
    },
  );
}
