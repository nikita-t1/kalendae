import 'package:material_ui/material_ui.dart';
import '../ui.dart';
import 'overlaps.dart';

Future<bool> confirmOverlap(
  BuildContext context,
  List<Conflict> matches, {
  required bool recurring,
}) async {
  final l = strings(context);
  final format = MaterialLocalizations.of(context);
  final proceed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text('${l.overlapTitle} · ${matches.length}'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final match in matches.take(5))
            Text(
              '${format.formatMediumDate(match.at)} · ${format.formatTimeOfDay(TimeOfDay.fromDateTime(match.at))} · ${match.title}',
            ),
          if (recurring) Text(l.overlapYear),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l.msgCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l.saveAnyway),
        ),
      ],
    ),
  );
  return proceed == true;
}
