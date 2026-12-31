import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../dates.dart';
import '../ui.dart';
import 'planner_model.dart';

class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.model,
    required this.focus,
    required this.collapse,
    required this.motion,
    required this.rowHeight,
    required this.onSelect,
    required this.onCreate,
  });
  final PlannerModel model;
  final DateTime focus;
  final Animation<double> collapse;
  final Duration motion;
  final double rowHeight;
  final ValueChanged<DateTime> onSelect;
  final ValueChanged<DateTime> onCreate;

  @override
  Widget build(BuildContext context) {
    String txt(String en, String de) => tr(context, en, de);
    DateFormat fmt(String pattern) =>
        DateFormat(pattern, Localizations.localeOf(context).languageCode);
    Widget weekLabel(String text) => SizedBox(
      width: 24,
      child: Center(
        child: Text(
          text,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ),
    );
    final base = DateTime(focus.year, focus.month);
    final selectedRow = (model.offset(base) + focus.day - 1) ~/ 7;
    final start = date(base, -model.offset(base));
    const weeks = PlannerModel.weeks;
    final appointments = model.inRange(start, weeks * 7);
    return OverflowBox(
      alignment: Alignment.topCenter,
      minHeight: 0,
      maxHeight: double.infinity,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (model.prefs.weekNumbers) weekLabel(txt('Wk', 'KW')),
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Center(
                      child: Text(
                        fmt('E').format(date(start, i)).toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            // Collapse around the selected row while the weekday labels stay put.
            AnimatedBuilder(
              animation: collapse,
              builder: (_, child) => ClipRect(
                child: Align(
                  alignment: Alignment(0, 2 * selectedRow / (weeks - 1) - 1),
                  heightFactor: 1 - collapse.value * (weeks - 1) / weeks,
                  child: child,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var w = 0; w < weeks; w++)
                    Row(
                      children: [
                        if (model.prefs.weekNumbers)
                          weekLabel(weekOfRow(date(start, w * 7)).toString()),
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
                                      in appointments
                                          .where((x) => x.on(day))
                                          .take(3))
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
