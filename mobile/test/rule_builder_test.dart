import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/events/rule_builder.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'weekday and monthly choices only replace the rule when applied',
    (tester) async {
      final rule = TextEditingController(text: 'FREQ=DAILY');
      addTearDown(rule.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ListView(children: [RuleBuilder(rule)])),
        ),
      );
      await tester.tap(find.text('Build a rule'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '2');
      await tester.tap(find.text('Mon'));
      await tester.pumpAndSettle();
      expect(rule.text, 'FREQ=DAILY');
      await tester.tap(find.text('Replace rule'));
      expect(rule.text, 'FREQ=WEEKLY;INTERVAL=2;BYDAY=FR,MO');
      await tester.tap(find.text('Weekly'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Replace rule'));
      expect(rule.text, 'FREQ=MONTHLY;INTERVAL=2;BYDAY=-1FR');
    },
  );
}
