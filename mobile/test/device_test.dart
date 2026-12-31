import 'package:kalendae/app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

void main() {
  testWidgets(
    'device setup reaches optional server sign-in without an account',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      final store = CalendarStore(Cache(NativeDatabase.memory()));
      addTearDown(store.db.close);
      await tester.pumpWidget(Kalendae(store));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip and use offline'));
      await tester.pumpAndSettle();
      expect(store.deviceOnly, isTrue);
      await tester.tap(find.byIcon(LucideIcons.menu));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Settings'));
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Profile'), findsNothing);
      await tester.tap(find.text('Connect to server'));
      await tester.pumpAndSettle();
      expect(find.text('Username'), findsOneWidget);
      expect(find.text('Skip and use offline'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );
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
