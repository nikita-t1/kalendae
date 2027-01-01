import '../dates.dart';
import '../data/json.dart';

typedef Conflict = ({String title, DateTime at});

List<Conflict> overlaps(Json draft, List<Json> events, DateTime anchor) {
  final zone = draft['zone'] as String;
  final first = localize(DateTime.parse(draft['start']), zone);
  final repeating = (draft['rule'] ?? '') != '';
  final from = repeating && date(anchor).isAfter(first) ? date(anchor) : first;
  final until = repeating
      ? from.add(const Duration(days: 366))
      : localize(DateTime.parse(draft['end']), zone);
  List<Appointment> slots(Json e) =>
      expand(e, from, until).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
  final proposed = slots(draft);
  final result = <Conflict>[];
  for (final e in events) {
    if (e['deleted'] != null ||
        (draft['id'] != null && draft['id'] == e['id'])) {
      continue;
    }
    var index = 0;
    for (final other in slots(e)) {
      while (index < proposed.length &&
          !proposed[index].end.isAfter(other.start)) {
        index++;
      }
      if (index == proposed.length) break;
      final start = proposed[index].start;
      if (start.isBefore(other.end)) {
        result.add((
          title: e['title'] as String,
          at: start.isAfter(other.start) ? start : other.start,
        ));
        break;
      }
    }
  }
  return result..sort((a, b) => a.at.compareTo(b.at));
}
