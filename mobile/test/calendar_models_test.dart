import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/data/calendar_models.dart';

void main() {
  test(
    'mutation round trip preserves optional changes and stable identity',
    () {
      const request = ApiMutation(
        opId: 'one',
        id: 'two',
        calendarId: 'three',
        kind: 'update',
        changes: ApiMutationChanges(reminders: [0, 5], title: 'Grüße'),
      );
      expect(ApiMutation.fromJson(request.toJson()).toJson(), request.toJson());
      expect(request.toJson().containsKey('ics'), isFalse);
    },
  );
  test('invalid nested transport data fails before publishing a snapshot', () {
    expect(
      () => ApiPreviewImportResult.fromJson({
        'events': [
          {'uid': 'bad', 'data': 42, 'ics': ''},
        ],
      }),
      throwsFormatException,
    );
    expect(() => ApiCursor.fromJson({'scope': 'one'}), throwsFormatException);
  });
}
