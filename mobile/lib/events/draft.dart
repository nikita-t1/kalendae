import 'package:rrule/rrule.dart';
import '../dates.dart';
import '../data/json.dart';

enum DraftError { titleOrDates, rule, reminder }

/// A null preset means the user entered a custom recurrence rule.
Json buildEventFields({
  required Map<String, String> text,
  required DateTime start,
  required DateTime end,
  required bool allDay,
  required String zone,
  required String? preset,
  required List<int> reminders,
}) {
  final title = text['title']?.trim() ?? '';
  final first = allDay ? date(start) : start;
  final last = allDay ? date(end) : end;
  if (title.isEmpty || !last.isAfter(first)) throw DraftError.titleOrDates;
  final rule = preset ?? text['rule']?.trim() ?? '';
  if (preset == null && rule.isEmpty) throw DraftError.rule;
  if (rule.isNotEmpty) RecurrenceRule.fromString('RRULE:$rule');
  if (reminders.any((n) => n < 0 || n > 525600) || reminders.length > 8) {
    throw DraftError.reminder;
  }
  String stamp(DateTime value) =>
      allDay ? iso(value) : value.toIso8601String().substring(0, 19);
  return {
    for (final entry in text.entries) entry.key: entry.value.trim(),
    'start': stamp(first),
    'end': stamp(last),
    'zone': allDay ? '' : zone,
    'rule': rule,
    'reminders': List.of(reminders),
  };
}
