import 'package:rrule/rrule.dart';
import '../data/json.dart';

Json splitSeries(Json row, Json patch, String day, String id) {
  final rule = row['rule'] as String;
  final start = DateTime.parse(row['start']).copyWith(isUtc: true);
  final dates = RecurrenceRule.fromString(
    'RRULE:$rule',
  ).getInstances(start: start);
  var count = 0;
  for (final occurrence in dates.take(50000)) {
    final key = occurrence.toIso8601String().substring(0, 10);
    if (key == day && count > 0) {
      final offset = occurrence.difference(start);
      final future = <String, dynamic>{...row, ...patch, 'id': id, 'uid': id};
      for (final k in ['start', 'end']) {
        final value = future[k] as String;
        future[k] = DateTime.parse(value)
            .copyWith(isUtc: true)
            .add(offset)
            .toIso8601String()
            .substring(0, value.length);
      }
      if (future['rule'] == rule) {
        future['rule'] = rule.replaceFirstMapped(
          RegExp(r'\bCOUNT=(\d+)', caseSensitive: false),
          (m) => 'COUNT=${int.parse(m[1]!) - count}',
        );
      }
      final base = rule
          .split(';')
          .where(
            (part) =>
                !RegExp('^(COUNT|UNTIL)=', caseSensitive: false).hasMatch(part),
          )
          .join(';');
      row['rule'] = '$base;COUNT=$count';
      return future;
    }
    if (key.compareTo(day) >= 0) break;
    count++;
  }
  throw const FormatException('Choose a later occurrence');
}
