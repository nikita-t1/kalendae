import 'l10n/app_localizations.dart';
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'account/login.dart';
import 'planner/planner.dart';
import 'preferences.dart';
import 'store.dart';
import 'ui.dart';

class Kalendae extends StatefulWidget {
  final CalendarStore store;
  const Kalendae(this.store, {super.key});
  @override
  State<Kalendae> createState() => _App();
}

class _App extends State<Kalendae> with WidgetsBindingObserver {
  Timer? timer;
  final prefs = Preferences();
  CalendarStore get store => widget.store;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(minutes: 2), (_) => refreshAll());
    unawaited(store.sync());
    if (store.token.isNotEmpty || store.deviceOnly) loadPrefs();
  }

  void refreshAll() {
    unawaited(store.sync());
    if (prefs.place != null) unawaited(refreshWeather());
  }

  Future<void> refreshWeather() async {
    await prefs.forecast(store);
    if (mounted) setState(() {});
  }

  Future<void> loadPrefs() async {
    await prefs.read(store);
    unawaited(refreshWeather());
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshAll();
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = prefs.theme, lang = prefs.lang;
    const type = TextTheme(
      titleLarge: TextStyle(
        fontSize: Palette.typeTitle,
        fontWeight: FontWeight.w600,
      ),
      headlineSmall: TextStyle(
        fontSize: Palette.typeTitle,
        fontWeight: FontWeight.w600,
      ),
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'kalendae',
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: lang == 'system' ? null : Locale(lang),
      theme: ThemeData(
        fontFamily: "Roboto",
        textTheme: type,
        colorSchemeSeed: indigo,
        scaffoldBackgroundColor: const Color(Palette.androidCanvas),
      ),
      darkTheme: ThemeData(
        fontFamily: "Roboto",
        textTheme: type,
        brightness: Brightness.dark,
        colorSchemeSeed: indigo,
        scaffoldBackgroundColor: theme == 'AMOLED'
            ? const Color(Palette.amoledCanvas)
            : const Color(Palette.androidDarkCanvas),
      ),
      themeMode: theme == 'system'
          ? ThemeMode.system
          : theme == 'light'
          ? ThemeMode.light
          : ThemeMode.dark,
      home: ListenableBuilder(
        listenable: store,
        builder: (_, _) => store.data == null || store.status == 'Sign in again'
            ? Login(store)
            : Planner(store, prefs, () {
                unawaited(refreshWeather());
                if (mounted) setState(() {});
              }),
      ),
    );
  }
}
