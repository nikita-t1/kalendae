import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../dates.dart';
import '../editor.dart';
import '../preferences.dart';
import '../store.dart';
import '../ui.dart';
import 'day_agenda.dart';
import 'event_list.dart';
import 'month_grid.dart';
import 'planner_drawer.dart';
import 'planner_model.dart';

class Planner extends StatefulWidget {
  final CalendarStore store;
  final Preferences prefs;
  final VoidCallback update;
  const Planner(this.store, this.prefs, this.update, {super.key});
  @override
  State<Planner> createState() => _Planner();
}

class _Planner extends State<Planner> with SingleTickerProviderStateMixin {
  CalendarStore get store => widget.store;
  DateTime selected = date(DateTime.now());
  final hidden = <String>{};
  bool compact = false;
  // 0 shows the month, 1 leaves the selected week above the agenda.
  late final collapse = AnimationController(vsync: this);
  bool draggingAgenda = false;

  void settleAgenda(bool toWeek) {
    draggingAgenda = false;
    setState(() => compact = toWeek);
    final target = toWeek ? 1.0 : 0.0;
    if (motion == Duration.zero) {
      collapse.value = target;
    } else {
      collapse.animateTo(target, duration: motion, curve: Curves.easeOutCubic);
    }
  }

  String txt(String en, String de) => tr(context, en, de);
  DateFormat fmt(String pattern) =>
      DateFormat(pattern, Localizations.localeOf(context).languageCode);
  static const centerPage = 100000;
  final months = PageController(initialPage: centerPage, keepPage: false);
  final days = PageController(initialPage: centerPage, keepPage: false);
  int monthPage = centerPage, dayPage = centerPage;

  @override
  void dispose() {
    collapse.dispose();
    months.dispose();
    days.dispose();
    super.dispose();
  }

  DateTime period(int n) {
    if (compact) return date(selected, 7 * n);
    final last = DateTime(selected.year, selected.month + n + 1, 0);
    return DateTime(last.year, last.month, selected.day.clamp(1, last.day));
  }

  Duration get motion => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 260);

  void move(int delta) {
    final target = dayPage + delta;
    if (motion == Duration.zero) {
      days.jumpToPage(target);
    } else {
      days.animateToPage(target, duration: motion, curve: Curves.easeOutCubic);
    }
  }

  void edit([Json? event, DateTime? d]) {
    if (event == null && !store.calendars.any((c) => c['role'] != 'viewer')) {
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Editor(store, d ?? selected, event, widget.prefs),
      ),
    );
  }

  void setVisible(String id, bool visible) {
    setState(() {
      if (visible) {
        hidden.remove(id);
      } else {
        hidden.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final model = PlannerModel(store, widget.prefs, hidden);
    void list(bool trash) =>
        showEventList(context, model, trash: trash, edit: edit);
    final weeks = model.rows(selected);
    final rowHeight = ((MediaQuery.sizeOf(context).height - 350) / weeks).clamp(
      35.0,
      56.0,
    );
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: indigo,
      drawer: PlannerDrawer(
        store: store,
        prefs: widget.prefs,
        update: widget.update,
        onShowList: list,
        hidden: hidden,
        onVisibility: setVisible,
        motion: motion,
      ),
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(LucideIcons.menu),
            tooltip: MaterialLocalizations.of(ctx).openAppDrawerTooltip,
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        backgroundColor: indigo,
        foregroundColor: Colors.white,
        title: AnimatedSwitcher(
          duration: motion,
          child: Text(
            fmt('MMMM yyyy').format(selected),
            key: ValueKey((selected.year, selected.month)),
          ),
        ),
        actions: [
          if (store.pending > 0 || store.status.isNotEmpty)
            IconButton(
              icon: const Icon(LucideIcons.cloudUpload),
              onPressed: store.sync,
              tooltip: store.status.isEmpty
                  ? txt('Pending sync', 'Ausstehend')
                  : store.status,
            ),
          IconButton(
            icon: const Icon(LucideIcons.calendarCheck),
            onPressed: () => setState(() => selected = date(DateTime.now())),
            tooltip: txt('Today', 'Heute'),
          ),
          IconButton(
            icon: const Icon(LucideIcons.search),
            onPressed: () => list(false),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            TweenAnimationBuilder<double>(
              duration: motion,
              curve: Curves.easeOutCubic,
              tween: Tween(end: rowHeight * (weeks - 1)),
              builder: (_, travel, child) => AnimatedBuilder(
                animation: collapse,
                builder: (_, grid) => SizedBox(
                  height:
                      rowHeight +
                      travel * (1 - collapse.value) +
                      28 +
                      MediaQuery.textScalerOf(context).scale(12) * 1.5,
                  child: grid,
                ),
                child: child,
              ),
              child: PageView.builder(
                controller: months,
                onPageChanged: (page) => setState(() {
                  selected = period(page - monthPage);
                  monthPage = page;
                }),
                itemBuilder: (_, page) => MonthGrid(
                  model: model,
                  focus: period(page - monthPage),
                  collapse: collapse,
                  motion: motion,
                  rowHeight: rowHeight,
                  onSelect: (d) => setState(() => selected = d),
                  onCreate: (d) => edit(null, d),
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragStart: (_) {
                  draggingAgenda = true;
                  collapse.stop();
                },
                onVerticalDragUpdate: (d) {
                  final travel = rowHeight * (weeks - 1);
                  collapse.value -= d.delta.dy / travel;
                },
                onVerticalDragEnd: (d) {
                  final velocity = d.primaryVelocity ?? 0;
                  settleAgenda(
                    velocity.abs() > 350 ? velocity < 0 : collapse.value >= 0.5,
                  );
                },
                onVerticalDragCancel: () {
                  if (draggingAgenda) settleAgenda(compact);
                },
                child: Material(
                  color: theme.scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      Semantics(
                        button: true,
                        label: compact
                            ? txt('Show month', 'Monat anzeigen')
                            : txt('Show week', 'Woche anzeigen'),
                        child: GestureDetector(
                          key: const ValueKey('agenda-handle'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => settleAgenda(!compact),
                          child: SizedBox(
                            width: double.infinity,
                            height: 32,
                            child: Center(
                              child: AnimatedBuilder(
                                animation: collapse,
                                builder: (_, child) => SizedBox(
                                  width: 40 + 16 * collapse.value,
                                  height: 4,
                                  child: child,
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    color: theme.colorScheme.outlineVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: PageView.builder(
                          controller: days,
                          onPageChanged: (page) => setState(() {
                            selected = date(selected, page - dayPage);
                            dayPage = page;
                          }),
                          itemBuilder: (_, page) => DayAgenda(
                            model: model,
                            focus: date(selected, page - dayPage),
                            move: move,
                            edit: edit,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: txt('New event', 'Neuer Termin'),
        backgroundColor: orange,
        elevation: 1,
        foregroundColor: Colors.black,
        onPressed: () => edit(),
        child: const Icon(LucideIcons.plus),
      ),
    );
  }
}
