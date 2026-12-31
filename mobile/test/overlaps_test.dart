import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/events/overlaps.dart';
import 'package:kalendae/store.dart';

void main() {
  test(
    'check later occurrences but skip self, exceptions and touching ends',
    () {
      final Json draft = {
        'start': '2027-01-01T10:00:00',
        'end': '2027-01-01T11:00:00',
        'zone': '',
        'rule': 'FREQ=WEEKLY',
        'id': 'self',
        'title': 'Series',
      };
      final Json other = {
        'id': 'other',
        'title': 'Visit',
        'start': '2027-01-08T10:45:00',
        'end': '2027-01-08T11:30:00',
        'zone': '',
      };
      final day = DateTime(2027);
      expect(overlaps(draft, [draft, other], day).single.title, 'Visit');
      expect(
        overlaps(draft, [
          {...other, 'start': '2027-01-08T11:00:00'},
        ], day),
        isEmpty,
      );
      draft['exceptions'] = [
        {'original': '2027-01-08T10:00:00'},
      ];
      expect(overlaps(draft, [other], day), isEmpty);
    },
  );
}
