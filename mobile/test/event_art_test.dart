import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/widgets/event_art.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('matches whole words, in title order, across both languages', () {
    expect(eventArt('Lunch meeting'), 'lunch');
    expect(eventArt('Zum FRÜHSTÜCK!'), 'breakfast');
    expect(eventArt('Training'), 'gym');
    expect(EventArt.thumbnail('callback, bookshelf'), isNull);
  });

  testWidgets('renders the illustration from bundled assets', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Center(child: EventArt.thumbnail('Grillen!'))),
    );
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, 'assets/event-art/bbq.webp');
    expect(image.excludeFromSemantics, isTrue);
  });
}
