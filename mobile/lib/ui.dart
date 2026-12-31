import 'l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'store.dart';

const indigo = Color(0xff3f51b5);
const orange = Color(0xffff9800);
const appMark = AssetImage('assets/kalendae.png');

Color calendarColor(Json calendar) {
  final hex = calendar['color'] as String?;
  return Color(
    int.tryParse('ff${hex?.replaceFirst('#', '')}', radix: 16) ?? 0xff3f51b5,
  );
}

AppLocalizations strings(BuildContext context) =>
    AppLocalizations.of(context) ??
    lookupAppLocalizations(Localizations.localeOf(context));
