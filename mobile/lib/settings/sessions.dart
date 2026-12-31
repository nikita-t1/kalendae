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
        .where((s) => s.kind != 'dav' && s.expires.isAfter(DateTime.now()))
        .toList();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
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
