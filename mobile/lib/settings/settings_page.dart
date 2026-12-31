import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../preferences.dart';
import '../store.dart';
import '../login.dart';
import '../ui.dart';
import '../widgets/choices.dart';
import 'subscriptions.dart';
import 'sessions.dart';
import 'household.dart';
import 'export_settings.dart';
import 'profile_settings.dart';
import 'weather_settings.dart';

enum Panel {
  household,
  sessions,
  subscriptions,
  profile,
  appearance,
  calendar,
  events,
  weather,
  export,
  info,
}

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
      if (!widget.store.deviceOnly)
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
      if (!widget.store.deviceOnly)
        Panel.weather: (LucideIcons.cloudSun, t('Weather', 'Wetter')),
      if (!widget.store.deviceOnly)
        Panel.export: (
          LucideIcons.download,
          t('Export calendars', 'Kalender exportieren'),
        ),
      if (!widget.store.deviceOnly)
        Panel.subscriptions: (
          LucideIcons.calendarDays,
          t('Subscriptions', 'Abonnements'),
        ),
      if (!widget.store.deviceOnly)
        Panel.sessions: (
          LucideIcons.shield,
          t('Sessions & app passwords', 'Sitzungen und App-Passwörter'),
        ),
      if (!widget.store.deviceOnly &&
          widget.store.data?['user']?['admin'] == true)
        Panel.household: (LucideIcons.users, t('Household', 'Haushalt')),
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
            if (panel == null && widget.store.deviceOnly)
              ListTile(
                leading: const Icon(LucideIcons.cloud),
                title: Text(t('Connect to server', 'Mit Server verbinden')),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => Login(widget.store)),
                ),
              ),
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

            if (panel == Panel.subscriptions) Subscriptions(widget.store),
            if (panel == Panel.sessions) Sessions(widget.store),
            if (panel == Panel.household) Household(widget.store),
            if (panel == Panel.profile) ProfileSettings(store: widget.store),
            if (panel == Panel.weather)
              WeatherSettings(store: widget.store, prefs: p, apply: apply),
            if (panel == Panel.export) ExportSettings(store: widget.store),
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
