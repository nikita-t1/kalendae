import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kalendae/planner/planner.dart';
import 'package:kalendae/preferences.dart';
import 'package:kalendae/store.dart';
import 'package:material_ui/material_ui.dart';

class TestStore extends CalendarStore {
  TestStore(super.db);
  bool offline = true;
  Json? submitted;

  @override
  Future<Json> call(String path, [Json? payload]) async {
    expect(path, 'calendars');
    if (offline) throw StateError('offline');
    submitted = payload!;
    return {...payload, 'id': 'new'};
  }

  @override
  Future<void> sync() async {
    data!['calendars'] = [
      {...submitted!, 'id': 'new', 'role': 'owner'},
    ];
    notifyListeners();
  }
}

void main() {
  testWidgets('Drawer creates a calendar and keeps input after a failed save', (
    tester,
  ) async {
    await initializeDateFormatting();
    final store = TestStore(Cache(NativeDatabase.memory()))
      ..token = 'fixture'
      ..data = {'calendars': [], 'events': []};
    addTearDown(store.db.close);
    tester.view.physicalSize = const Size(360, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final prefs = Preferences();
    await tester.pumpWidget(
      MaterialApp(
        home: ListenableBuilder(
          listenable: store,
          builder: (_, _) => Planner(store, prefs, () {}),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add calendar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField), '  Family  ');
    await tester.tap(find.byTooltip('Teal'));
    await tester.pump();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not confirm'), findsOneWidget);
    store.offline = false;
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(store.submitted, {'name': 'Family', 'color': '#008577'});
    expect(find.text('Family'), findsOneWidget);
  });
}
