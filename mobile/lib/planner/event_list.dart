import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../store.dart';
import '../ui.dart';
import '../widgets/event_art.dart';
import 'planner_model.dart';

void showEventList(
  BuildContext context,
  PlannerModel model, {
  required bool trash,
  required void Function(Json, DateTime) edit,
  required int year,
}) {
  String txt(String en, String de) => tr(context, en, de);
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
          MediaQuery.viewInsetsOf(cx).bottom + MediaQuery.paddingOf(cx).bottom,
        ),
        child: Column(
          children: [
            TextField(
              autofocus: false,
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
              onChanged: (v) => update(() => term = v),
            ),
            if (!trash) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(LucideIcons.chevronLeft),
                    onPressed: () => update(() => year--),
                  ),
                  Text('$year'),
                  IconButton(
                    icon: const Icon(LucideIcons.chevronRight),
                    onPressed: () => update(() => year++),
                  ),
                ],
              ),
              Expanded(
                child: Builder(
                  builder: (context) {
                    final rows = model.agenda(year, term);
                    if (rows.isEmpty) {
                      return Center(
                        child: Text(txt('No events', 'Keine Termine')),
                      );
                    }
                    final local = MaterialLocalizations.of(context);
                    return ListView.builder(
                      key: ValueKey((year, term)),
                      itemCount: rows.length,
                      itemBuilder: (context, index) {
                        final a = rows[index];
                        final day = local.formatMediumDate(a.start);
                        return ListTile(
                          title: Text(a.event['title']),
                          subtitle: Text(
                            a.allDay
                                ? day
                                : '$day · ${local.formatTimeOfDay(TimeOfDay.fromDateTime(a.start))}',
                          ),
                          trailing: EventArt.thumbnail(a.event['title']),
                          onTap: () {
                            Navigator.pop(ctx);
                            edit(a.event, a.start);
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ] else
              Expanded(
                child: ListView(
                  children: [
                    for (final e in model.search(term, trash: trash))
                      ListTile(
                        title: Text(e['title']),
                        subtitle: Text(e['start']),
                        trailing: const Icon(LucideIcons.undo2),
                        enabled:
                            !trash || model.calendar(e)['role'] != 'viewer',
                        onTap: () {
                          Navigator.pop(ctx);
                          model.store.change('restore', e);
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
