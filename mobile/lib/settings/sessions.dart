import 'package:material_ui/material_ui.dart';
import '../store.dart';
import 'server_action.dart';

class Session {
  final String label, kind, key;
  final DateTime expires;
  Session(Json row)
    : label = row['label'],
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
  final label = TextEditingController();
  @override
  void dispose() {
    label.dispose();
    super.dispose();
  }

  Future<void> create() async {
    final result = await widget.store.api.createAppPassword({
      'label': label.text.trim(),
    });
    if (!mounted) return;
    label.clear();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          t('Copy now. Shown once.', 'Jetzt kopieren. Nur einmal sichtbar.'),
        ),
        content: SelectableText(result['token']),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('Done', 'Fertig')),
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
    sessions = (data['sessions'] as List)
        .cast<Json>()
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
          labelText: t('CalDAV app name', 'CalDAV-App-Name'),
        ),
      ),
      FilledButton(
        onPressed: busy ? null : () => run(create),
        child: Text(t('Create app password', 'App-Passwort erstellen')),
      ),
      TextButton(
        onPressed: busy ? null : () => run(load),
        child: Text(t('Refresh', 'Aktualisieren')),
      ),
      if (busy) const LinearProgressIndicator(),
      if (sessions?.isEmpty == true)
        Text(t('No other sessions', 'Keine weiteren Sitzungen')),
      for (final session in sessions ?? <Session>[])
        ListTile(
          title: Text(session.label),
          subtitle: Text(
            '${session.kind} · ${t("Expires", "Gültig bis")} ${MaterialLocalizations.of(context).formatCompactDate(session.expires)}',
          ),
          trailing: TextButton(
            onPressed: busy
                ? null
                : () => run(() async {
                    if (await confirm(
                      '${t("Revoke", "Widerrufen")} · ${session.label}?',
                    )) {
                      await widget.store.api.revoke({'key': session.key});
                      await load();
                    }
                  }),
            child: Text(t('Revoke', 'Widerrufen')),
          ),
        ),
    ],
  );
}
