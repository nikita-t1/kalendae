import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/events/split_series.dart';

void main() {
  test('split a device series by civil day', () {
    final e = <String, dynamic>{
      'rule': 'FREQ=WEEKLY;COUNT=5',
      'start': '2026-03-20',
      'end': '2026-03-21',
    };
    final future = splitSeries(e, {'title': 'New'}, '2026-04-03', 'b');
    expect(future['rule'], 'FREQ=WEEKLY;COUNT=3');
    expect(future['end'], '2026-04-04');
    expect(e['rule'], 'FREQ=WEEKLY;COUNT=2');
  });
}
