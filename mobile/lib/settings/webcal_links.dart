import '../data/calendar_models.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../store.dart';
import '../ui.dart';
import 'server_action.dart';

class WebcalLinks extends StatefulWidget {
  final CalendarStore store;
  const WebcalLinks(this.store, {super.key});
  @override
  State<WebcalLinks> createState() => _WebcalLinks();
}

class _WebcalLinks extends State<WebcalLinks> with ServerAction {
  List<Json> feeds = [];
  @override
  void initState() {
    super.initState();
    run(load);
  }

  Future<void> load() async {
    final access = await widget.store.api.access();
    feeds = access.feeds.map((f) => f.toJson()).toList();
  }

  Future<void> publish(Json calendar) async {
    final result = await widget.store.api.createFeed(
      ApiCreateFeedRequest(calendarId: calendar['id']),
    );
    if (!mounted) return;
    final l = strings(context);
    final url = result.url;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(l.msgCopyNowShownOnce),
        content: SelectableText(url),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.msgDone),
          ),
          FilledButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: url));
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(l.linkCopy),
          ),
        ],
      ),
    );
    await load();
  }

  @override
  Widget build(BuildContext context) {
    final l = strings(context);
    return Column(
      children: [
        Text(l.linkWarn),
        TextButton(
          onPressed: busy ? null : () => run(load),
          child: Text(l.msgRefresh),
        ),
        if (busy) const LinearProgressIndicator(),
        for (final calendar in widget.store.calendars.where(
          (c) => c['role'] == 'owner',
        )) ...[
          const Divider(),
          Text(
            calendar['name'],
            style: Theme.of(context).textTheme.titleMedium,
          ),
          OutlinedButton(
            onPressed: busy ? null : () => run(() => publish(calendar)),
            child: Text(l.linkAdd),
          ),
          for (final feed in feeds.where((f) => f['cal'] == calendar['id']))
            ListTile(
              title: Text('#${feed['key'].substring(0, 8)}'),
              subtitle: Text(
                DateTime.parse(
                  feed['created'],
                ).toLocal().toString().split('.').first,
              ),
              trailing: TextButton(
                onPressed: busy
                    ? null
                    : () => run(() async {
                        if (await confirm(
                          '${l.msgRevoke} · ${calendar['name']}?',
                        )) {
                          await widget.store.api.revoke(
                            ApiRevokeRequest(key: feed['key']),
                          );
                          await load();
                        }
                      }),
                child: Text(l.msgRevoke),
              ),
            ),
        ],
      ],
    );
  }
}
