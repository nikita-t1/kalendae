import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/dates.dart';
import 'package:kalendae/store.dart';
import 'package:kalendae/app.dart';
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
  testWidgets(
    'agenda follows a drag, settles both ways and keeps the selected week',
    (tester) async {
      final db = Cache(NativeDatabase.memory());
      addTearDown(db.close);
      final s = CalendarStore(db)..data = {'events': [], 'calendars': []};
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(Kalendae(s));
      await tester.pumpAndSettle();
      final handle = find.byKey(const ValueKey('agenda-handle'));
      double top() => tester.getTopLeft(handle).dy;
      final month = top();
      final selected = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.selected == true &&
            w.properties.button == true,
      );
      final label = tester.widget<Semantics>(selected).properties.label;
      await tester.tap(handle);
      await tester.pumpAndSettle();
      final week = top();
      expect(week, lessThan(month));
      expect(selected.hitTestable(), findsOneWidget);

      for (final expanding in [true, false]) {
        final from = expanding ? week : month;
        final to = expanding ? month : week;
        final drag = await tester.startGesture(tester.getCenter(handle));
        await drag.moveBy(Offset(0, expanding ? 25 : -25));
        await drag.moveBy(Offset(0, (to - from) * .65));
        await tester.pump();
        final partial = top();
        expect(partial, closeTo(from + (to - from) * .65, 1));
        await tester.pump(const Duration(milliseconds: 150));
        await drag.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        expect((top() - to).abs(), lessThan((partial - to).abs()));
        expect((top() - to).abs(), greaterThan(1));
        await tester.pumpAndSettle();
        expect(top(), closeTo(to, 1));
        expect(
          tester.widget<Semantics>(selected.hitTestable()).properties.label,
          label,
        );
      }

      // Drag down on empty agenda space, then cancel to return to the week.
      final drag = await tester.startGesture(
        tester.getCenter(find.text('No events for this day')),
      );
      await drag.moveBy(const Offset(0, 25));
      await drag.moveBy(const Offset(0, 60));
      await tester.pump();
      expect(top(), greaterThan(week));
      await drag.cancel();
      await tester.pumpAndSettle();
      expect(top(), closeTo(week, 1));
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('scrolling a busy day does not move the panel', (tester) async {
    final db = Cache(NativeDatabase.memory());
    addTearDown(db.close);
    final today = date(DateTime.now());
    final s = CalendarStore(db)
      ..data = {
        'calendars': [
          {'id': 'work', 'name': 'Work', 'role': 'owner', 'color': '#4398EE'},
        ],
        'events': [
          for (int i = 0; i < 20; i++)
            {
              'id': '$i',
              'calendarId': 'work',
              'title': 'Event $i',
              'start': iso(today),
              'end': iso(date(today, 1)),
            },
        ],
      };
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(Kalendae(s));
    await tester.pumpAndSettle();
    final handle = find.byKey(const ValueKey('agenda-handle'));
    final before = tester.getTopLeft(handle);
    expect(find.text('Event 0').hitTestable(), findsOneWidget);
    await tester.drag(find.text('Event 0'), const Offset(-260, 0));
    await tester.pumpAndSettle();
    expect(find.text('No events for this day'), findsOneWidget);
    await tester.drag(handle, const Offset(260, 0));
    await tester.pumpAndSettle();
    expect(find.text('Event 0').hitTestable(), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -230));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(handle), before);
    expect(find.text('Event 0').hitTestable(), findsNothing);
    await tester.pumpWidget(const SizedBox());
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
