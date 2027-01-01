import '../data/calendar_models.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../preferences.dart';
import '../store.dart';
import '../account/login.dart';
import '../ui.dart';
import '../widgets/choices.dart';
import 'subscriptions.dart';
import 'sessions.dart';
import 'webcal_links.dart';
import 'rejected_edits.dart';
import 'household.dart';
import 'export_settings.dart';
import 'import_settings.dart';
import 'profile_settings.dart';
import 'weather_settings.dart';

enum Panel {
  household,
  sync,
  links,
  sessions,
  subscriptions,
  profile,
  appearance,
  calendar,
  events,
  weather,
  importFile,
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
          SnackBar(content: Text(strings(context).msgCouldNotSavePreferences)),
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
    key: ValueKey((label, value)),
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
    final defaults = widget.store.data?['user']?['preferences'] as Json?;
    final l = strings(context);
    final panel = widget.panel;
    final menu = {
      if (!widget.store.deviceOnly)
        Panel.profile: (LucideIcons.userRound, strings(context).msgProfile),
      Panel.appearance: (
        LucideIcons.palette,
        strings(context).msgAppearanceLanguage,
      ),
      Panel.calendar: (
        LucideIcons.calendarDays,
        strings(context).msgCalendarView,
      ),
      Panel.events: (LucideIcons.calendarPlus, strings(context).msgNewEvents),
      if (!widget.store.deviceOnly)
        Panel.weather: (LucideIcons.cloudSun, strings(context).msgWeather),
      if (!widget.store.deviceOnly)
        Panel.importFile: (LucideIcons.upload, l.importTitle),
      if (!widget.store.deviceOnly)
        Panel.export: (
          LucideIcons.download,
          strings(context).msgExportCalendars,
        ),
      if (!widget.store.deviceOnly)
        Panel.subscriptions: (
          LucideIcons.calendarDays,
          strings(context).msgSubscriptions,
        ),
      if (!widget.store.deviceOnly)
        Panel.sync: (LucideIcons.cloud, strings(context).syncHelp),
      if (!widget.store.deviceOnly)
        Panel.links: (LucideIcons.link, l.linkTitle),
      if (!widget.store.deviceOnly)
        Panel.sessions: (
          LucideIcons.shield,
          strings(context).msgSessionsAppPasswords,
        ),
      if (!widget.store.deviceOnly &&
          widget.store.data?['user']?['admin'] == true)
        Panel.household: (LucideIcons.users, strings(context).msgHousehold),
      Panel.info: (LucideIcons.info, 'Info'),
    };
    final calendars = {
      '': strings(context).msgFirstWritableCalendar,
      for (final c in widget.store.calendars)
        if (c['role'] != 'viewer') c['id'] as String: c['name'] as String,
    };
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(menu[panel]?.$2 ?? strings(context).msgSettings),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            if (panel == null && widget.store.deviceOnly)
              ListTile(
                leading: const Icon(LucideIcons.cloud),
                title: Text(strings(context).msgConnectToServer),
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
              choice(strings(context).msgAppearance, p.theme, {
                'system': 'System',
                'dark': strings(context).msgDark,
                'light': strings(context).msgLight,
                'AMOLED': 'AMOLED',
              }, (v) => p.theme = v),
              choice(strings(context).msgLanguage, p.lang, {
                'system': 'System',
                'en': 'English',
                'de': 'Deutsch',
              }, (v) => p.lang = v),
            ],
            if (panel == Panel.calendar) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings(context).msgShowISOWeekNumbers),
                value: p.weekNumbers,
                onChanged: (v) => apply(() => p.weekNumbers = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings(context).msgStartWeekOnSunday),
                value: p.sunday,
                onChanged: (v) => apply(() => p.sunday = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings(context).msg12HourClock),
                value: p.ampm,
                onChanged: (v) => apply(() => p.ampm = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings(context).msgEventDots),
                value: p.dots,
                onChanged: (v) => apply(() => p.dots = v),
              ),
            ],
            if (panel == Panel.events) ...[
              choice(
                strings(context).msgDefaultCalendar,
                calendars.containsKey(p.calendar) ? p.calendar : '',
                calendars,
                (v) => p.calendar = v,
              ),
              choice(strings(context).msgStartTime, p.hour, {
                for (var i = 0; i < 24; i++)
                  i: '${i.toString().padLeft(2, "0")}:00',
              }, (v) => p.hour = v),
              choice(strings(context).msgDuration, p.minutes, {
                for (final m in [15, 30, 45, 60, 90, 120, 180]) m: '$m min',
              }, (v) => p.minutes = v),
              const SizedBox(height: 18),
              ReminderList(p.reminders, (v) => apply(() => p.reminders = v)),
              if (!widget.store.deviceOnly) ...[
                Text(l.defaultsInfo),
                OutlinedButton(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await widget.store.api.savePreferences(
                        ApiPreferences(
                          hour: p.hour,
                          minutes: p.minutes,
                          reminders: p.reminders,
                          sunday: p.sunday,
                          ampm: p.ampm,
                          weekNumbers: p.weekNumbers,
                        ),
                      );
                      await widget.store.sync();
                      if (!mounted) return;
                      setState(() {});
                      messenger.showSnackBar(
                        SnackBar(content: Text(l.defaultsOk)),
                      );
                    } catch (_) {
                      if (mounted) {
                        messenger.showSnackBar(
                          SnackBar(content: Text(l.msgCouldNotSavePreferences)),
                        );
                      }
                    }
                  },
                  child: Text(l.defaultsSave),
                ),
                OutlinedButton(
                  onPressed: defaults == null
                      ? null
                      : () => apply(() {
                          p.hour = defaults['hour'];
                          p.minutes = defaults['minutes'];
                          p.reminders = List<int>.from(defaults['reminders']);
                          p.sunday = defaults['sunday'];
                          p.weekNumbers = defaults['weekNumbers'];
                          p.ampm = defaults['ampm'];
                        }),
                  child: Text(l.defaultsApply),
                ),
              ],
            ],

            if (panel == Panel.subscriptions) Subscriptions(widget.store),
            if (panel == Panel.links) WebcalLinks(widget.store),
            if (panel == Panel.sessions) Sessions(widget.store),
            if (panel == Panel.household) Household(widget.store),
            if (panel == Panel.sync) ...[
              ListTile(
                title: Text(widget.store.url),
                subtitle: Text(widget.store.data?['user']?['name'] ?? ''),
              ),
              RejectedEdits(widget.store),
              const Divider(),
              Text(strings(context).syncTips),
            ],
            if (panel == Panel.profile) ProfileSettings(store: widget.store),
            if (panel == Panel.weather)
              WeatherSettings(store: widget.store, prefs: p, apply: apply),
            if (panel == Panel.importFile) ImportSettings(widget.store),
            if (panel == Panel.export) ExportSettings(store: widget.store),
            if (panel == Panel.info) ...[
              Image.asset('assets/kalendae.png', height: 76),
              const SizedBox(height: Palette.spaceMd),
              Text(
                'kalendae',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                strings(context).msgASelfHostedCalendarForYourHousehold,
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
                title: Text(strings(context).msgAccount),
                subtitle: Text(widget.store.data?['user']?['name'] ?? ''),
              ),
              const Divider(),
              ListTile(
                title: Text(strings(context).msgQuickGuide),
                subtitle: Text(
                  strings(context).msgSwipeTheCalendarToChangeMonthsTapThe,
                ),
              ),
              ListTile(
                title: Text(strings(context).msgLicenses),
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
