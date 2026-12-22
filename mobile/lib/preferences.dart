import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'store.dart';

Color calendarColor(Json calendar) {
  final hex = calendar['color'] as String?;
  return Color(
    int.tryParse('ff${hex?.replaceFirst('#', '')}', radix: 16) ?? 0xff3f51b5,
  );
}

String tr(BuildContext context, String en, String de) =>
    Localizations.localeOf(context).languageCode == 'de' ? de : en;

class Preferences {
  String theme = 'system', lang = 'system', calendar = '';
  int hour = 9, minutes = 60;
  bool sunday = false, ampm = false, dots = true;
  List<int> reminders = [];
  bool weekNumbers = false;
  Json? place;
  Json days = {};
  final unavailable = ValueNotifier(false);
  DateTime? lastCheck;
  Future<void> forecast(CalendarStore store) async {
    final current = place;
    if (current == null || store.token.isEmpty) return;
    if (lastCheck != null &&
        DateTime.now().difference(lastCheck!).inMinutes <
            (unavailable.value ? 5 : 60)) {
      return;
    }
    lastCheck = DateTime.now();
    try {
      final data = await store.call('weather', current);
      if (place == current) {
        days = data['days'] as Json;
        unavailable.value = false;
      }
    } catch (_) {
      if (place == current) unavailable.value = true;
    }
  }

  void setPlace(Json? value) {
    place = value;
    days = {};
    lastCheck = null;
    unavailable.value = false;
  }

  Future<void> read(CalendarStore store) async {
    final v =
        jsonDecode(await store.storage.read(key: 'preferences') ?? '{}')
            as Json;
    theme = v['theme'] ?? await store.storage.read(key: 'theme') ?? theme;
    lang = v['lang'] ?? await store.storage.read(key: 'lang') ?? lang;
    hour = v['hour'] ?? hour;
    minutes = v['minutes'] ?? minutes;
    sunday = v['sunday'] ?? sunday;
    ampm = v['ampm'] ?? ampm;
    calendar = v['calendar'] ?? calendar;
    weekNumbers = v['weekNumbers'] ?? false;
    setPlace(v['place']);
    dots = v['dots'] ?? dots;
    reminders = (v['reminders'] as List? ?? []).cast<int>();
  }

  Future<void> save(CalendarStore store) => store.storage.write(
    key: 'preferences',
    value: jsonEncode({
      'theme': theme,
      'lang': lang,
      'hour': hour,
      'minutes': minutes,
      'sunday': sunday,
      'ampm': ampm,
      'calendar': calendar,
      'weekNumbers': weekNumbers,
      'place': place,
      'dots': dots,
      'reminders': reminders,
    }),
  );
}

class ReminderList extends StatelessWidget {
  final List<int> value;
  final ValueChanged<List<int>>? onChanged;
  const ReminderList(this.value, this.onChanged, {super.key});
  @override
  Widget build(BuildContext context) {
    String t(String en, String de) => tr(context, en, de);
    final choices = <int>{0, 5, 10, 15, 30, 60, 120, 1440, ...value}.toList()
      ..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t('Reminders', 'Erinnerungen'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final m in choices)
              FilterChip(
                label: Text(switch (m) {
                  0 => t('At start', 'Bei Beginn'),
                  60 => t('1 hour before', '1 Stunde vorher'),
                  120 => t('2 hours before', '2 Stunden vorher'),
                  1440 => t('1 day before', '1 Tag vorher'),
                  _ => '$m ${t("min before", "Min. vorher")}',
                }),
                selected: value.contains(m),
                onSelected:
                    onChanged == null ||
                        (value.length >= 8 && !value.contains(m))
                    ? null
                    : (checked) {
                        final next = List<int>.of(value);
                        if (checked == true) {
                          next.add(m);
                        } else {
                          next.remove(m);
                        }
                        onChanged!(next);
                      },
              ),
          ],
        ),
      ],
    );
  }
}

