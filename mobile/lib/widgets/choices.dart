import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../ui.dart';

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
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final m in choices)
              FilterChip(
                label: Text(switch (m) {
                  0 => t('At start', 'Bei Beginn'),
                  60 => t('1 hour before', '1 Stunde vorher'),
                  120 => t('2 hours before', '2 Stunden vorher'),
                  1440 => t('1 day before', '1 Tag vorher'),
                  _ => '$m ${t("min before", "Min. vorher")}',
                }),
                selected: value.contains(m),
                onSelected:
                    onChanged == null ||
                        (value.length >= 8 && !value.contains(m))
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
        ),
      ],
    );
  }
}

class ColorChoices extends StatelessWidget {
  final String color;
  final ValueChanged<String>? onChanged;
  const ColorChoices(this.color, this.onChanged, {super.key});
  @override
  Widget build(BuildContext context) {
    String txt(String en, String de) => tr(context, en, de);
    final colors = {
      '#3F51B5': 'Indigo',
      '#008577': txt('Teal', 'Petrol'),
      '#C2410C': 'Orange',
      '#BE185D': 'Pink',
      '#7E22CE': txt('Purple', 'Violett'),
    };
    return Wrap(
      children: [
        for (final entry in colors.entries)
          Semantics(
            selected: color == entry.key,
            child: IconButton(
              tooltip: entry.value,
              onPressed: onChanged == null ? null : () => onChanged!(entry.key),
              icon: CircleAvatar(
                radius: 15,
                backgroundColor: calendarColor({'color': entry.key}),
                child: color == entry.key
                    ? const Icon(
                        LucideIcons.check,
                        size: 18,
                        color: Colors.white,
                      )
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}
