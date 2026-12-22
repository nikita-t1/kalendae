import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/planner/planner_model.dart';
import 'package:kalendae/preferences.dart';
import 'package:kalendae/store.dart';

void main() {
  late PlannerModel planner;
  setUp(() {
    final store = CalendarStore(Cache(NativeDatabase.memory()));
    addTearDown(store.db.close);
    planner = PlannerModel(store, Preferences(), {'hidden'});
  });

  test('week start changes both grid alignment and row count', () {
    final february = DateTime(2026, 2);
    expect(planner.offset(february), 6);
    expect(planner.rows(february), 5);
    planner.prefs.sunday = true;
    expect(planner.offset(february), 0);
    expect(planner.rows(february), 4);
  });

  test(
    'agenda filters hidden and deleted events and respects exclusive ends',
    () {
      const event = {
        'title': 'Trip',
        'calendarId': 'visible',
        'start': '2026-02-01',
        'end': '2026-02-03',
      };
      planner.store.data = {
        'events': [
          {...event, 'start': '2026-02-02'},
          event,
          {...event, 'calendarId': 'hidden', 'location': 'Paris'},
          {...event, 'deleted': 'pending'},
        ],
      };

      final visible = planner.inRange(DateTime(2026, 2, 2), 1);
      expect(visible.map((a) => a.start.day), [1, 2]);
      expect(planner.inRange(DateTime(2026, 2, 3), 1), isEmpty);
      expect(
        planner.search('PARIS', trash: false).single['calendarId'],
        'hidden',
      );
      expect(planner.search('trip', trash: true).single['deleted'], 'pending');
    },
  );
}
