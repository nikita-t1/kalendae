import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest_all.dart' as tz;

import 'app.dart';
import 'reminders.dart';
import 'store.dart';

@pragma('vm:entry-point')
Future<void> backgroundSync() async {
  WidgetsFlutterBinding.ensureInitialized();
  var retry = true;
  try {
    final store = await CalendarStore.open(background: true);
    try {
      retry = await store.drainOutbox();
    } finally {
      await store.db.close();
    }
  } catch (_) {
    // Storage may still be locked after a restart.
    retry = true;
  }
  await const MethodChannel('kalendae/outbox').invokeMethod('finished', retry);
}

Future<void> scheduleSync(bool pending) async {
  try {
    final accepted = await const MethodChannel(
      'kalendae/device',
    ).invokeMethod<bool>(pending ? 'scheduleSync' : 'cancelSync');
    if (accepted != true) debugPrint('Android declined background sync');
  } on MissingPluginException {
    debugPrint('Android background scheduling unavailable');
  } on PlatformException {
    // A scheduler failure must never prevent an already saved edit syncing.
    debugPrint('Android background scheduling unavailable');
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  final store = await CalendarStore.open();
  store.scheduleRetry = scheduleSync;
  if (store.pending > 0) await scheduleSync(true);
  final alerts = Reminders();
  await alerts.init();
  store.addListener(() => alerts.refresh(store.events));
  alerts.refresh(store.events);
  runApp(Kalendae(store));
}
