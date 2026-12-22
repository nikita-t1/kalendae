import 'dart:io';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/app.dart';
import 'package:kalendae/ui.dart';
import 'package:kalendae/store.dart';
import 'package:kalendae/dates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  testWidgets('three appointments and a visible pending marker', (
    tester,
  ) async {
    tz.initializeTimeZones();
    final output = Platform.environment['RENDER_PREVIEW'];
    if (output != null) {
      final path = Platform.environment['FLUTTER_ROOT']!;
      await tester.runAsync(() async {
        final font = FontLoader('Roboto');
        for (final style in ['Regular', 'Medium', 'Bold']) {
          font.addFont(
            Future.value(
              ByteData.sublistView(
                File(
                  '$path/bin/cache/artifacts/material_fonts/Roboto-$style.ttf',
                ).readAsBytesSync(),
              ),
            ),
          );
        }
        await font.load();
        await (FontLoader('packages/lucide_icons_flutter/Lucide')..addFont(
              rootBundle.load(
                'packages/lucide_icons_flutter/assets/lucide.ttf',
              ),
            ))
            .load();
        await (FontLoader(
          'MaterialIcons',
        )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      });
    }
    final db = Cache(NativeDatabase.memory());
    final s = CalendarStore(db);
    final day = date(DateTime.now());
    final colors = ['#4398EE', '#5DA65A', '#F49A65'];
    final titles = ['Team call', 'Lunch with Sam', 'Climbing'];
    s.data = {
      'user': {'name': 'alex'},
      'calendars': [
        for (var i = 0; i < 3; i++)
          {
            'name': ['Work', 'Personal', 'Together'][i],
            'color': colors[i],
            'role': 'owner',
            'id': '$i',
          },
      ],
      'events': [
        for (var i = 0; i < 3; i++)
          {
            'id': '$i',
            'calendarId': '$i',
            'title': titles[i],
            'pending': i == 2,
            'zone': '',
            'start': "${iso(day)}T${['09:00', '13:00', '18:30'][i]}:00",
            'end': "${iso(day)}T${['09:30', '14:00', '20:00'][i]}:00",
          },
        for (final i in [4, 5, 8, 10, 13, 14, 16, 18, 24, 25, 26, 29, 31])
          if (i != day.day &&
              DateTime(day.year, day.month, i).month == day.month)
            {
              'id': 'day$i',
              'calendarId': '${i % 3}',
              'title': 'Event',
              'zone': '',
              'start': iso(DateTime(day.year, day.month, i)),
              'end': iso(DateTime(day.year, day.month, i + 1)),
            },
      ],
    };
    s.pending = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: Kalendae(s)));
    await tester.pumpAndSettle();
    expect(find.text('Pending sync'), findsOneWidget);
    for (final title in titles) {
      expect(find.text(title), findsOneWidget);
    }
    if (output != null) {
      Future<void> capture(String path) async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1.5);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await capture(output);
      await tester.runAsync(() => precacheImage(appMark, key.currentContext!));
      await tester.tap(find.byIcon(LucideIcons.menu));
      await tester.pumpAndSettle();
      await capture('$output.drawer.png');
      await tester.tap(find.text('Calendar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await capture('$output.editor.png');
    }
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
}
