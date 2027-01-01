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

String syncLabel(BuildContext context, String status) {
  final l = strings(context);
  return switch (status) {
    'Review unsent edits' => l.syncReview,
    'Sign in again' => l.requestLogin,
    'Offline' => l.requestOffline,
    _ => l.syncNetwork,
  };
}

String failureLabel(BuildContext context, Object error) {
  final l = strings(context);
  if (error is RequestFailed) {
    return switch (error.status) {
      401 => l.requestLogin,
      403 => l.requestDenied,
      409 => l.requestConflict,
      400 || 422 => l.requestInvalid,
      _ => l.syncNetwork,
    };
  }
  if (error is FormatException) {
    if ([
      l.invalidReminder,
      l.msgCheckTitleAndDates,
      l.msgEnterARepeatRule,
    ].contains(error.message)) {
      return error.message;
    }
    return l.requestRule;
  }
  if (error is StateError && error.message == 'Sign in with the same account') {
    return l.requestAccount;
  }
  return l.msgCheckYourInputAndConnection;
}
