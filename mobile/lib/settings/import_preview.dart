import 'package:material_ui/material_ui.dart';
import '../store.dart';
import '../ui.dart';

class ImportPreview extends StatefulWidget {
  final String calendar;
  final List<Json> items;
  final Set<String> existing;
  const ImportPreview(this.calendar, this.items, this.existing, {super.key});
  @override
  State<ImportPreview> createState() => _ImportPreview();
}

class _ImportPreview extends State<ImportPreview> {
  late final available = widget.items
      .where((e) => !widget.existing.contains(e['uid']))
      .toList();
  late final chosen = available.toSet();
  @override
  Widget build(BuildContext context) {
    final l = strings(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.reviewImport)),
      body: SafeArea(
        child: Column(
          children: [
            ListTile(
              title: Text(widget.calendar),
              subtitle: Text('${chosen.length} / ${widget.items.length}'),
              trailing: TextButton(
                onPressed: () => setState(() {
                  if (chosen.isEmpty) {
                    chosen.addAll(available);
                  } else {
                    chosen.clear();
                  }
                }),
                child: Text(chosen.isEmpty ? l.chooseAll : l.chooseNone),
              ),
            ),
            if (available.isEmpty) Text(l.importEmpty),
            Expanded(
              child: ListView.builder(
                itemCount: widget.items.length,
                itemBuilder: (context, index) {
                  final event = widget.items[index];
                  final data = event['data'] as Json;
                  final duplicate = widget.existing.contains(event['uid']);
                  return ExpansionTile(
                    key: PageStorageKey(event['uid']),
                    leading: Checkbox(
                      value: chosen.contains(event),
                      onChanged: duplicate
                          ? null
                          : (v) => setState(() {
                              if (v == true) {
                                chosen.add(event);
                              } else {
                                chosen.remove(event);
                              }
                            }),
                    ),
                    title: Text(data['title']),
                    subtitle: Text(
                      [
                        '${data['start']} – ${data['end']} ${data['zone']}',
                        if (duplicate) l.alreadyImported,
                      ].join('\n'),
                    ),
                    childrenPadding: const EdgeInsets.all(14),
                    children: [
                      for (final key in ['location', 'notes', 'url', 'rule'])
                        if ((data[key] ?? '') != '') SelectableText(data[key]),
                      Text(
                        '${l.msgReminders} · ${(data['reminders'] as List).join(", ")} min',
                      ),
                      Text(
                        '${l.exceptionsCount} · ${data['exceptions'].length}',
                      ),
                      ExpansionTile(
                        title: Text('UID · ${event['uid']}'),
                        children: [SelectableText(event['ics'])],
                      ),
                    ],
                  );
                },
              ),
            ),
            FilledButton(
              onPressed: chosen.isEmpty
                  ? null
                  : () => Navigator.pop(context, chosen.toList()),
              child: Text('${l.importTitle} · ${chosen.length}'),
            ),
          ],
        ),
      ),
    );
  }
}
