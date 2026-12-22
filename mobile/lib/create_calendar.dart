import 'package:material_ui/material_ui.dart';
import 'ui.dart';
import 'widgets/choices.dart';
import 'store.dart';

class CreateCalendar extends StatefulWidget {
  const CreateCalendar(this.store, {super.key});
  final CalendarStore store;

  @override
  State<CreateCalendar> createState() => _CreateCalendarState();
}

class _CreateCalendarState extends State<CreateCalendar> {
  String name = '', color = '#3F51B5';
  bool busy = false, failed = false;

  Future<void> save() async {
    if (busy || name.trim().isEmpty) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      await widget.store.createCalendar(name, color);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        busy = false;
        failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    String txt(String en, String de) => tr(context, en, de);
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(txt('Add calendar', 'Kalender hinzufügen')),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              autofocus: true,
              enabled: !busy,
              maxLength: 100,
              decoration: InputDecoration(
                labelText: txt('Calendar name', 'Kalendername'),
              ),
              onChanged: (v) => setState(() => name = v),
              onSubmitted: (_) => save(),
            ),
            Text(txt('Color', 'Farbe')),
            ColorChoices(color, busy ? null : (v) => setState(() => color = v)),
            if (failed)
              Text(
                txt(
                  'Could not confirm creation. Check your connection and calendars.',
                  'Erstellung nicht bestätigt. Prüfe Verbindung und Kalender.',
                ),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: Text(txt('Cancel', 'Abbrechen')),
          ),
          FilledButton(
            onPressed: busy || name.trim().isEmpty ? null : save,
            child: busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(txt('Create', 'Erstellen')),
          ),
        ],
      ),
    );
  }
}
