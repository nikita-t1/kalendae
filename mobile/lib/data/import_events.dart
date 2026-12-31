import 'dart:async';
import 'package:uuid/uuid.dart';
import '../store.dart';

extension CalendarImport on CalendarStore {
  Set<String> importedIds(String calendar) => {
    for (final event in events)
      if (event['calendarId'] == calendar && event['uid'] != null)
        event['uid'] as String,
  };

  Future<void> queueImport(String calendar, List<Json> items) async {
    if (deviceOnly ||
        !calendars.any((c) => c['id'] == calendar && c['role'] != 'viewer')) {
      throw StateError('Calendar unavailable');
    }
    final seen = importedIds(calendar);
    await db.transaction(() async {
      for (final item in items) {
        if (!seen.add(item['uid'])) continue;
        await db.append({
          'kind': 'create',
          'id': const Uuid().v4(),
          'opId': const Uuid().v4(),
          'calendarId': calendar,
          'ics': item['ics'],
          'changes': {...item['data'] as Json, 'uid': item['uid']},
        });
      }
    });
    await refresh();
    await scheduleRetry?.call(true);
    unawaited(sync());
  }
}
