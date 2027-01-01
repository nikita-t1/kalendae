import '../data/calendar_models.dart';
import '../ui.dart';
import 'package:material_ui/material_ui.dart';
import '../store.dart';
import 'server_action.dart';

String activityName(BuildContext context, String key) {
  final l = strings(context);
  return switch (key) {
    'signedIn' => l.signedIn,
    'signedOut' => l.signedOut,
    'loginFailed' => l.loginFailed,
    'passwordUpdated' => l.passwordUpdated,
    'credentialAdded' => l.credentialAdded,
    'accessEnded' => l.accessEnded,
    'othersEnded' => l.othersEnded,
    'feedAdded' => l.feedAdded,
    'accountDisabled' => l.accountDisabled,
    'accountEnabled' => l.accountEnabled,
    'deviceNamed' => l.deviceNamed,
    _ => key,
  };
}

class Session {
  final String label, kind, key;
  final DateTime expires;
  final DateTime? seen, created;
  Session(Json row)
    : seen = DateTime.tryParse(row['seen'] ?? '')?.toLocal(),
      created = DateTime.tryParse(row['created'] ?? '')?.toLocal(),
      label = row['label'],
      kind = row['kind'],
      key = row['key'],
      expires = DateTime.parse(row['expires']).toLocal();
}

class Sessions extends StatefulWidget {
  const Sessions(this.store, {super.key});
  final CalendarStore store;
  @override
  State<Sessions> createState() => _Sessions();
}

class _Sessions extends State<Sessions> with ServerAction {
  List<Session>? sessions;
  Session? current;
  List<Json> activity = [];
  Future<void> rename(Session session) async {
    final l = strings(context);
    var name = session.label;
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.sessionName),
        content: TextFormField(
          initialValue: name,
          onChanged: (v) => name = v,
          maxLength: 80,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.msgCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, name.trim()),
            child: Text(l.msgSave),
          ),
        ],
      ),
    );
    if (value == null || value.isEmpty) return;
    await widget.store.api.renameSession(
      ApiRenameSessionRequest(key: session.key, label: value),
    );
    await load();
  }

  String stamp(DateTime? t) => t?.toString().split('.').first ?? '—';
  final label = TextEditingController();
  @override
  void dispose() {
    label.dispose();
    super.dispose();
  }

  Future<void> create() async {
    final result = await widget.store.api.createAppPassword(
      ApiCreateAppPasswordRequest(label: label.text.trim()),
    );
    if (!mounted) return;
    label.clear();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings(context).msgCopyNowShownOnce),
        content: SelectableText(result.token!),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(strings(context).msgDone),
          ),
        ],
      ),
    );
    await load();
  }

  @override
  void initState() {
    super.initState();
    run(load);
  }

  Future<void> load() async {
    final data = await widget.store.api.access();
    activity = data.activity.map((a) => a.toJson()).toList();
    current = data.current == null ? null : Session(data.current!.toJson());
    sessions = data.sessions
        .map((s) => s.toJson())
        .map(Session.new)
        .where((s) => s.expires.isAfter(DateTime.now()))
        .toList();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        enabled: !busy,
        maxLength: 80,
        controller: label,
        decoration: InputDecoration(
          labelText: strings(context).msgCalDAVAppName,
        ),
      ),
      FilledButton(
        onPressed: busy ? null : () => run(create),
        child: Text(strings(context).msgCreateAppPassword),
      ),
      TextButton(
        onPressed: busy ? null : () => run(load),
        child: Text(strings(context).msgRefresh),
      ),
      if (busy) const LinearProgressIndicator(),
      ExpansionTile(
        title: Text(strings(context).securityActivity),
        children: [
          for (final row in activity)
            ListTile(
              title: Text(activityName(context, row['action'])),
              subtitle: Text(
                "${stamp(DateTime.tryParse(row['at'])?.toLocal())} ${row['kind']}",
              ),
            ),
        ],
      ),
      if (sessions?.isEmpty == true) Text(strings(context).msgNoOtherSessions),
      TextButton(
        onPressed: busy
            ? null
            : () => run(() async {
                if (await confirm('${strings(context).sessionEnd}?')) {
                  await widget.store.api.endOtherSessions(
                    ApiEndOtherSessionsRequest(others: true),
                  );
                  await load();
                }
              }),
        child: Text(strings(context).sessionEnd),
      ),
      for (final session in [?current, ...?sessions])
        ExpansionTile(
          title: Text(session.label),
          subtitle: Text(
            session == current ? strings(context).sessionHere : session.kind,
          ),
          children: [
            Text(
              '${strings(context).sessionCreated} · ${stamp(session.created)}',
            ),
            Text('${strings(context).sessionSeen} · ${stamp(session.seen)}'),
            Text(
              '${strings(context).sessionExpires} · ${stamp(session.expires)}',
            ),
            TextButton(
              onPressed: busy ? null : () => run(() => rename(session)),
              child: Text(strings(context).sessionName),
            ),
            if (session != current)
              TextButton(
                onPressed: busy
                    ? null
                    : () => run(() async {
                        if (await confirm(
                          '${strings(context).msgRevoke} · ${session.label}?',
                        )) {
                          await widget.store.api.revoke(
                            ApiRevokeRequest(key: session.key),
                          );
                          await load();
                        }
                      }),
                child: Text(strings(context).msgRevoke),
              ),
          ],
        ),
    ],
  );
}
