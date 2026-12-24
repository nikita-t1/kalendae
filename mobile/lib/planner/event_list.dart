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
  required ValueChanged<Json> edit,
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
              onChanged: (v) => update(() => term = v),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final e in model.search(term, trash: trash))
                    ListTile(
                      title: Text(e['title']),
                      subtitle: Text(e['start']),
                      trailing: trash
                          ? const Icon(LucideIcons.undo2)
                          : EventArt.thumbnail(e['title']),
                      enabled: !trash || model.calendar(e)['role'] != 'viewer',
                      onTap: () {
                        Navigator.pop(ctx);
                        if (trash) {
                          model.store.change('restore', e);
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
