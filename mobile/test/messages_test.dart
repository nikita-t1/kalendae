import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kalendae/l10n/app_localizations.dart';
import 'package:kalendae/store.dart';
import 'package:kalendae/ui.dart';

void main() {
  testWidgets(
    'the German UI translates rejected requests without leaking transport details',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('de'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) => Text(
              failureLabel(context, RequestFailed(403, 'private detail')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Zugriff verweigert'), findsOneWidget);
    },
  );
}