class ColorChoices extends StatelessWidget {
  final String color;
  final ValueChanged<String>? onChanged;
  const ColorChoices(this.color, this.onChanged, {super.key});
  @override
  Widget build(BuildContext context) {
    String txt(String en, String de) => tr(context, en, de);
    final colors = {
      '#3F51B5': 'Indigo',
      '#008577': txt('Teal', 'Petrol'),
      '#C2410C': 'Orange',
      '#BE185D': 'Pink',
      '#7E22CE': txt('Purple', 'Violett'),
    };
    return Wrap(
      children: [
        for (final entry in colors.entries)
          Semantics(
            selected: color == entry.key,
            child: IconButton(
              tooltip: entry.value,
              onPressed: onChanged == null ? null : () => onChanged!(entry.key),
              icon: CircleAvatar(
                radius: 15,
                backgroundColor: calendarColor({'color': entry.key}),
                child: color == entry.key
                    ? const Icon(
                        LucideIcons.check,
                        size: 18,
                        color: Colors.white,
                      )
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

enum Panel { profile, appearance, calendar, events, weather, export, info }

class SettingsPage extends StatefulWidget {
  final CalendarStore store;
  final Preferences prefs;
  final VoidCallback update;
  final Panel? panel;
  const SettingsPage(
    this.store,
    this.prefs,
    this.update, {
    super.key,
    this.panel,
  });
  @override
  State<SettingsPage> createState() => _SettingsPage();
}

class _SettingsPage extends State<SettingsPage> {
  Preferences get p => widget.prefs;
  Future<void> writes = Future.value();
  void apply(VoidCallback edit) {
    setState(edit);
    widget.update();
    final store = widget.store;
    final prefs = p;
    writes = writes.then((_) => prefs.save(store)).catchError((Object error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                context,
                'Could not save preferences',
                'Einstellungen konnten nicht gespeichert werden',
              ),
            ),
          ),
        );
      }
    });
  }

  Json get user => widget.store.data?['user'] as Json? ?? {};
  late final displayName = TextEditingController(
    text: user['displayName'] ?? '',
  );
  late String avatarColor = user['avatarColor'] ?? '#3F51B5';
  Future<void> saveProfile() async {
    setState(() => saving = true);
    try {
      await widget.store.call('profile', {
        'displayName': displayName.text.trim(),
        'avatarColor': avatarColor,
      });
      await widget.store.sync();
      if (mounted) message('Profile saved', 'Profil gespeichert');
    } catch (_) {
      if (mounted) {
        message(
          'Could not save profile. Check your connection.',
          'Profil konnte nicht gespeichert werden. Verbindung prüfen.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  final currentPassword = TextEditingController();
  final newPassword = TextEditingController();
  final confirmation = TextEditingController();
  String passwordStatus = '';

  Future<void> changePassword() async {
    String t(String en, String de) => tr(context, en, de);
    final next = newPassword.text;
    if (currentPassword.text.isEmpty || next.length < 12 || next.length > 256) {
      setState(
        () => passwordStatus = t(
          'Enter your current password and a new password of 12–256 characters.',
          'Aktuelles Passwort und neues Passwort mit 12–256 Zeichen eingeben.',
        ),
      );
      return;
    }
    if (next != confirmation.text) {
      setState(
        () => passwordStatus = t(
          'Passwords do not match',
          'Passwörter stimmen nicht überein',
        ),
      );
      return;
    }
    setState(() {
      saving = true;
      passwordStatus = '';
    });
    try {
      await widget.store.call('password', {
        'currentPassword': currentPassword.text,
        'newPassword': next,
      });
      if (!mounted) return;
      currentPassword.clear();
      newPassword.clear();
      confirmation.clear();
      passwordStatus = t('Password changed', 'Passwort geändert');
    } catch (e) {
      if (!mounted) return;
      passwordStatus = e is RequestFailed && e.status == 403
          ? t('Incorrect current password', 'Das aktuelle Passwort ist falsch')
          : t(
              'Could not change password. Check your connection and sign-in.',
              'Passwortänderung fehlgeschlagen. Verbindung und Anmeldung prüfen.',
            );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  final city = TextEditingController();
  List<Json> places = [];
  bool searching = false, failed = false, empty = false, saving = false;
  @override
  void dispose() {
    if (widget.panel == Panel.profile) displayName.dispose();
    currentPassword.dispose();
    newPassword.dispose();
    confirmation.dispose();
    city.dispose();
    super.dispose();
  }

  Future<void> searchCity() async {
    if (searching || city.text.trim().length < 2) return;
    setState(() {
      searching = true;
      failed = empty = false;
      places = [];
    });
    try {
      final response = await widget.store.call('weather', {
        'city': city.text.trim(),
        'language': Localizations.localeOf(context).languageCode,
      });
      if (!mounted) return;
      places = (response['places'] as List).cast<Json>();
      empty = places.isEmpty;
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => searching = false);
    }
  }

  void choosePlace(Json? value) {
    apply(() {
      p.setPlace(value);
      places = [];
      city.clear();
      failed = empty = false;
    });
  }

  Future<void> saveFile(Json calendar) async {
    setState(() => saving = true);
    try {
      final result = await widget.store.request(
        'export?id=${Uri.encodeQueryComponent(calendar['id'])}',
      );
      if (!mounted) return;
      if (!(result.headers['content-type'] ?? '').startsWith('text/calendar')) {
        throw const FormatException();
      }
      final name = calendar['name'].toString().replaceAll(
        RegExp(r'[^a-zA-Z0-9 _.-]'),
        '_',
      );
      final saved = await const MethodChannel('kalendae/device')
          .invokeMethod<bool>('export', {
            'bytes': result.bodyBytes,
            'name': '$name.ics',
          });
      if (mounted && saved == true) {
        message('Calendar saved', 'Kalender gespeichert');
      }
    } catch (_) {
      if (mounted) {
        message(
          'Export failed. Check your connection.',
          'Export fehlgeschlagen. Verbindung prüfen.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void message(String en, String de) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(tr(context, en, de))));
  Widget choice<T>(
    String label,
    T value,
    Map<T, String> values,
    ValueChanged<T> change,
  ) => DropdownButtonFormField<T>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final entry in values.entries)
        DropdownMenuItem(
          value: entry.key,
          child: Text(entry.value, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (v) {
      if (v != null) apply(() => change(v));
    },
  );
  @override
  Widget build(BuildContext context) {
    String t(String en, String de) => tr(context, en, de);
    final panel = widget.panel;
    final menu = {
      Panel.profile: (LucideIcons.userRound, t('Profile', 'Profil')),
      Panel.appearance: (
        LucideIcons.palette,
        t('Appearance & language', 'Design und Sprache'),
      ),
      Panel.calendar: (
        LucideIcons.calendarDays,
        t('Calendar view', 'Kalenderansicht'),
      ),
      Panel.events: (LucideIcons.calendarPlus, t('New events', 'Neue Termine')),
      Panel.weather: (LucideIcons.cloudSun, t('Weather', 'Wetter')),
      Panel.export: (
        LucideIcons.download,
        t('Export calendars', 'Kalender exportieren'),
      ),
      Panel.info: (LucideIcons.info, 'Info'),
    };
    final calendars = {
      '': t('First writable calendar', 'Erster bearbeitbarer Kalender'),
      for (final c in widget.store.calendars)
        if (c['role'] != 'viewer') c['id'] as String: c['name'] as String,
    };
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(menu[panel]?.$2 ?? t('Settings', 'Einstellungen')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            if (panel == null)
              for (final entry in menu.entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.secondaryContainer,
                    foregroundColor: Theme.of(
                      context,
                    ).colorScheme.onSecondaryContainer,
                    child: Icon(entry.value.$1, size: 20),
                  ),
                  title: Text(entry.value.$2),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SettingsPage(
                        widget.store,
                        p,
                        widget.update,
                        panel: entry.key,
                      ),
                    ),
                  ),
                ),
            if (panel == Panel.appearance) ...[
              choice(t('Appearance', 'Design'), p.theme, {
                'system': 'System',
                'dark': t('Dark', 'Dunkel'),
                'light': t('Light', 'Hell'),
                'AMOLED': 'AMOLED',
              }, (v) => p.theme = v),
              choice(t('Language', 'Sprache'), p.lang, {
                'system': 'System',
                'en': 'English',
                'de': 'Deutsch',
              }, (v) => p.lang = v),
            ],
            if (panel == Panel.calendar) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  t('Show ISO week numbers', 'Kalenderwochen anzeigen (ISO)'),
                ),
                value: p.weekNumbers,
                onChanged: (v) => apply(() => p.weekNumbers = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t('Start week on Sunday', 'Wochenbeginn Sonntag')),
                value: p.sunday,
                onChanged: (v) => apply(() => p.sunday = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t('12-hour clock', '12-Stunden-Format')),
                value: p.ampm,
                onChanged: (v) => apply(() => p.ampm = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t('Event dots', 'Terminpunkte')),
                value: p.dots,
                onChanged: (v) => apply(() => p.dots = v),
              ),
            ],
            if (panel == Panel.events) ...[
              choice(
                t('Default calendar', 'Standardkalender'),
                calendars.containsKey(p.calendar) ? p.calendar : '',
                calendars,
                (v) => p.calendar = v,
              ),
              choice(t('Start time', 'Beginn'), p.hour, {
                for (var i = 0; i < 24; i++)
                  i: '${i.toString().padLeft(2, "0")}:00',
              }, (v) => p.hour = v),
              choice(t('Duration', 'Dauer'), p.minutes, {
                for (final m in [15, 30, 45, 60, 90, 120, 180]) m: '$m min',
              }, (v) => p.minutes = v),
              const SizedBox(height: 18),
              ReminderList(p.reminders, (v) => apply(() => p.reminders = v)),
            ],
            if (panel == Panel.weather) ...[
              Text(
                t(
                  'For a 16-day forecast in °C, your server sends the search and city coordinates to Open-Meteo (open-meteo.com).',
                  'Für die 16-Tage-Vorhersage in °C sendet dein Server Suchbegriff und Ortskoordinaten an Open-Meteo (open-meteo.com).',
                ),
              ),
              if (p.place != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(p.place!['name']),
                  trailing: TextButton(
                    onPressed: () => choosePlace(null),
                    child: Text(t('Turn off', 'Ausschalten')),
                  ),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: city,
                maxLength: 80,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => searchCity(),
                decoration: InputDecoration(
                  labelText: t('City or postal code', 'Ort oder Postleitzahl'),
                  suffixIcon: IconButton(
                    tooltip: t('Search', 'Suchen'),
                    onPressed: searching ? null : searchCity,
                    icon: const Icon(LucideIcons.search),
                  ),
                ),
              ),
              if (searching) const LinearProgressIndicator(),
              if (empty) Text(t('No places found', 'Keine Orte gefunden')),
              ValueListenableBuilder(
                valueListenable: p.unavailable,
                builder: (_, offline, _) => failed || offline
                    ? Text(t('Weather unavailable', 'Wetter nicht verfügbar'))
                    : const SizedBox(),
              ),
              for (final place in places)
                ListTile(
                  leading: const Icon(LucideIcons.mapPin),
                  title: Text(place['name']),
                  onTap: () => choosePlace(place),
                ),
            ],
            if (panel == Panel.export) ...[
              Text(
                t(
                  'Save the last synced version as an iCalendar file.',
                  'Letzten synchronisierten Stand als iCalendar-Datei speichern.',
                ),
              ),
              if (saving) const LinearProgressIndicator(),
              for (final c in widget.store.calendars)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: !saving,
                  title: Text(c['name']),
                  subtitle: const Text('.ics'),
                  trailing: const Icon(LucideIcons.download),
                  onTap: () => saveFile(c),
                ),
            ],
            if (panel == Panel.profile) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: calendarColor({'color': avatarColor}),
                  foregroundColor: Colors.white,
                  child: Text(
                    (displayName.text.trim().isEmpty
                            ? (user['name'] as String? ?? '')
                            : displayName.text.trim())
                        .characters
                        .take(1)
                        .toString()
                        .toUpperCase(),
                  ),
                ),
                title: Text(user['name'] ?? ''),
                subtitle: Text(
                  user['admin'] == true
                      ? 'Administrator'
                      : t('Member', 'Mitglied'),
                ),
              ),
              TextField(
                controller: displayName,
                enabled: !saving,
                maxLength: 64,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: t('Display name', 'Anzeigename'),
                  hintText: user['name'],
                ),
              ),
              Text(t('Avatar color', 'Avatarfarbe')),
              ColorChoices(
                avatarColor,
                saving ? null : (v) => setState(() => avatarColor = v),
              ),
              OutlinedButton(
                onPressed: saving ? null : saveProfile,
                child: Text(t('Save profile', 'Profil speichern')),
              ),
              const Divider(height: 32),
              Text(
                t('Change password', 'Passwort ändern'),
                style: Theme.of(context).textTheme.titleMedium,
              ),

              for (final (controller, label) in [
                (currentPassword, t('Current password', 'Aktuelles Passwort')),
                (
                  newPassword,
                  t(
                    'New password (12–256 characters)',
                    'Neues Passwort (12–256 Zeichen)',
                  ),
                ),
                (
                  confirmation,
                  t('Confirm new password', 'Neues Passwort bestätigen'),
                ),
              ])
                TextField(
                  controller: controller,
                  enabled: !saving,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(labelText: label),
                ),
              const SizedBox(height: 16),
              Text(
                t(
                  'Other browsers and phones will be signed out. App passwords stay active.',
                  'Andere Browser und Geräte werden abgemeldet. App-Passwörter bleiben gültig.',
                ),
              ),
              FilledButton(
                onPressed: saving ? null : changePassword,
                child: Text(t('Change password', 'Passwort ändern')),
              ),
              if (passwordStatus.isNotEmpty) Text(passwordStatus),
            ],
            if (panel == Panel.info) ...[
              Image.asset('assets/kalendae.png', height: 76),
              const SizedBox(height: 12),
              Text(
                'kalendae',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                t(
                  'A self-hosted calendar for your household.',
                  'Ein selbst gehosteter Kalender für deinen Haushalt.',
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              const ListTile(
                title: Text('Version'),
                trailing: Text('0.1.0-alpha.5-dev'),
              ),
              ListTile(
                title: const Text('Server'),
                subtitle: Text(widget.store.url),
              ),
              ListTile(
                title: Text(t('Account', 'Konto')),
                subtitle: Text(widget.store.data?['user']?['name'] ?? ''),
              ),
              const Divider(),
              ListTile(
                title: Text(t('Quick guide', 'Kurzanleitung')),
                subtitle: Text(
                  t(
                    'Swipe the calendar to change months. Tap the divider for a week. Long-press a date to create an event.',
                    'Im Kalender wischen, um den Monat zu wechseln. Für die Woche auf den Trenner tippen. Datum gedrückt halten, um einen Termin anzulegen.',
                  ),
                ),
              ),
              ListTile(
                title: Text(t('Licenses', 'Lizenzen')),
                subtitle: const Text('AGPL-3.0-or-later'),
                trailing: const Icon(LucideIcons.chevronRight),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'kalendae',
                  applicationVersion: '0.1.0-alpha.5-dev',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
