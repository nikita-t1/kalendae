import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../ui.dart';

class ReminderList extends StatelessWidget {
  final List<int> value;
  final ValueChanged<List<int>>? onChanged;
  const ReminderList(this.value, this.onChanged, {super.key});
  @override
  Widget build(BuildContext context) {
    final choices = <int>{0, 5, 10, 15, 30, 60, 120, 1440, ...value}.toList()
      ..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings(context).msgReminders,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final m in choices)
              FilterChip(
                label: Text(switch (m) {
                  0 => strings(context).msgAtStart,
                  60 => strings(context).msg1HourBefore,
                  120 => strings(context).msg2HoursBefore,
                  1440 => strings(context).msg1DayBefore,
                  _ => '$m ${strings(context).msgMinBefore}',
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
    final colors = {
      Palette.brand: 'Indigo',
      Palette.teal: strings(context).msgTeal,
      Palette.rust: 'Orange',
      Palette.pink: 'Pink',
      Palette.purple: strings(context).msgPurple,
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
