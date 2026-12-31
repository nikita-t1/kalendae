import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/app.dart';
import 'package:kalendae/ui.dart';
import 'package:kalendae/settings/settings_page.dart';
import 'package:kalendae/dates.dart';
import 'package:kalendae/events/editor.dart';
import 'package:kalendae/preferences.dart';
import 'package:kalendae/store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:timezone/data/latest_all.dart' as tz;

class ProfileStore extends CalendarStore {
  ProfileStore(super.db);
  Json? saved;
  @override
  Future<Json> call(String path, [Json? payload]) async {
    expect(path, 'profile');
    saved = payload;
    return {'ok': true};
  }
}

void main() {
  tz.initializeTimeZones();
  test('ISO week transitions on Sunday and Monday grids', () {
    expect(weekOfRow(DateTime(2020, 12, 28)), 53);
    expect(weekOfRow(DateTime(2021, 1, 3)), 1);
    expect(weekOfRow(DateTime(2024, 12, 30)), 1);
  });
  testWidgets('sign-in has the bundled kalendae mark', (tester) async {
    final db = Cache(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(Kalendae(CalendarStore(db)));
    await tester.pumpAndSettle();
    expect(find.image(appMark), findsOneWidget);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    for (final theme in [app.theme!, app.darkTheme!]) {
      expect(
        theme.pageTransitionsTheme.builders[TargetPlatform.android],
        isA<PredictiveBackPageTransitionsBuilder>(),
      );
    }
    final bytes = await rootBundle.load(appMark.assetName);
    expect(bytes.getUint32(16), 192);
    expect(bytes.getUint32(20), 192);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('profile saves a name and color without changing sign-in', (
    tester,
  ) async {
    final s = ProfileStore(Cache(NativeDatabase.memory()))
      ..data = {
        'user': {
          'name': 'alex',
          'displayName': 'Old',
          'avatarColor': '#3F51B5',
        },
      };
    addTearDown(s.db.close);
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsPage(s, Preferences(), () {}, panel: Panel.profile),
      ),
    );
    expect(find.text('Old'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '  Alex Example  ');
    await tester.tap(find.byTooltip('Teal'));
    await tester.pump();
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(s.saved, {'displayName': 'Alex Example', 'avatarColor': '#008577'});
    expect(find.text('Profile saved'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'alex'), findsOneWidget);
  });
  testWidgets('open the separate settings page from the drawer', (
    tester,
  ) async {
    final db = Cache(NativeDatabase.memory());
    addTearDown(db.close);
    final s = CalendarStore(db)..data = {'calendars': [], 'events': []};
    await tester.pumpWidget(Kalendae(s));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(LucideIcons.menu));
    await tester.pumpAndSettle();
    expect(find.image(appMark), findsOneWidget);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    for (final theme in [app.theme!, app.darkTheme!]) {
      expect(
        theme.pageTransitionsTheme.builders[TargetPlatform.android],
        isA<PredictiveBackPageTransitionsBuilder>(),
      );
    }
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    await tester.tap(find.text('Calendar view'));
    await tester.pumpAndSettle();
    expect(find.text('Show ISO week numbers'), findsOneWidget);
    expect(find.text('Start week on Sunday'), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.arrowLeft));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(4));
    expect(find.text('Display name'), findsOneWidget);
    expect(find.text('Avatar color'), findsOneWidget);
    await tester.enterText(fields.at(1), 'old-test-password');
    await tester.enterText(fields.at(2), 'new-test-password');
    await tester.enterText(fields.at(3), 'mistyped');
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match'), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.arrowLeft));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Info'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Info'));
    await tester.pumpAndSettle();
    expect(find.text('AGPL-3.0-or-later'), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.arrowLeft));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(LucideIcons.arrowLeft));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'local zone and selected recurrence and alarms survive an offline save',
    (tester) async {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      const channel = MethodChannel('kalendae/device');
      const alerts = MethodChannel('dexterous.com/flutter/local_notifications');
      final bus = tester.binding.defaultBinaryMessenger;
      bus.setMockMethodCallHandler(channel, (call) async => 'Asia/Tokyo');
      bus.setMockMethodCallHandler(alerts, (call) async => true);
      addTearDown(() {
        bus.setMockMethodCallHandler(channel, null);
        bus.setMockMethodCallHandler(alerts, null);
      });
      final db = Cache(NativeDatabase.memory());
      addTearDown(db.close);
      await db.put({
        'events': [],
        'calendars': [
          {'id': 'one', 'name': 'Home', 'role': 'owner'},
        ],
      });
      final s = CalendarStore(db);
      await s.refresh();
      final prefs = Preferences()
        ..hour = 8
        ..minutes = 45
        ..reminders = [15];
      tester.view.physicalSize = const Size(410, 890);
      tester.view.padding = const FakeViewPadding(bottom: 48);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(home: Editor(s, DateTime(2026, 12, 21), null, prefs)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Time zone'), findsNothing);
      await tester.enterText(find.byType(TextField).first, 'Appointment');
      await tester.tap(find.text('Does not repeat').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weekly').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('1 hour before'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1 hour before'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.byType(TextField).last).dy,
        lessThanOrEqualTo(842),
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(s.pending, 1);
      final e = s.events.single;
      expect(e['rule'], 'FREQ=WEEKLY');
      expect(e['zone'], 'Asia/Tokyo');
      expect(e['reminders'], [15, 60]);
      expect(e['end'], '2026-12-21T08:45:00');
      expect(prefs.reminders, [15]);
    },
  );
}
