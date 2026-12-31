import 'calendar_api.dart';
import 'json.dart';

Future<Json> pull(CalendarApi api, Json? prior) async {
  var page = await api.pull({'cursor': ?prior?['cursor']});
  final events = <String, Json>{};
  if (page['reset'] == false &&
      prior != null &&
      prior['user']['id'] == page['user']['id']) {
    for (final e in (prior['events'] as List).cast<Json>()) {
      if (e['deleted'] == null ||
          !DateTime.parse(
            e['deleted'],
          ).isBefore(DateTime.parse(page['cutoff']))) {
        events[e['id']] = e;
      }
    }
  }
  while (true) {
    if (page['reset'] == true) events.clear();
    for (final e in (page['events'] as List).cast<Json>()) {
      events[e['id']] = e;
    }
    if (page['more'] != true) break;
    page = await api.pull({'cursor': page['cursor']});
  }
  return {
    ...page,
    'lastSync': DateTime.now().toUtc().toIso8601String(),
    'events': events.values.toList(),
  };
}
