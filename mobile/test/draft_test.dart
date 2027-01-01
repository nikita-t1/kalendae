import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/events/draft.dart';

void main() {
  final day = DateTime(2026, 12, 31, 9);
  draft({
    DateTime? end,
    String? preset = '',
    List<int> reminders = const [5],
  }) => buildEventFields(
    text: {'title': '  Family  '},
    start: day,
    end: end ?? DateTime(2027),
    allDay: true,
    zone: 'Europe/Berlin',
    preset: preset,
    reminders: reminders,
  );
  test(
    'all-day fields preserve the exclusive civil end without a time zone',
    () {
      final result = draft();
      expect(result['start'], '2026-12-31');
      expect(result['end'], '2027-01-01');
      expect(result['zone'], '');
      expect(result['title'], 'Family');
    },
  );
  test('invalid draft data never reaches the queue', () {
    expect(
      () => draft(end: day.add(const Duration(hours: 1))),
      throwsA(DraftError.titleOrDates),
    );
    expect(() => draft(preset: null), throwsA(DraftError.rule));
    expect(() => draft(reminders: [-1]), throwsA(DraftError.reminder));
  });
}
