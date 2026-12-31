import 'package:material_ui/material_ui.dart';
import '../ui.dart';
import '../widgets/choices.dart';
import '../store.dart';

class CreateCalendar extends StatefulWidget {
  const CreateCalendar(this.store, {super.key, this.calendar});
  final Json? calendar;
  final CalendarStore store;

  @override
  State<CreateCalendar> createState() => _CreateCalendarState();
}

class _CreateCalendarState extends State<CreateCalendar> {
  late String name = widget.calendar?['name'] ?? '',
      color = widget.calendar?['color'] ?? Palette.brand;
  bool busy = false, failed = false;

  Future<void> save() async {
    if (busy || name.trim().isEmpty) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      if (widget.calendar == null) {
        await widget.store.createCalendar(name, color);
      } else {
        await widget.store.editCalendar(widget.calendar!['id'], name, color);
      }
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
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(
          widget.calendar != null
              ? strings(context).msgEditCalendar
              : strings(context).msgAddCalendar,
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              initialValue: name,
              autofocus: true,
              enabled: !busy,
              maxLength: 100,
              decoration: InputDecoration(
                labelText: strings(context).msgCalendarName,
              ),
              onChanged: (v) => setState(() => name = v),
              onFieldSubmitted: (_) => save(),
            ),
            Text(strings(context).msgColor),
            ColorChoices(color, busy ? null : (v) => setState(() => color = v)),
            if (failed)
              Text(
                strings(
                  context,
                ).msgCouldNotConfirmChangesCheckYourConnectionAnd,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: Text(strings(context).msgCancel),
          ),
          FilledButton(
            onPressed: busy || name.trim().isEmpty ? null : save,
            child: busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    widget.calendar != null
                        ? strings(context).msgSave
                        : strings(context).msgCreate,
                  ),
          ),
        ],
      ),
    );
  }
}
