import 'dart:async';
import 'dart:convert';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'dates.dart';
import 'store.dart';

class Reminders {
  static final plugin = FlutterLocalNotificationsPlugin();
  static const details = NotificationDetails(
    android: AndroidNotificationDetails(
      'events',
      'Calendar reminders',
      importance: Importance.high,
      priority: Priority.high,
      actions: [
        AndroidNotificationAction(
          'snooze',
          '+10 min',
          showsUserInterface: true,
        ),
      ],
    ),
  );
  Timer? timer;
  String? last;
  static Future<void> permission() async {
    await plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  Future<void> init() async {
    await plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (r) async {
        if (r.actionId == 'snooze') {
          await plugin.zonedSchedule(
            9001,
            r.payload,
            null,
            tz.TZDateTime.now(tz.UTC).add(const Duration(minutes: 10)),
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: r.payload,
          );
        }
      },
    );
  }

  void refresh(List<Json> events) {
    timer?.cancel();
    timer = Timer(const Duration(milliseconds: 500), () async {
      final now = DateTime.now();
      final signature = iso(now) + jsonEncode(events);
      if (last == signature) return;
      final planned = <(DateTime, String)>[];
      for (final e in events) {
        final offsets = (e['reminders'] ?? []) as List;
        if (offsets.isEmpty) continue;
        for (final a in expand(e, now, date(now, 366))) {
          for (final mins in offsets) {
            final at = a.start.subtract(Duration(minutes: mins));
            if (at.isAfter(now)) planned.add((at, e['title'] as String));
          }
        }
      }
      planned.sort((a, b) => a.$1.compareTo(b.$1));
      for (final x in await plugin.pendingNotificationRequests()) {
        if (x.id < 9001) await plugin.cancel(x.id);
      }
      var i = 0;
      for (final (at, title) in planned.take(200)) {
        await plugin.zonedSchedule(
          ++i,
          title,
          null,
          tz.TZDateTime.from(at, tz.UTC),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: title,
        );
      }
      last = signature;
    });
  }
}
