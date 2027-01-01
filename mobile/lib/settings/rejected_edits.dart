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
      final last = DateTime.tryParse(store.data?['lastSync'] ?? '')?.toLocal();
      final format = MaterialLocalizations.of(context);
      return Column(
        children: [
          ListTile(
            title: Text(l.syncLast),
            subtitle: Text(
              last == null
                  ? '—'
                  : '${format.formatMediumDate(last)} · ${format.formatTimeOfDay(TimeOfDay.fromDateTime(last))}',
            ),
          ),
          Text('${l.syncWaiting} · ${store.pending - store.rejected.length}'),
          if (store.status.isNotEmpty && store.status != 'Review unsent edits')
            Text(syncLabel(context, store.status)),
          OutlinedButton(
            onPressed: store.syncing ? null : store.sync,
            child: Text(store.syncing ? l.syncActive : l.syncRetry),
          ),
          if (store.rejected.isNotEmpty)
            Text('${l.syncReview} · ${store.rejected.length}'),
          for (final job in store.rejected)
            ExpansionTile(
              title: Text(
                "${switch (job.operation['kind']) {
                  'create' => l.operationCreate,
                  'update' => l.operationUpdate,
                  'delete' => l.operationDelete,
                  'restore' => l.operationRestore,
                  _ => l.syncLost,
                }} · ${job.operation['_error']} · #${job.sequence}",
              ),
              children: [
                if (job.operation['_removed'] != true) ...[
                  Text(
                    job.operation['_error'] == 424 ? l.syncBlocked : l.syncFix,
                  ),
                  SelectableText(
                    const JsonEncoder.withIndent(
                      '  ',
                    ).convert(job.operation['changes'] ?? job.operation),
                  ),
                  if (job.operation['_error'] != 424)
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
