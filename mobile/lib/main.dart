import 'dart:async';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'preferences.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'store.dart';
import 'dates.dart';
import 'editor.dart';
import 'reminders.dart';

const indigo = Color(0xff3f51b5);
const orange = Color(0xffff9800);
const appMark = AssetImage('assets/kalendae.png');
Color calendarColor(Json c) =>
    Color(int.parse('ff${c['color'].substring(1)}', radix: 16));
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  final store = await CalendarStore.open();
  final alerts = Reminders();
  await alerts.init();
  store.addListener(() => alerts.refresh(store.events));
  alerts.refresh(store.events);
  runApp(Kalendae(store));
}

class Kalendae extends StatefulWidget {
  final CalendarStore store;
  const Kalendae(this.store, {super.key});
  @override
  State<Kalendae> createState() => _App();
}

class _App extends State<Kalendae> with WidgetsBindingObserver {
  Timer? timer;
  final prefs = Preferences();
  CalendarStore get s => widget.store;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(minutes: 2), (_) => refreshAll());
    unawaited(s.sync());
    if (s.token.isNotEmpty) loadPrefs();
  }

  void refreshAll() {
    unawaited(s.sync());
    if (prefs.place != null) unawaited(refreshWeather());
  }

  Future<void> refreshWeather() async {
    await prefs.forecast(s);
    if (mounted) setState(() {});
  }

  Future<void> loadPrefs() async {
    await prefs.read(s);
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
      titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      headlineSmall: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'kalendae',
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en'), Locale('de')],
      locale: lang == 'system' ? null : Locale(lang),
      theme: ThemeData(
        fontFamily: "Roboto",
        textTheme: type,
        colorSchemeSeed: indigo,
        scaffoldBackgroundColor: Colors.white,
      ),
      darkTheme: ThemeData(
        fontFamily: "Roboto",
        textTheme: type,
        brightness: Brightness.dark,
        colorSchemeSeed: indigo,
        scaffoldBackgroundColor: theme == 'AMOLED'
            ? Colors.black
            : const Color(0xff171825),
      ),
      themeMode: theme == 'system'
          ? ThemeMode.system
          : theme == 'light'
          ? ThemeMode.light
          : ThemeMode.dark,
      home: ListenableBuilder(
        listenable: s,
        builder: (_, _) => s.data == null || s.status == 'Sign in again'
            ? Login(s)
            : Planner(s, prefs, () {
                unawaited(refreshWeather());
                if (mounted) setState(() {});
              }),
      ),
    );
  }
}

class Login extends StatefulWidget {
  final CalendarStore s;
  const Login(this.s, {super.key});
  @override
  State<Login> createState() => _Login();
}

class _Login extends State<Login> {
  final host = TextEditingController(),
      name = TextEditingController(),
      password = TextEditingController();
  String error = '';
  bool busy = false, allowLan = false;
  @override
  void initState() {
    super.initState();
    host.text = widget.s.url;
    name.text = widget.s.data?['user']['name'] ?? '';
  }

