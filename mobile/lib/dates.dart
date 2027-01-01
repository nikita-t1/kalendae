import 'package:rrule/rrule.dart';
import 'package:timezone/timezone.dart' as tz;
import 'data/json.dart';

DateTime date(DateTime d, [int offset = 0]) =>
    DateTime(d.year, d.month, d.day + offset);
String iso(DateTime d) => d.toIso8601String().substring(0, 10);

class Appointment {
  final Json event;
  final DateTime start, end;
  final bool allDay;
  Appointment(this.event, this.start, this.end, this.allDay);
  bool on(DateTime d) => start.isBefore(date(d, 1)) && end.isAfter(date(d));
}

DateTime localize(DateTime wall, String zone) {
  if (zone.isEmpty) {
    return DateTime(
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
      wall.second,
    );
  }
  final zoned = tz.TZDateTime(
    tz.getLocation(zone),
    wall.year,
    wall.month,
    wall.day,
    wall.hour,
    wall.minute,
    wall.second,
  );
  return DateTime.fromMillisecondsSinceEpoch(zoned.millisecondsSinceEpoch);
}

Iterable<Appointment> expand(Json event, DateTime from, DateTime until) sync* {
  if (event['deleted'] != null) return;
  final day = event['start'].length == 10;
  final zone = day ? '' : event['zone'] as String;
  final s = DateTime.parse(event['start']).copyWith(isUtc: true);
  final e = DateTime.parse(event['end']).copyWith(isUtc: true);
  final rule = event['rule'] ?? '';
  final exceptions = (event['exceptions'] ?? []) as List;
  for (final override in exceptions) {
    if (override['start'] != null) {
      final changes = <String, dynamic>{
        ...event,
        ...override,
        'exceptions': [],
        'rule': '',
      };
      for (final moved in expand(changes, from, until)) {
        yield Appointment(event, moved.start, moved.end, moved.allDay);
      }
    }
  }
  final omitted = {for (final x in exceptions) x['original']};
  final loop = rule == ''
      ? [s]
      : RecurrenceRule.fromString('RRULE:$rule').getInstances(
          start: s,
          before: until.toUtc().add(const Duration(days: 2)),
        );
  for (final start in loop.take(50000)) {
    if (omitted.contains(
      day ? iso(start) : start.toIso8601String().substring(0, 19),
    )) {
      continue;
    }
    final a = localize(start, zone),
        b = localize(start.add(e.difference(s)), zone);
    if (a.isBefore(until) && b.isAfter(from)) {
      yield Appointment(event, a, b, day);
    }
  }
}

// A row belongs to the ISO week containing its Thursday, even in Sunday-first mode.
int weekOfRow(DateTime start) {
  final thursday = DateTime.utc(
    start.year,
    start.month,
    start.day + (DateTime.thursday - start.weekday) % 7,
  );
  return 1 + thursday.difference(DateTime.utc(thursday.year)).inDays ~/ 7;
}
