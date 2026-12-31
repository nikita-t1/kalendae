import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/app.dart';
import 'package:kalendae/dates.dart';
import 'package:kalendae/planner/day_agenda.dart';
import 'package:kalendae/planner/month_grid.dart';
import 'package:kalendae/store.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final vertical = find.byWidgetPredicate(
    (w) => w is PageView && w.scrollDirection == Axis.vertical,
  );
  final handle = find.byKey(const ValueKey('agenda-handle'));

  Future<void> mountPlanner(WidgetTester tester) async {
    final store = CalendarStore(Cache(NativeDatabase.memory()))
      ..data = {'calendars': [], 'events': []};
    addTearDown(store.db.close);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(Kalendae(store));
    await tester.pumpAndSettle();
  }

  void expectDay(WidgetTester tester, DateTime expected) {
    expect(tester.widget<MonthGrid>(find.byType(MonthGrid)).focus, expected);
    expect(tester.widget<DayAgenda>(find.byType(DayAgenda)).focus, expected);
    expect(
      find
          .byWidgetPredicate(
            (w) =>
                w is Semantics &&
                w.properties.label == iso(expected) &&
                w.properties.selected == true,
          )
          .hitTestable(),
      findsOneWidget,
    );
  }

  testWidgets(
    'a partial month drag tracks the finger, snaps back and leaves labels and divider in place',
    (tester) async {
      await mountPlanner(tester);
      final initial = tester.widget<DayAgenda>(find.byType(DayAgenda)).focus;
      final header = find.byType(WeekdayHeader);
      final top = tester.getTopLeft(header);
      final bottom = tester.getTopLeft(handle);
      final pager = tester.widget<PageView>(vertical).controller!;
      final drag = await tester.startGesture(tester.getCenter(vertical));
      await drag.moveBy(const Offset(0, -25));
      await drag.moveBy(const Offset(0, -95));
      await tester.pump();
      final progress = pager.page! - pager.initialPage;
      expect(progress, inInclusiveRange(.20, .45));
      expect(find.byType(MonthGrid), findsNWidgets(2));
      expect(tester.getTopLeft(header), top);
      expect(tester.getTopLeft(handle), bottom);
      await tester.pump(const Duration(milliseconds: 200));
      await drag.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(pager.page! - pager.initialPage, inExclusiveRange(0, progress));
      await tester.pumpAndSettle();
      expectDay(tester, initial);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'the agenda animates on a month change unless motion is reduced',
    (tester) async {
      await mountPlanner(tester);
      final pager = tester.widget<PageView>(vertical).controller!;
      double opacity() => tester
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: find.byType(DayAgenda),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;
      pager.jumpToPage(pager.initialPage + 1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(opacity(), inExclusiveRange(.35, 1));
      await tester.pumpAndSettle();
      expect(opacity(), 1);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpAndSettle();
      pager.jumpToPage(pager.initialPage);
      await tester.pump();
      expect(opacity(), 1);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'vertical paging keeps the chosen day across February, reverses and supports horizontal paging',
    (tester) async {
      await mountPlanner(tester);
      final start = tester.widget<DayAgenda>(find.byType(DayAgenda)).focus;
      final controller = tester.widget<PageView>(vertical).controller!;
      controller.jumpToPage(controller.initialPage + 1 - start.month);
      await tester.pumpAndSettle();
      final jan = DateTime(start.year, 1, 31);
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == iso(jan),
        ),
      );
      await tester.pumpAndSettle();
      expectDay(tester, jan);
      final before = tester.getTopLeft(handle);
      Future<void> swipe(Offset offset, DateTime day) async {
        await tester.drag(vertical, offset);
        await tester.pumpAndSettle();
        expectDay(tester, day);
        expect(tester.getTopLeft(handle), before);
      }

      const up = Offset(0, -250);
      final feb = DateTime(start.year, 3, 0);
      await swipe(up, feb);
      await swipe(up, DateTime(start.year, 3, 31));
      await swipe(-up, feb);
      await swipe(const Offset(260, 0), jan);
      await swipe(-up, DateTime(start.year - 1, 12, 31));
      await tester.tap(handle);
      await tester.pumpAndSettle();
      expect(vertical, findsNothing);
      await tester.drag(find.byType(MonthGrid), const Offset(-260, 0));
      await tester.pumpAndSettle();
      expectDay(tester, DateTime(start.year, 1, 7));
      await tester.pumpWidget(const SizedBox());
    },
  );
}
