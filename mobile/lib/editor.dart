import 'package:material_ui/material_ui.dart';
import 'package:rrule/rrule.dart';
import 'package:timezone/timezone.dart' as tz;
import 'dates.dart';
import 'main.dart' show tr;
import 'store.dart';
import 'reminders.dart';

class Editor extends StatefulWidget {
  final CalendarStore store;
  final DateTime day;
  final Json? event;
  const Editor(this.store, this.day, this.event, {super.key});
  @override
  State<Editor> createState() => _Editor();
}

class _Editor extends State<Editor> {
  final values = <String, TextEditingController>{};
  late DateTime start, end;
  late bool all, readOnly;
  late String calendar;
  String error = '';
  late bool existing;
  String t(String en, String de) => tr(context, en, de);
  @override
  void initState() {
    super.initState();
    final e = widget.event;
    existing = e != null;
    final c = widget.store.calendars.firstWhere(
      (x) => e != null ? x['id'] == e['calendarId'] : x['role'] != 'viewer',
    );
    calendar = c['id'];
    readOnly = c['role'] == 'viewer';
    for (final k in [
      'title',
      'location',
      'notes',
      'url',
      'rule',
      'zone',
      'reminders',
    ]) {
      values[k] = TextEditingController(
        text: k == 'reminders'
            ? (e?[k] as List?)?.join(', ')
            : e?[k] ?? (k == 'zone' ? 'Europe/Berlin' : ''),
      );
    }
    final d = widget.day;
    start = e == null
        ? DateTime(d.year, d.month, d.day, 9)
        : DateTime.parse(e['start']);
    end = e == null
        ? start.add(const Duration(hours: 1))
        : DateTime.parse(e['end']);
    all = e?['start']?.length == 10;
  }

  @override
  void dispose() {
    for (final c in values.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> pick(bool first) async {
    final initial = first ? start : end;
    final d = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1800),
      lastDate: DateTime(2400),
    );
    if (d == null || !mounted) return;
    final time = all
        ? const TimeOfDay(hour: 0, minute: 0)
        : await showTimePicker(
            context: context,
            initialTime: TimeOfDay.fromDateTime(initial),
          );
    if (time == null || !mounted) return;
    final result = DateTime(d.year, d.month, d.day, time.hour, time.minute);
    setState(() {
      if (first) {
        end = result.add(end.difference(start));
        start = result;
      } else {
        end = result;
      }
    });
  }

  Future<void> save() async {
    try {
      final fields = <String, dynamic>{
        for (final k in values.keys) k: values[k]!.text.trim(),
      };
      if (fields['title'] == '' || !end.isAfter(start)) {
        throw FormatException(
          t('Check title and dates', 'Titel und Datum prüfen'),
        );
      }
      fields['start'] = all
          ? iso(start)
          : start.toIso8601String().substring(0, 19);
      fields['end'] = all ? iso(end) : end.toIso8601String().substring(0, 19);
      if (all) fields['zone'] = '';
      if (fields['zone'] != '') tz.getLocation(fields['zone']);
      if (fields['rule'] != '') {
        RecurrenceRule.fromString("RRULE:${fields['rule']}");
      }
      final reminders = (fields['reminders'] as String)
          .split(',')
          .where((x) => x.trim().isNotEmpty)
          .map(int.parse)
          .toList();
      if (reminders.any((n) => n < 0 || n > 525600) || reminders.length > 8) {
        throw const FormatException('Invalid reminder');
      }
      fields['reminders'] = reminders;
      if (reminders.isNotEmpty) await Reminders.permission();
      if (existing) {
        fields.removeWhere(
          (k, v) => v.toString() == widget.event?[k].toString(),
        );
      }
      await widget.store.change(
        existing ? 'update' : 'create',
        existing ? widget.event! : {'calendarId': calendar},
        fields,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  Widget field(String k, String label) => TextField(
    controller: values[k],
    readOnly: readOnly,
    maxLines: k == 'notes' ? 3 : 1,
    decoration: InputDecoration(labelText: label),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        existing ? t('Event', 'Termin') : t('New event', 'Neuer Termin'),
      ),
      actions: [
        if (!readOnly)
          TextButton(onPressed: save, child: Text(t('Save', 'Speichern'))),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (error.isNotEmpty)
          Text(error, style: const TextStyle(color: Colors.red)),
        field('title', t('Title', 'Titel')),
        DropdownButton<String>(
          value: calendar,
          isExpanded: true,
          items: [
            for (final c in widget.store.calendars)
              if (c['role'] != 'viewer' || c['id'] == calendar)
                DropdownMenuItem(value: c['id'], child: Text(c['name'])),
          ],
          onChanged: existing ? null : (v) => setState(() => calendar = v!),
        ),
        SwitchListTile(
          title: Text(t('All day', 'Ganztägig')),
          value: all,
          onChanged: readOnly
              ? null
              : (v) => setState(() {
                  all = v;
                  if (v) {
                    start = date(start);
                    end = date(end);
                    if (!end.isAfter(start)) end = date(start, 1);
                  } else {
                    start = date(start).add(const Duration(hours: 9));
                    end = start.add(const Duration(hours: 1));
                  }
                }),
        ),
        for (final first in [true, false])
          ListTile(
            title: Text(
              first
                  ? t('Start', 'Beginn')
                  : all
                  ? t('End (exclusive)', 'Ende (exklusiv)')
                  : t('End', 'Ende'),
            ),
            subtitle: Text(
              (first ? start : end).toString().substring(0, all ? 10 : 16),
            ),
            onTap: readOnly ? null : () => pick(first),
          ),
        if (!all) field('zone', t('Time zone', 'Zeitzone')),
        field(
          'rule',
          t('Repeat series · FREQ=WEEKLY', 'Ganze Serie · FREQ=WEEKLY'),
        ),
        field(
          'reminders',
          t('Minutes before · 15, 60', 'Minuten vorher · 15, 60'),
        ),
        field('location', t('Location', 'Ort')),
        field('notes', t('Notes', 'Notizen')),
        field('url', 'URL'),
        if (existing && !readOnly)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              TextButton(
                onPressed: () => setState(() => existing = false),
                child: Text(t('Duplicate', 'Duplizieren')),
              ),
              TextButton(
                onPressed: () async {
                  await widget.store.change('delete', widget.event!);
                  if (context.mounted) Navigator.pop(context);
                },
                child: Text(t('Move to trash', 'In den Papierkorb')),
              ),
            ],
          ),
      ],
    ),
  );
}
