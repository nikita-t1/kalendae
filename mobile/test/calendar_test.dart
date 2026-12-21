import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/dates.dart';
import 'package:kalendae/store.dart';
import 'package:kalendae/main.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:material_ui/material_ui.dart';

void main() {
  tz.initializeTimeZones();
  test('Berlin 9am across DST', () {
    final rows = expand(
      {
        'start': '2026-03-23T09:00:00',
        'end': '2026-03-23T10:00:00',
        'zone': 'Europe/Berlin',
        'rule': 'FREQ=WEEKLY;COUNT=2',
      },
      DateTime(2026, 3),
      DateTime(2026, 4),
    );
    expect(rows.map((x) => x.start.toUtc().hour), [8, 7]);
  });
  test('pending event persists in SQLite', () async {
    final db = Cache(NativeDatabase.memory());
    await db.put({'events': [], 'calendars': []});
    final s = CalendarStore(db);
    await s.change('create', {'calendarId': 'one'}, {'title': 'Offline'});
    final restored = CalendarStore(db);
    await restored.refresh();
    expect(restored.pending, 1);
    expect(restored.events.single['title'], 'Offline');
    await db.close();
  });
  testWidgets('empty day swipe changes highlight', (tester) async {
    final db = Cache(NativeDatabase.memory());
    final s = CalendarStore(db)..data = {'events': [], 'calendars': []};
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(Kalendae(s));
    await tester.pumpAndSettle();
    expect(find.text('No events for this day'), findsOneWidget);
    final heading = find.byWidgetPredicate(
      (w) => w is Text && w.data != null && w.data!.contains(', '),
    );
    final before = tester.widget<Text>(heading.first).data;
    await tester.drag(
      find.text('No events for this day'),
      const Offset(-240, 0),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(heading.first).data, isNot(before));
    final month = find.byType(PageView).first;
    final start = tester.getCenter(month);
    final gesture = await tester.startGesture(start);
    await gesture.moveBy(const Offset(-35, 0));
    await gesture.moveBy(const Offset(-100, 0));
    await tester.pump();
    final controller = tester.widget<PageView>(month).controller!;
    expect(controller.page! % 1, greaterThan(0));
    await gesture.moveBy(const Offset(-150, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(controller.page, controller.initialPage + 1);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
}
