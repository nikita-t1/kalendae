import 'package:material_ui/material_ui.dart';

/// Each axis owns its scroll position. The planner owns the selected date.
/// The builder receives offsets relative to the currently selected page.
class PeriodPager extends StatefulWidget {
  const PeriodPager({
    super.key,
    required this.axis,
    required this.onStep,
    required this.builder,
  });

  final Axis axis;
  final ValueChanged<int> onStep;
  final Widget Function(int offset) builder;

  @override
  State<PeriodPager> createState() => _PeriodPagerState();
}

class _PeriodPagerState extends State<PeriodPager> {
  static const origin = 100000;
  final controller = PageController(initialPage: origin, keepPage: false);
  int current = origin;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return PageView.builder(
      controller: controller,
      scrollDirection: widget.axis,
      onPageChanged: (page) {
        final step = page - current;
        current = page;
        widget.onStep(step);
      },
      itemBuilder: (_, page) {
        final grid = widget.builder(page - current);
        if (reduceMotion || widget.axis == Axis.horizontal) return grid;
        // Only transform the painted page during drags. Recurrence expansion
        // and the 42 day cells stay out of the per-frame animation builder.
        return AnimatedBuilder(
          animation: controller,
          child: RepaintBoundary(child: grid),
          builder: (_, child) {
            final position = controller.hasClients ? controller.page : null;
            final distance = ((position ?? current) - page).abs().clamp(
              0.0,
              1.0,
            );
            return Opacity(
              opacity: 1 - distance * .38,
              child: Transform.scale(scale: 1 - distance * .045, child: child),
            );
          },
        );
      },
    );
  }
}
