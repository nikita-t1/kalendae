import 'api.dart';
import 'cache.dart';
import 'calendar_api.dart';
import 'json.dart';

/// Replay in sequence. A permanent failure holds only later edits to that event.
/// A transport failure leaves every receipt for the next idempotent retry.
Future<({List<int> done, Map<int, Json> failed})> replayEdits(
  List<PendingEdit> queue,
  CalendarApi api,
) async {
  final done = <int>[];
  final failed = <int, Json>{};
  final blocked = <String>{};
  for (final row in queue) {
    final op = row.operation;
    final id = op['id'] is String ? op['id'] as String : null;
    if (op['_error'] == 424) op.remove('_error');
    if (op.containsKey('_error') || blocked.contains(id)) {
      if (id != null) blocked.add(id);
      failed[row.sequence] = {...op, '_error': op['_error'] ?? 424};
      continue;
    }
    try {
      await api.mutate(ApiMutation.fromJson(op));
    } on RequestFailed catch (e) {
      if (![400, 403, 404, 409, 410, 413, 422].contains(e.status)) rethrow;
      failed[row.sequence] = {...op, '_error': e.status};
      if (id != null) blocked.add(id);
      continue;
    }
    done.add(row.sequence);
  }

  return (done: done, failed: failed);
}

void redactRemovedCalendars(Map<int, Json> failed, Json fresh) {
  final allowed = (fresh['calendars'] as List?)?.map((c) => c['id']).toSet();
  if (allowed != null) {
    failed.updateAll(
      (_, op) => allowed.contains(op['calendarId'])
          ? op
          : {'_error': 403, '_removed': true},
    );
  }
}
