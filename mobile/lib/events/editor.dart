import 'rule_builder.dart';
import 'overlaps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rrule/rrule.dart';
import 'package:timezone/timezone.dart' as tz;
import '../dates.dart';
import '../preferences.dart';
import '../ui.dart';
import '../widgets/choices.dart';
import 'event_art.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../store.dart';
import '../reminders.dart';

class Editor extends StatefulWidget {
  final CalendarStore store;
  final DateTime day;
  final Json? event;
  final Preferences prefs;
  const Editor(this.store, this.day, this.event, this.prefs, {super.key});
  @override
  State<Editor> createState() => _Editor();
}

class _Editor extends State<Editor> {
  final values = <String, TextEditingController>{};
  late DateTime start, end;
  late bool all, readOnly;
  late String calendar, rule;
  late List<int> reminders;
  static const channel = MethodChannel('kalendae/device');
  Future<String> deviceZone() async {
    final zone = await channel.invokeMethod<String>('timeZone');
    if (zone == null || !tz.timeZoneDatabase.locations.containsKey(zone)) {
      return '';
    }
    return zone;
  }

  Map<String, String> get rules => {
    '': strings(context).msgDoesNotRepeat,
    'FREQ=DAILY': strings(context).msgDaily,
    'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR': strings(context).msgEveryWeekday,
    'FREQ=WEEKLY': strings(context).msgWeekly,
    'FREQ=WEEKLY;INTERVAL=2': strings(context).msgEveryTwoWeeks,
    'FREQ=MONTHLY': strings(context).msgMonthly,
    'FREQ=YEARLY': strings(context).msgYearly,
    'custom': strings(context).msgCustomRule,
  };
  String error = '';
  late bool existing;
  DateTime? boundary;
  @override
  void initState() {
    super.initState();
    final e = widget.event;
    existing = e != null;
    final calendars = widget.store.calendars;
    final c = e != null
        ? calendars.firstWhere((x) => x['id'] == e['calendarId'])
        : calendars.firstWhere(
            (x) => x['role'] != 'viewer' && x['id'] == widget.prefs.calendar,
            orElse: () => calendars.firstWhere((x) => x['role'] != 'viewer'),
          );
    calendar = c['id'];
    readOnly = c['role'] == 'viewer';
    for (final k in ['title', 'location', 'notes', 'url', 'rule']) {
      values[k] = TextEditingController(text: e?[k] ?? '');
    }
    rule = values['rule']!.text;
    reminders = List<int>.from(
      e == null ? widget.prefs.reminders : (e['reminders'] ?? []),
    );
    final d = widget.day;
    start = e == null
        ? DateTime(d.year, d.month, d.day, widget.prefs.hour)
        : DateTime.parse(e['start']);
    end = e == null
        ? start.add(Duration(minutes: widget.prefs.minutes))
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
        throw FormatException(strings(context).msgCheckTitleAndDates);
      }
      fields['start'] = all
          ? iso(start)
          : start.toIso8601String().substring(0, 19);
      fields['end'] = all ? iso(end) : end.toIso8601String().substring(0, 19);
      fields['zone'] = all
          ? ''
          : widget.event != null && widget.event!['start'].length != 10
          ? widget.event!['zone']
          : await deviceZone();
      if (!mounted) return;
      if (rule != 'custom' && rules.containsKey(rule)) {
        fields['rule'] = rule;
      } else if (fields['rule'].isEmpty) {
        throw FormatException(strings(context).msgEnterARepeatRule);
      }
      if (fields['rule'] != '') {
        RecurrenceRule.fromString("RRULE:${fields['rule']}");
      }
      if (reminders.any((n) => n < 0 || n > 525600) || reminders.length > 8) {
        throw FormatException(strings(context).invalidReminder);
      }
      fields['reminders'] = reminders;
      if (!existing ||
          boundary != null ||
          [
            'start',
            'end',
            'zone',
            'rule',
          ].any((k) => fields[k] != widget.event?[k])) {
        final matches = overlaps(
          {if (existing) ...widget.event!, ...fields},
          widget.store.events,
          boundary ?? (existing ? widget.day : start),
        );
        if (matches.isNotEmpty) {
          final l = strings(context);
          final format = MaterialLocalizations.of(context);
          final proceed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              scrollable: true,
              title: Text('${l.overlapTitle} · ${matches.length}'),
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final match in matches.take(5))
                    Text(
                      '${format.formatMediumDate(match.at)} · ${format.formatTimeOfDay(TimeOfDay.fromDateTime(match.at))} · ${match.title}',
                    ),
                  if (fields['rule'] != '') Text(l.overlapYear),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(l.msgCancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(l.saveAnyway),
                ),
              ],
            ),
          );
          if (proceed != true || !mounted) return;
        }
      }
      if (reminders.isNotEmpty) await Reminders.permission();
      if (existing) {
        fields.removeWhere(
          (k, v) => v.toString() == widget.event?[k].toString(),
        );
      }
      if (existing &&
          (boundary != null || calendar != widget.event!['calendarId'])) {
        await widget.store.revise(
          widget.event!,
          fields,
          futureFrom: boundary == null ? null : iso(boundary!),
          moveTo: calendar == widget.event!['calendarId'] ? null : calendar,
        );
      } else {
        await widget.store.change(
          existing ? 'update' : 'create',
          existing ? widget.event! : {'calendarId': calendar},
          fields,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = failureLabel(context, e));
    }
  }

  Widget field(String k, String label) => TextField(
    controller: values[k],
    readOnly: readOnly,
    maxLines: k == 'notes' ? 3 : 1,
    style: k == 'title' ? Theme.of(context).textTheme.titleLarge : null,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(switch (k) {
        'location' => LucideIcons.mapPin,
        'notes' => LucideIcons.alignLeft,
        'url' => LucideIcons.link,
        'rule' => LucideIcons.repeat2,
        _ => LucideIcons.type,
      }),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        icon: const Icon(LucideIcons.arrowLeft),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        existing ? strings(context).msgEvent : strings(context).msgNewEvent,
      ),
      actions: [
        if (!readOnly)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: save,
              child: Text(strings(context).msgSave),
            ),
          ),
      ],
    ),
    body: SafeArea(
      top: false,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(20),
        children: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: values['title']!,
            builder: (_, value, _) {
              final image = eventArt(value.text);
              if (image == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: AspectRatio(
                  aspectRatio: 10 / 3,
                  child: EventArt(image, banner: true),
                ),
              );
            },
          ),
          if (error.isNotEmpty)
            Text(error, style: const TextStyle(color: Colors.red)),
          field('title', strings(context).msgTitle),
          const SizedBox(height: 8),
          DropdownButton<String>(
            value: calendar,
            isExpanded: true,
            items: [
              for (final c in widget.store.calendars)
                if (c['role'] != 'viewer' || c['id'] == calendar)
                  DropdownMenuItem(
                    value: c['id'],
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 6,
                          backgroundColor: calendarColor(c),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            c['name'],
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
            onChanged: readOnly || boundary != null
                ? null
                : (v) => setState(() => calendar = v!),
          ),
          SwitchListTile(
            title: Text(strings(context).msgAllDay),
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
                      start = DateTime(
                        start.year,
                        start.month,
                        start.day,
                        widget.prefs.hour,
                      );
                      end = start.add(Duration(minutes: widget.prefs.minutes));
                    }
                  }),
          ),
          for (final first in [true, false])
            ListTile(
              leading: Icon(
                first ? LucideIcons.clock : LucideIcons.calendarCheck,
              ),
              title: Text(
                first
                    ? strings(context).msgStart
                    : all
                    ? strings(context).msgEndExclusive
                    : strings(context).msgEnd,
              ),
              subtitle: Text(
                (first ? start : end).toString().substring(0, all ? 10 : 16),
              ),
              onTap: readOnly ? null : () => pick(first),
            ),
          DropdownButtonFormField<String>(
            decoration: InputDecoration(labelText: strings(context).msgRepeat),
            initialValue: rules.containsKey(rule) ? rule : 'custom',
            isExpanded: true,
            items: [
              for (final entry in rules.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: readOnly
                ? null
                : (v) => setState(() {
                    if (v == 'custom' && rules.containsKey(rule)) {
                      values['rule']!.clear();
                    }
                    rule = v!;
                  }),
          ),
          AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: Palette.motionShort),

            child: rule == 'custom' || !rules.containsKey(rule)
                ? Column(
                    children: [
                      if (!readOnly) RuleBuilder(values['rule']!),
                      field('rule', strings(context).msgICalendarRule),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
          if (existing &&
              calendar == widget.event!['calendarId'] &&
              !readOnly &&
              (widget.event?['rule'] ?? '') != '')
            SwitchListTile(
              title: Text(strings(context).msgThisAndFutureOccurrences),
              subtitle: Text(
                boundary == null
                    ? strings(context).msgSelectALaterOccurrence
                    : iso(boundary!),
              ),
              value: boundary != null,
              onChanged: (enabled) async {
                final d = enabled
                    ? await showDatePicker(
                        context: context,
                        initialDate: widget.day,
                        firstDate: DateTime(1800),
                        lastDate: DateTime(2400),
                      )
                    : null;
                if (mounted) setState(() => boundary = d);
              },
            ),
          if (existing &&
              boundary == null &&
              (widget.event?['rule'] ?? '') != '')
            Text(strings(context).msgChangesApplyToTheEntireSeries),
          const SizedBox(height: Palette.spaceLg),
          ReminderList(
            reminders,
            readOnly ? null : (v) => setState(() => reminders = v),
          ),
          field('location', strings(context).msgLocation),
          field('notes', strings(context).msgNotes),
          field('url', 'URL'),
          if (existing && !readOnly)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                TextButton(
                  onPressed: () => setState(() => existing = false),
                  child: Text(strings(context).msgDuplicate),
                ),
                TextButton(
                  onPressed: () async {
                    await widget.store.change('delete', widget.event!);
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: Text(strings(context).msgMoveToTrash),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}
