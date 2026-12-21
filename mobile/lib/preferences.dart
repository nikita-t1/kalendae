import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'store.dart';

String tr(BuildContext context, String en, String de) =>
    Localizations.localeOf(context).languageCode == 'de' ? de : en;

class Preferences {
  String theme = 'system', lang = 'system', calendar = '';
  int hour = 9, minutes = 60;
  bool sunday = false, ampm = false, dots = true;
  List<int> reminders = [];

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
        for (final m in choices)
          CheckboxListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(switch (m) {
              0 => t('At start', 'Bei Beginn'),
              60 => t('1 hour before', '1 Stunde vorher'),
              120 => t('2 hours before', '2 Stunden vorher'),
              1440 => t('1 day before', '1 Tag vorher'),
              _ => '$m ${t("min before", "Min. vorher")}',
            }),
            value: value.contains(m),
            onChanged:
                onChanged == null || (value.length >= 8 && !value.contains(m))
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
    );
  }
}

class SettingsPage extends StatefulWidget {
  final CalendarStore store;
  final Preferences prefs;
  final VoidCallback update;
  const SettingsPage(this.store, this.prefs, this.update, {super.key});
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
        title: Text(t('Settings', 'Einstellungen')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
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
            const Divider(),
            Text(
              t('New events', 'Neue Termine'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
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
        ),
      ),
    );
  }
}