  @override
  void dispose() {
    host.dispose();
    name.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await widget.s.login(
        host.text,
        name.text.trim(),
        password.text,
        allowLan: allowLan,
      );
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Image(
                image: appMark,
                height: 54,
                excludeFromSemantics: true,
              ),
              const SizedBox(height: 8),
              const Text(
                'kalendae',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: host,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Server',
                  hintText: 'https://calendar.example.org',
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: allowLan,
                onChanged: busy
                    ? null
                    : (v) => setState(() => allowLan = v == true),
                title: Text(
                  tr(
                    context,
                    'Allow local HTTP for testing',
                    'Lokales HTTP zum Testen erlauben',
                  ),
                ),
                subtitle: Text(
                  tr(
                    context,
                    'Private IP only. Password and calendars travel unencrypted.',
                    'Nur private IP. Passwort und Kalender werden unverschlüsselt übertragen.',
                  ),
                ),
              ),
              TextField(
                controller: name,
                decoration: InputDecoration(
                  labelText: tr(context, 'Username', 'Benutzername'),
                ),
              ),
              TextField(
                controller: password,
                obscureText: true,
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  labelText: tr(context, 'Password', 'Passwort'),
                ),
              ),
              Text(error),
              FilledButton(
                onPressed: busy ? null : submit,
                child: Text(tr(context, 'Sign in', 'Anmelden')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class Planner extends StatefulWidget {
  final CalendarStore s;
  final Preferences prefs;
  final VoidCallback update;
  const Planner(this.s, this.prefs, this.update, {super.key});
  @override
  State<Planner> createState() => _Planner();
}

class _Planner extends State<Planner> {
  CalendarStore get s => widget.s;
  DateTime selected = date(DateTime.now());
  final hidden = <String>{};
  bool compact = false;
  String txt(String en, String de) => tr(context, en, de);
  DateFormat fmt(String pattern) =>
      DateFormat(pattern, Localizations.localeOf(context).languageCode);
  Json calendar(Json event) =>
      s.calendars.firstWhere((c) => c['id'] == event['calendarId']);
  void move(int n, {bool month = false}) {
    setState(() {
      if (!month || compact) {
        selected = date(selected, n * (month ? 7 : 1));
        return;
      }
      final last = DateTime(selected.year, selected.month + n + 1, 0);
      selected = DateTime(
        last.year,
        last.month,
        selected.day.clamp(1, last.day),
      );
    });
  }

  void edit([Json? event, DateTime? d]) {
    if (event == null && !s.calendars.any((c) => c['role'] != 'viewer')) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Editor(s, d ?? selected, event, widget.prefs),
      ),
    );
  }

  Widget drawer() {
    final inbox = (s.data?['inbox'] as List? ?? []).cast<Json>();
    return Drawer(
      child: SafeArea(
        child: ListView(
          children: [
            const ListTile(
              leading: Image(
                image: appMark,
                width: 30,
                height: 30,
                excludeFromSemantics: true,
              ),
              title: Text(
                'kalendae',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w600),
              ),
            ),
            if (inbox.isNotEmpty)
              ListTile(
                leading: const Icon(LucideIcons.bell),
                title: Text(
                  "${txt('Shared changes', 'Änderungen')} · ${inbox.length}",
                ),
                onTap: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(txt('Shared changes', 'Änderungen')),
                      content: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final n in inbox)
                              ListTile(
                                title: Text(
                                  s.calendars.firstWhere(
                                    (c) => c['id'] == n['cal'],
                                  )['name'],
                                ),
                                subtitle: Text(
                                  "${n['removed'] ? txt('Deleted', 'Gelöscht') : txt('Updated', 'Aktualisiert')} · ${n['at'].substring(0, 10)}",
                                ),
                              ),
                          ],
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(
                            txt('Mark as read', 'Als gelesen markieren'),
                          ),
                        ),
                      ],
                    ),
                  );
                  if (ok == true && mounted) {
                    try {
                      await s.call('dismiss', {'rev': inbox.first['rev']});
                      await s.sync();
                    } catch (_) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Offline')),
                        );
                      }
                    }
                  }
                },
              ),
            ListTile(
              leading: const Icon(LucideIcons.refreshCw),
              title: Text(
                s.status.isNotEmpty
                    ? s.status
                    : s.pending > 0
                    ? '${s.pending} ${txt('pending', 'ausstehend')}'
                    : txt('All synced', 'Synchronisiert'),
              ),
              onTap: () => s.sync(),
            ),
            ListTile(
              leading: const Icon(LucideIcons.search),
              title: Text(txt('Search', 'Suche')),
              onTap: () {
                Navigator.pop(context);
                list(false);
              },
            ),
            ListTile(
              leading: const Icon(LucideIcons.trash2),
              title: Text(txt('Trash', 'Papierkorb')),
              onTap: () {
                Navigator.pop(context);
                list(true);
              },
            ),
            const Divider(),
            for (final c in s.calendars)
              CheckboxListTile(
                value: !hidden.contains(c['id']),
                activeColor: calendarColor(c),
                onChanged: (v) => setState(() {
                  if (v == true) {
                    hidden.remove(c['id']);
                  } else {
                    hidden.add(c['id']);
                  }
                }),
                title: Text(c['name']),
              ),
            const Divider(),
            ListTile(
              leading: const Icon(LucideIcons.settings),
              title: Text(txt('Settings', 'Einstellungen')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        SettingsPage(s, widget.prefs, widget.update),
                  ),
                );
              },
            ),
            ListTile(
              title: Text(txt('Sign out', 'Abmelden')),
              enabled: s.pending == 0 && !s.syncing,
              leading: const Icon(LucideIcons.logOut),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await s.logout();
                  widget.prefs.setPlace(null);
                } catch (e) {
                  messenger.showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void list(bool trash) {
    var term = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (cx, update) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                decoration: InputDecoration(
                  labelText: trash
                      ? txt('Trash', 'Papierkorb')
                      : txt('Search', 'Suche'),
                ),
                onChanged: (v) => update(() => term = v.toLowerCase()),
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (final e in s.events.where(
                      (e) =>
                          (e['deleted'] != null) == trash &&
                          [
                            e['title'],
                            e['notes'],
                            e['location'],
                          ].join(' ').toLowerCase().contains(term),
                    ))
                      ListTile(
                        title: Text(e['title']),
                        subtitle: Text(e['start']),
                        trailing: trash ? const Icon(LucideIcons.undo2) : null,
                        enabled: !trash || calendar(e)['role'] != 'viewer',
                        onTap: () {
                          Navigator.pop(ctx);
                          if (trash) {
                            s.change('restore', e);
                          } else {
                            edit(e);
                          }
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final first = DateTime(selected.year, selected.month);
    final base = compact ? selected : first;
    int offset(DateTime d) =>
        widget.prefs.sunday ? d.weekday % 7 : d.weekday - 1;
    final start = date(base, -offset(base));
    final weeks = compact
        ? 1
        : ((offset(first) + DateTime(first.year, first.month + 1, 0).day) / 7)
              .ceil();
    final appointments = <Appointment>[];
    for (final e in s.events.where((e) => !hidden.contains(e['calendarId']))) {
      try {
        appointments.addAll(expand(e, start, date(start, weeks * 7)));
      } on FormatException {
        continue;
      }
    }
    appointments.sort((a, b) => a.start.compareTo(b.start));
    final today = appointments.where((e) => e.on(selected)).toList();
    final theme = Theme.of(context);
    final weather = widget.prefs.days;
    final selectedWeather = weather[iso(selected)];
    Widget weekLabel(String text) => SizedBox(
      width: 24,
      child: Center(
        child: Text(
          text,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ),
    );
    final rowHeight = ((MediaQuery.sizeOf(context).height - 350) / weeks).clamp(
      weather.isEmpty ? 35.0 : 46.0,
      56.0,
    );
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: indigo,
      drawer: drawer(),
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(LucideIcons.menu),
            tooltip: MaterialLocalizations.of(ctx).openAppDrawerTooltip,
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        backgroundColor: indigo,
        foregroundColor: Colors.white,
        title: Text(fmt('MMMM yyyy').format(selected)),
        actions: [
          if (s.pending > 0 || s.status.isNotEmpty)
            IconButton(
              icon: const Icon(LucideIcons.cloudUpload),
              onPressed: s.sync,
              tooltip: s.status.isEmpty
                  ? txt('Pending sync', 'Ausstehend')
                  : s.status,
            ),
          IconButton(
            icon: const Icon(LucideIcons.calendarCheck),
            onPressed: () => setState(() => selected = date(DateTime.now())),
            tooltip: txt('Today', 'Heute'),
          ),
          IconButton(
            icon: const Icon(LucideIcons.search),
            onPressed: () => list(false),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            GestureDetector(
              onHorizontalDragEnd: (d) =>
                  move((d.primaryVelocity ?? 0) < 0 ? 1 : -1, month: true),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        if (widget.prefs.weekNumbers)
                          weekLabel(txt('Wk', 'KW')),
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: Center(
                              child: Text(
                                fmt('E').format(date(start, i)).toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (var w = 0; w < weeks; w++)
                      Row(
                        children: [
                          if (widget.prefs.weekNumbers)
                            weekLabel(weekOfRow(date(start, w * 7)).toString()),
                          ...List.generate(7, (i) {
                            final d = date(start, w * 7 + i),
                                chosen = d == selected;
                            final reading = weather[iso(d)];
                            return Expanded(
                              child: Semantics(
                                selected: chosen,
                                label: iso(d),
                                button: true,
                                child: InkWell(
                                  onTap: () => setState(() => selected = d),
                                  onLongPress: () => edit(null, d),
                                  child: SizedBox(
                                    height: rowHeight,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 29,
                                          height: 29,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: chosen ? Colors.white : null,
                                            border:
                                                d == date(DateTime.now()) &&
                                                    !chosen
                                                ? Border.all(color: orange)
                                                : null,
                                          ),
                                          child: Text(
                                            '${d.day}',
                                            style: TextStyle(
                                              color: chosen
                                                  ? indigo
                                                  : d.month == selected.month
                                                  ? Colors.white
                                                  : Colors.white54,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        if (weather.isNotEmpty)
                                          SizedBox(
                                            height: 11,
                                            child: reading == null
                                                ? null
                                                : FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    child: Text(
                                                      "${reading['icon']} ${reading['high']}°",
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 10,
                                                        height: 1,
                                                      ),
                                                    ),
                                                  ),
                                          ),
                                        SizedBox(
                                          height: 6,
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              if (widget.prefs.dots)
                                                for (final a
                                                    in appointments
                                                        .where((x) => x.on(d))
                                                        .take(3))
                                                  Container(
                                                    width: 5,
                                                    height: 5,
                                                    margin:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 1,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: calendarColor(
                                                        calendar(a.event),
                                                      ),
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragEnd: (d) =>
                    move((d.primaryVelocity ?? 0) < 0 ? 1 : -1),
                child: Material(
                  color: theme.scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onVerticalDragEnd: (d) => setState(
                          () => compact = (d.primaryVelocity ?? 0) < 0,
                        ),
                        onTap: () => setState(() => compact = !compact),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 50,
                          ),
                          child: Container(
                            height: 4,
                            width: 44,
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => move(-1),
                            icon: const Icon(LucideIcons.chevronLeft),
                          ),
                          Expanded(
                            child: Text(
                              fmt(
                                txt('EEEE, d MMMM', 'EEEE, d. MMMM'),
                              ).format(selected),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => move(1),
                            icon: const Icon(LucideIcons.chevronRight),
                          ),
                        ],
                      ),
                      if (selectedWeather != null)
                        Text(
                          "${widget.prefs.place?['name']} · ${selectedWeather['icon']} ${selectedWeather['high']}° / ${selectedWeather['low']}°C · Open-Meteo",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      Expanded(
                        child: today.isEmpty
                            ? Center(
                                child: Text(
                                  txt(
                                    'No events for this day',
                                    'Keine Termine an diesem Tag',
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.only(bottom: 88),
                                itemCount: today.length,
                                separatorBuilder: (_, _) => const Divider(
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                ),
                                itemBuilder: (_, i) {
                                  final a = today[i], e = a.event;
                                  return ListTile(
                                    onTap: () => edit(e),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 6,
                                    ),
                                    leading: SizedBox(
                                      width: widget.prefs.ampm ? 93 : 72,
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              a.allDay
                                                  ? txt('All day', 'Ganztägig')
                                                  : fmt(
                                                      widget.prefs.ampm
                                                          ? 'h:mm a'
                                                          : 'HH:mm',
                                                    ).format(a.start),
                                            ),
                                          ),
                                          Container(
                                            color: calendarColor(calendar(e)),
                                            width: 4,
                                            height: 32,
                                          ),
                                        ],
                                      ),
                                    ),
                                    title: Text(e['title']),
                                    subtitle: e['pending'] == true
                                        ? Row(
                                            children: [
                                              const Icon(
                                                LucideIcons.cloudUpload,
                                                size: 16,
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                txt(
                                                  'Pending sync',
                                                  'Ausstehend',
                                                ),
                                              ),
                                            ],
                                          )
                                        : null,
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: orange,
        elevation: 1,
        foregroundColor: Colors.black,
        onPressed: () => edit(),
        child: const Icon(LucideIcons.plus),
      ),
    );
  }
}
