import 'package:intl/date_symbol_data_local.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/dates.dart';
import 'package:kalendae/planner/planner.dart';
import 'package:kalendae/preferences.dart';
import 'package:kalendae/store.dart';
import 'package:material_ui/material_ui.dart';

class WeatherStore extends CalendarStore {
  int calls = 0;
  WeatherStore(super.db);
  @override
  Future<Json> call(String path, [Json? payload]) async {
    expect(path, 'weather');
    calls++;
    return {
      'days': {
        iso(DateTime.now()): {'high': 7, 'low': -1, 'icon': '☀'},
      },
    };
  }
}

void main() {
  testWidgets('Week and weather settings persist and fit on a phone', (
    tester,
  ) async {
    await initializeDateFormatting();
    FlutterSecureStorage.setMockInitialValues({});
    final store = WeatherStore(Cache(NativeDatabase.memory()))
      ..token = 'fixture'
      ..data = {'calendars': [], 'events': []};
    addTearDown(store.db.close);
    final prefs = Preferences()
      ..weekNumbers = true
      ..setPlace({'name': 'Berlin', 'latitude': 52.5, 'longitude': 13.4});
    await prefs.save(store);
    final restored = Preferences();
    await restored.read(store);
    expect(restored.weekNumbers, isTrue);
    expect(restored.place?['name'], 'Berlin');
    await restored.forecast(store);
    await restored.forecast(store);
    expect(store.calls, 1);
    tester.view.physicalSize = const Size(360, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: Planner(store, restored, () {})));
    expect(find.text('Wk'), findsOneWidget);
    expect(find.text('☀ 7°'), findsNothing);
    expect(find.textContaining('Berlin'), findsNothing);
    expect(find.textContaining('7° / -1°C'), findsOneWidget);
    restored.setPlace(null);
    await restored.forecast(store);
    expect(store.calls, 1);
    expect(restored.days, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
