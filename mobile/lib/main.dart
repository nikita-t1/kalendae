import 'dart:async';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'preferences.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'store.dart';
import 'dates.dart';
import 'editor.dart';
import 'create_calendar.dart';
import 'reminders.dart';

const indigo = Color(0xff3f51b5);
const orange = Color(0xffff9800);
const appMark = AssetImage('assets/kalendae.png');
@pragma('vm:entry-point')
Future<void> backgroundSync() async {
  WidgetsFlutterBinding.ensureInitialized();
  var retry = true;
  try {
    final store = await CalendarStore.open(background: true);
    try {
      retry = await store.drainOutbox();
    } finally {
      await store.db.close();
    }
  } catch (_) {
    // Storage may still be locked after a restart.
    retry = true;
  }
  await const MethodChannel('kalendae/outbox').invokeMethod('finished', retry);
}

Future<void> scheduleSync(bool pending) async {
  try {
    final accepted = await const MethodChannel(
      'kalendae/device',
    ).invokeMethod<bool>(pending ? 'scheduleSync' : 'cancelSync');
    if (accepted != true) debugPrint('Android declined background sync');
  } on MissingPluginException {
    debugPrint('Android background scheduling unavailable');
  } on PlatformException {
    // A scheduler failure must never prevent an already saved edit syncing.
    debugPrint('Android background scheduling unavailable');
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  final store = await CalendarStore.open();
  store.scheduleRetry = scheduleSync;
  if (store.pending > 0) await scheduleSync(true);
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

class _Planner extends State<Planner> with SingleTickerProviderStateMixin {
  CalendarStore get s => widget.s;
  DateTime selected = date(DateTime.now());
  final hidden = <String>{};
  bool compact = false;
  // 0 shows the month, 1 leaves the selected week above the agenda.
  late final collapse = AnimationController(vsync: this);
  bool draggingAgenda = false;

  void settleAgenda(bool toWeek) {
    draggingAgenda = false;
    setState(() => compact = toWeek);
    final target = toWeek ? 1.0 : 0.0;
    if (motion == Duration.zero) {
      collapse.value = target;
    } else {
      collapse.animateTo(target, duration: motion, curve: Curves.easeOutCubic);
    }
  }

  String txt(String en, String de) => tr(context, en, de);
  DateFormat fmt(String pattern) =>
      DateFormat(pattern, Localizations.localeOf(context).languageCode);
  Json calendar(Json event) =>
      s.calendars.firstWhere((c) => c['id'] == event['calendarId']);
  static const centerPage = 100000;
  final months = PageController(initialPage: centerPage, keepPage: false);
  final days = PageController(initialPage: centerPage, keepPage: false);
  int monthPage = centerPage, dayPage = centerPage;

  @override
  void dispose() {
    collapse.dispose();
    months.dispose();
    days.dispose();
    super.dispose();
  }

  DateTime period(int n) {
    if (compact) return date(selected, 7 * n);
    final last = DateTime(selected.year, selected.month + n + 1, 0);
    return DateTime(last.year, last.month, selected.day.clamp(1, last.day));
  }

  Duration get motion => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 260);

  void move(int delta) {
    final target = dayPage + delta;
    if (motion == Duration.zero) {
      days.jumpToPage(target);
    } else {
      days.animateToPage(target, duration: motion, curve: Curves.easeOutCubic);
    }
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
    final user = s.data?['user'];
    final inbox = (s.data?['inbox'] as List? ?? []).cast<Json>();
    final theme = Theme.of(context);
    return NavigationDrawer(
      onDestinationSelected: (index) {
        Navigator.pop(context);
        if (index == 1 || index == 2) list(index == 2);
        if (index == 3) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SettingsPage(s, widget.prefs, widget.update),
            ),
          );
        }
      },
      footer: SafeArea(
        top: false,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 28),
          leading: Icon(
            s.pending > 0 || s.status.isNotEmpty
                ? LucideIcons.cloudUpload
                : LucideIcons.cloudCheck,
          ),
          title: Text(
            s.status.isNotEmpty
                ? s.status
                : s.pending > 0
                ? "${s.pending} ${txt('pending', 'ausstehend')}"
                : txt('All synced', 'Synchronisiert'),
          ),
          onTap: s.syncing ? null : s.sync,
        ),
      ),
      header: Padding(
        padding: const EdgeInsets.fromLTRB(26, 24, 16, 20),
        child: Row(
          children: [
            const Image(
              image: appMark,
              width: 38,
              height: 38,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('kalendae', style: theme.textTheme.titleLarge),
                  if (user?['name'] != null)
                    Text(
                      (user['displayName'] as String? ?? '').isEmpty
                          ? user['name']
                          : user['displayName'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: txt('Sync now', 'Jetzt synchronisieren'),
              onPressed: s.syncing ? null : s.sync,
              icon: AnimatedSwitcher(
                duration: motion,
                child: s.syncing
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(LucideIcons.refreshCw, size: 20),
              ),
            ),
          ],
        ),
      ),
      children: [
        NavigationDrawerDestination(
          icon: const Icon(LucideIcons.calendarDays),
          label: Text(txt('Calendar', 'Kalender')),
        ),
        NavigationDrawerDestination(
          icon: const Icon(LucideIcons.search),
          label: Text(txt('Search', 'Suche')),
        ),
        NavigationDrawerDestination(
          icon: const Icon(LucideIcons.trash2),
          label: Text(txt('Trash', 'Papierkorb')),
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
                      child: Text(txt('Mark as read', 'Als gelesen markieren')),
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
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(const SnackBar(content: Text('Offline')));
                  }
                }
              }
            },
          ),
        const Divider(indent: 24, endIndent: 24),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 12, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  txt('My calendars', 'Meine Kalender'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              IconButton(
                tooltip: txt('Add calendar', 'Kalender hinzufügen'),
                icon: const Icon(LucideIcons.plus),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => CreateCalendar(s),
                ),
              ),
            ],
          ),
        ),
        for (final c in s.calendars)
          CheckboxListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 22),
            controlAffinity: ListTileControlAffinity.leading,
            checkboxShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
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
        const Divider(indent: 24, endIndent: 24),
        NavigationDrawerDestination(
          icon: const Icon(LucideIcons.settings),
          label: Text(txt('Settings', 'Einstellungen')),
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
    );
  }

  void list(bool trash) {
    var term = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (cx, update) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.viewInsetsOf(cx).bottom +
                MediaQuery.paddingOf(cx).bottom,
          ),
          child: Column(
            children: [
              TextField(
                autofocus: !trash,
                decoration: InputDecoration(
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(
                    trash ? LucideIcons.trash2 : LucideIcons.search,
                  ),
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
    final theme = Theme.of(context);
    final weather = widget.prefs.days;
    List<Appointment> inRange(DateTime start, int count) {
      final appointments = <Appointment>[];
      for (final e in s.events.where(
        (e) => !hidden.contains(e['calendarId']),
      )) {
        try {
          appointments.addAll(expand(e, start, date(start, count)));
        } on FormatException {
          continue;
        }
      }
      appointments.sort((a, b) => a.start.compareTo(b.start));
      return appointments;
    }

    int offset(DateTime d) =>
        widget.prefs.sunday ? d.weekday % 7 : d.weekday - 1;
    int rows(DateTime d) =>
        ((offset(DateTime(d.year, d.month)) +
                    DateTime(d.year, d.month + 1, 0).day) /
                7)
            .ceil();
    final weeks = rows(selected);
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
      35.0,
      56.0,
    );
    Widget monthGrid(DateTime focus) {
      final base = DateTime(focus.year, focus.month);
      final selectedRow = (offset(base) + focus.day - 1) ~/ 7;
      final start = date(base, -offset(base));
      final weeks = rows(focus);
      final appointments = inRange(start, weeks * 7);
      return OverflowBox(
        alignment: Alignment.topCenter,
        minHeight: 0,
        maxHeight: double.infinity,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (widget.prefs.weekNumbers) weekLabel(txt('Wk', 'KW')),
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
              // Collapse around the selected row while the weekday labels stay put.
              AnimatedBuilder(
                animation: collapse,
                builder: (_, child) => ClipRect(
                  child: Align(
                    alignment: Alignment(0, 2 * selectedRow / (weeks - 1) - 1),
                    heightFactor: 1 - collapse.value * (weeks - 1) / weeks,
                    child: child,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var w = 0; w < weeks; w++)
                      Row(
                        children: [
                          if (widget.prefs.weekNumbers)
                            weekLabel(weekOfRow(date(start, w * 7)).toString()),
                          ...List.generate(7, (i) {
                            final d = date(start, w * 7 + i),
                                chosen = d == focus;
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
                                        AnimatedContainer(
                                          duration: motion,
                                          width: 29,
                                          height: 29,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: chosen
                                                ? Colors.white
                                                : Colors.transparent,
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
                                                  : d.month == focus.month
                                                  ? Colors.white
                                                  : Colors.white54,
                                              fontWeight: FontWeight.w500,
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
            ],
          ),
        ),
      );
    }

    Widget agenda(DateTime focus) {
      final today = inRange(focus, 1);
      final selectedWeather = weather[iso(focus)];
      return Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => move(-1),
                icon: const Icon(LucideIcons.chevronLeft),
              ),
              Expanded(
                child: Text(
                  fmt(txt('EEEE, d MMMM', 'EEEE, d. MMMM')).format(focus),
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
              "${selectedWeather['icon']} ${selectedWeather['high']}° / ${selectedWeather['low']}°C · Open-Meteo",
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
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, indent: 16, endIndent: 16),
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
                                  const Icon(LucideIcons.cloudUpload, size: 16),
                                  const SizedBox(width: 5),
                                  Text(txt('Pending sync', 'Ausstehend')),
                                ],
                              )
                            : null,
                      );
                    },
                  ),
          ),
        ],
      );
    }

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
        title: AnimatedSwitcher(
          duration: motion,
          child: Text(
            fmt('MMMM yyyy').format(selected),
            key: ValueKey((selected.year, selected.month)),
          ),
        ),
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
            TweenAnimationBuilder<double>(
              duration: motion,
              curve: Curves.easeOutCubic,
              tween: Tween(end: rowHeight * (weeks - 1)),
              builder: (_, travel, child) => AnimatedBuilder(
                animation: collapse,
                builder: (_, grid) => SizedBox(
                  height:
                      rowHeight +
                      travel * (1 - collapse.value) +
                      28 +
                      MediaQuery.textScalerOf(context).scale(12) * 1.5,
                  child: grid,
                ),
                child: child,
              ),
              child: PageView.builder(
                controller: months,
                onPageChanged: (page) => setState(() {
                  selected = period(page - monthPage);
                  monthPage = page;
                }),
                itemBuilder: (_, page) => monthGrid(period(page - monthPage)),
              ),
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragStart: (_) {
                  draggingAgenda = true;
                  collapse.stop();
                },
                onVerticalDragUpdate: (d) {
                  final travel = rowHeight * (weeks - 1);
                  collapse.value -= d.delta.dy / travel;
                },
                onVerticalDragEnd: (d) {
                  final velocity = d.primaryVelocity ?? 0;
                  settleAgenda(
                    velocity.abs() > 350 ? velocity < 0 : collapse.value >= 0.5,
                  );
                },
                onVerticalDragCancel: () {
                  if (draggingAgenda) settleAgenda(compact);
                },
                child: Material(
                  color: theme.scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      Semantics(
                        button: true,
                        label: compact
                            ? txt('Show month', 'Monat anzeigen')
                            : txt('Show week', 'Woche anzeigen'),
                        child: GestureDetector(
                          key: const ValueKey('agenda-handle'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => settleAgenda(!compact),
                          child: SizedBox(
                            width: double.infinity,
                            height: 32,
                            child: Center(
                              child: AnimatedBuilder(
                                animation: collapse,
                                builder: (_, child) => SizedBox(
                                  width: 40 + 16 * collapse.value,
                                  height: 4,
                                  child: child,
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    color: theme.colorScheme.outlineVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: PageView.builder(
                          controller: days,
                          onPageChanged: (page) => setState(() {
                            selected = date(selected, page - dayPage);
                            dayPage = page;
                          }),
                          itemBuilder: (_, page) =>
                              agenda(date(selected, page - dayPage)),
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
        tooltip: txt('New event', 'Neuer Termin'),
        backgroundColor: orange,
        elevation: 1,
        foregroundColor: Colors.black,
        onPressed: () => edit(),
        child: const Icon(LucideIcons.plus),
      ),
    );
  }
}
