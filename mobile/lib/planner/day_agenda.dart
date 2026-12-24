import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../dates.dart';
import '../store.dart';
import '../ui.dart';
import '../widgets/event_art.dart';
import 'planner_model.dart';

class DayAgenda extends StatelessWidget {
  const DayAgenda({
    super.key,
    required this.model,
    required this.focus,
    required this.move,
    required this.edit,
  });
  final PlannerModel model;
  final DateTime focus;
  final ValueChanged<int> move;
  final ValueChanged<Json> edit;

  @override
  Widget build(BuildContext context) {
    String txt(String en, String de) => tr(context, en, de);
    DateFormat fmt(String pattern) =>
        DateFormat(pattern, Localizations.localeOf(context).languageCode);
    final theme = Theme.of(context);
    final weather = model.prefs.days;
    final today = model.inRange(focus, 1);
    final selectedWeather = weather[iso(focus)];
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => move(-1),
              icon: const Icon(LucideIcons.chevronLeft),
            ),
            Expanded(
              child: Text(
                fmt(txt('EEEE, d MMMM', 'EEEE, d. MMMM')).format(focus),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
            IconButton(
              onPressed: () => move(1),
              icon: const Icon(LucideIcons.chevronRight),
            ),
          ],
        ),
        if (selectedWeather != null)
          Text(
            "${selectedWeather['icon']} ${selectedWeather['high']}° / ${selectedWeather['low']}°C · Open-Meteo",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
        Expanded(
          child: today.isEmpty
              ? Center(
                  child: Text(
                    txt(
                      'No events for this day',
                      'Keine Termine an diesem Tag',
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: today.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, indent: 16, endIndent: 16),
                  itemBuilder: (_, i) {
                    final a = today[i], e = a.event;
                    return ListTile(
                      onTap: () => edit(e),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 6,
                      ),
                      leading: SizedBox(
                        width: model.prefs.ampm ? 93 : 72,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                a.allDay
                                    ? txt('All day', 'Ganztägig')
                                    : fmt(
                                        model.prefs.ampm ? 'h:mm a' : 'HH:mm',
                                      ).format(a.start),
                              ),
                            ),
                            Container(
                              color: calendarColor(model.calendar(e)),
                              width: 4,
                              height: 32,
                            ),
                          ],
                        ),
                      ),
                      title: Text(e['title']),
                      trailing: EventArt.thumbnail(e['title']),
                      subtitle: e['pending'] == true
                          ? Row(
                              children: [
                                const Icon(LucideIcons.cloudUpload, size: 16),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    txt('Pending sync', 'Ausstehend'),
                                  ),
                                ),
                              ],
                            )
                          : null,
                    );
                  },
                ),
        ),
      ],
    );
  }
}
