import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../dates.dart';
import '../ui.dart';
import 'planner_model.dart';

Widget _weekLabel(String text) => SizedBox(
  width: 24,
  child: Center(
    child: Text(
      text,
      style: const TextStyle(color: Colors.white70, fontSize: 11),
    ),
  ),
);

class WeekdayHeader extends StatelessWidget {
  const WeekdayHeader(this.model, {super.key});
  final PlannerModel model;
  @override
  Widget build(BuildContext context) {
    DateFormat fmt(String pattern) =>
        DateFormat(pattern, Localizations.localeOf(context).languageCode);

    final monday = DateTime(2024, 1, 1);
    final start = date(monday, -model.offset(monday));
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      child: Row(
        children: [
          if (model.prefs.weekNumbers) _weekLabel(strings(context).msgWk),
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Center(
                child: Text(
                  fmt('E').format(date(start, i)).toUpperCase(),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.model,
    required this.focus,
    required this.motion,
    required this.rowHeight,
    required this.onSelect,
    required this.onCreate,
  });
  final PlannerModel model;
  final DateTime focus;
  final Duration motion;
  final double rowHeight;
  final ValueChanged<DateTime> onSelect;
  final ValueChanged<DateTime> onCreate;

  @override
  Widget build(BuildContext context) {
    final base = DateTime(focus.year, focus.month);
    final selectedRow = (model.offset(base) + focus.day - 1) ~/ 7;
    final start = date(base, -model.offset(base));
    const weeks = PlannerModel.weeks;
    final appointments = model.inRange(start, weeks * 7);

    // The pager clips each month separately. During collapse, only the
    // selected week remains visible inside the changing viewport.
    return ClipRect(
      child: OverflowBox(
        alignment: Alignment(0, 2 * selectedRow / (weeks - 1) - 1),
        minHeight: rowHeight * weeks,
        maxHeight: rowHeight * weeks,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var w = 0; w < weeks; w++)
              Row(
                children: [
                  if (model.prefs.weekNumbers)
                    _weekLabel(weekOfRow(date(start, w * 7)).toString()),
                  ...List.generate(7, (i) {
                    final day = date(start, w * 7 + i);
                    return Expanded(
                      child: _DayCell(
                        day: day,
                        focus: focus,
                        rowHeight: rowHeight,
                        motion: motion,
                        onTap: () => onSelect(day),
                        onLongPress: () => onCreate(day),
                        markers: [
                          if (model.prefs.dots)
                            for (final a
                                in appointments.where((x) => x.on(day)).take(3))
                              calendarColor(model.calendar(a.event)),
                        ],
                      ),
                    );
                  }),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.focus,
    required this.rowHeight,
    required this.motion,
    required this.onTap,
    required this.onLongPress,
    required this.markers,
  });
  final DateTime day;
  final DateTime focus;
  final double rowHeight;
  final Duration motion;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final List<Color> markers;

  @override
  Widget build(BuildContext context) {
    final chosen = day == focus;
    return Semantics(
      selected: chosen,
      label: iso(day),
      button: true,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox(
          height: rowHeight,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: motion,
                width: 29,
                height: 29,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: chosen ? Colors.white : Colors.transparent,
                  border: day == date(DateTime.now()) && !chosen
                      ? Border.all(color: orange)
                      : null,
                ),
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    color: chosen
                        ? indigo
                        : day.month == focus.month
                        ? Colors.white
                        : Colors.white54,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              SizedBox(
                height: 6,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final color in markers)
                      Container(
                        width: 5,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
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
}
