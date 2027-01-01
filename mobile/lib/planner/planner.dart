import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../dates.dart';
import '../events/editor.dart';
import '../preferences.dart';
import '../store.dart';
import '../ui.dart';
import 'day_agenda.dart';
import 'event_list.dart';
import 'month_grid.dart';
import 'period_pager.dart';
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

class _Planner extends State<Planner> with TickerProviderStateMixin {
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

  DateFormat fmt(String pattern) =>
      DateFormat(pattern, Localizations.localeOf(context).languageCode);
  static const centerPage = 100000;
  final days = PageController(initialPage: centerPage, keepPage: false);
  int dayPage = centerPage;
  // Keep the intended day when paging through a shorter month or reversing a drag.
  late int preferredDay = selected.day;
  late final agendaEntrance = AnimationController(vsync: this, value: 1);
  late final agendaMotion = agendaEntrance.drive(
    CurveTween(curve: Curves.easeOutCubic),
  );

  void selectDate(DateTime day) {
    setState(() {
      selected = day;
      preferredDay = day.day;
    });
  }

  void stepPeriod(int delta) {
    setState(() {
      selected = period(delta);
      if (compact) preferredDay = selected.day;
    });
    if (motion == Duration.zero) {
      agendaEntrance.value = 1;
    } else {
      agendaEntrance
        ..duration = motion
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    agendaEntrance.dispose();
    collapse.dispose();
    days.dispose();
    super.dispose();
  }

  DateTime period(int n) {
    if (compact) return date(selected, 7 * n);
    final last = DateTime(selected.year, selected.month + n + 1, 0);
    return DateTime(last.year, last.month, preferredDay.clamp(1, last.day));
  }

  Duration get motion => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: Palette.motionPage);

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
    void list(bool trash) => showEventList(
      context,
      model,
      year: selected.year,
      trash: trash,
      edit: edit,
    );
    const weeks = PlannerModel.weeks;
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
                  ? strings(context).msgPendingSync
                  : store.status,
            ),
          IconButton(
            icon: const Icon(LucideIcons.calendarCheck),
            onPressed: () => selectDate(date(DateTime.now())),
            tooltip: strings(context).msgToday,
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
            WeekdayHeader(model),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 14),
              child: AnimatedBuilder(
                animation: collapse,
                builder: (_, grid) => SizedBox(
                  height: rowHeight * (1 + (weeks - 1) * (1 - collapse.value)),
                  child: grid,
                ),
                child: PeriodPager(
                  axis: Axis.horizontal,
                  onStep: stepPeriod,
                  builder: (across) {
                    Widget grid(int offset) => MonthGrid(
                      model: model,
                      focus: period(offset),
                      motion: motion,
                      rowHeight: rowHeight,
                      onSelect: selectDate,
                      onCreate: (d) => edit(null, d),
                    );
                    if (compact) return grid(across);
                    return PeriodPager(
                      axis: Axis.vertical,
                      onStep: stepPeriod,
                      builder: (vertical) => grid(across + vertical),
                    );
                  },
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
                  child: PageView.builder(
                    controller: days,
                    onPageChanged: (page) => setState(() {
                      selected = date(selected, page - dayPage);
                      preferredDay = selected.day;
                      dayPage = page;
                    }),
                    itemBuilder: (_, page) => Column(
                      children: [
                        Semantics(
                          button: true,
                          label: compact
                              ? strings(context).msgShowMonth
                              : strings(context).msgShowWeek,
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
                          child: FadeTransition(
                            opacity: agendaMotion.drive(
                              Tween(begin: .35, end: 1.0),
                            ),
                            child: SlideTransition(
                              position: agendaMotion.drive(
                                Tween(
                                  begin: const Offset(0, .035),
                                  end: Offset.zero,
                                ),
                              ),
                              child: DayAgenda(
                                model: model,
                                focus: date(selected, page - dayPage),
                                move: move,
                                edit: edit,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: strings(context).msgNewEvent,
        backgroundColor: orange,
        elevation: Palette.elevationLow,
        foregroundColor: Colors.black,
        onPressed: () => edit(),
        child: const Icon(LucideIcons.plus),
      ),
    );
  }
}
