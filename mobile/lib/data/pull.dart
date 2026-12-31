import 'calendar_api.dart';
import 'json.dart';

Future<Json> pull(CalendarApi api, Json? prior) async {
  final page = await api.pull({'cursor': ?prior?['cursor']});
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
  for (final e in (page['events'] as List).cast<Json>()) {
    events[e['id']] = e;
  }
  return {...page, 'events': events.values.toList()};
}
