import 'calendar_api.dart';
import 'json.dart';

Future<Json> pull(CalendarApi api, Json? prior) async {
  var page = await api.pull(
    ApiPullRequest(
      cursor: prior?['cursor'] == null
          ? null
          : ApiCursor.fromJson(prior!['cursor']),
    ),
  );
  final events = <String, Json>{};
  if (!page.reset && prior != null && prior['user']['id'] == page.user.id) {
    for (final e in (prior['events'] as List).cast<Json>()) {
      if (e['deleted'] == null ||
          !DateTime.parse(e['deleted']).isBefore(DateTime.parse(page.cutoff))) {
        events[e['id']] = e;
      }
    }
  }
  while (true) {
    if (page.reset) events.clear();
    for (final e in page.events) {
      events[e.id] = e.toJson();
    }
    if (!page.more) break;
    page = await api.pull(ApiPullRequest(cursor: page.cursor));
  }
  return {
    ...page.toJson(),
    'lastSync': DateTime.now().toUtc().toIso8601String(),
    'events': events.values.toList(),
  };
}
