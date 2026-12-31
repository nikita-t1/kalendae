import 'l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'store.dart';
import 'palette.dart';
export 'palette.dart';

const indigo = Color(Palette.brandArgb);
const orange = Color(Palette.accentArgb);
const appMark = AssetImage('assets/kalendae.png');

Color calendarColor(Json calendar) {
  final hex = calendar['color'] as String?;
  return Color(
    int.tryParse('ff${hex?.replaceFirst('#', '')}', radix: 16) ??
        Palette.brandArgb,
  );
}

AppLocalizations strings(BuildContext context) =>
    AppLocalizations.of(context) ??
    lookupAppLocalizations(Localizations.localeOf(context));
