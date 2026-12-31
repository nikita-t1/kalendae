import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../store.dart';
import '../ui.dart';

class RejectedEdits extends StatelessWidget {
  const RejectedEdits(this.store, {super.key});
  final CalendarStore store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final l = strings(context);
      return Column(
        children: [
          if (store.rejected.isNotEmpty) Text(l.syncReview),
          for (final job in store.rejected)
            ExpansionTile(
              title: Text(
                "${job.operation['kind'] ?? l.syncLost} · ${job.operation['_error']} · #${job.sequence}",
              ),
              children: [
                if (job.operation['_removed'] != true) ...[
                  SelectableText(
                    const JsonEncoder.withIndent(
                      '  ',
                    ).convert(job.operation['changes'] ?? job.operation),
                  ),
                  TextButton(
                    onPressed: store.syncing
                        ? null
                        : () => store.resolve(job, true),
                    child: Text(l.syncRetry),
                  ),
                ],
                TextButton(
                  onPressed: store.syncing
                      ? null
                      : () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(l.syncDiscard),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: Text(l.msgCancel),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: Text(l.syncDrop),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) await store.resolve(job, false);
                        },
                  child: Text(l.syncDrop),
                ),
              ],
            ),
        ],
      );
    },
  );
}
