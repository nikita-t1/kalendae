import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../store.dart';
import 'server_action.dart';

class Subscriptions extends StatefulWidget {
  const Subscriptions(this.store, {super.key});
  final CalendarStore store;
  @override
  State<Subscriptions> createState() => _Subscriptions();
}

class _Subscriptions extends State<Subscriptions> with ServerAction {
  String name = '', url = '';
  final form = GlobalKey<FormState>();
  Future<void> add() async {
    await widget.store.api.subscribe({
      'type': 'ics',
      'name': name.trim(),
      'url': url.trim(),
    });
    form.currentState?.reset();
    name = url = '';
    await widget.store.sync();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return Form(
      key: form,
      child: Column(
        children: [
          TextFormField(
            enabled: !busy,
            maxLength: 100,
            decoration: InputDecoration(
              labelText: t('Calendar name', 'Kalendername'),
            ),
            onChanged: (v) => name = v,
          ),
          TextFormField(
            enabled: !busy,
            keyboardType: TextInputType.url,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: 'HTTPS · ICS'),
            onChanged: (v) => url = v,
          ),
          FilledButton(
            onPressed: busy ? null : () => run(add),
            child: Text(t('Subscribe', 'Abonnieren')),
          ),
          if (busy) const LinearProgressIndicator(),
          for (final c in store.calendars)
            if (c['source'] != null && c['owner'] == store.data?['user']?['id'])
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(c['name']),
                subtitle: Text(
                  c['failed'] == true
                      ? t('Refresh failed', 'Abruf fehlgeschlagen')
                      : c['source'],
                ),
                leading: IconButton(
                  tooltip: t('Refresh', 'Aktualisieren'),
                  icon: const Icon(LucideIcons.refreshCw),
                  onPressed: busy
                      ? null
                      : () => run(() async {
                          await store.api.refresh({'id': c['id']});
                          await store.sync();
                        }),
                ),
                trailing: IconButton(
                  tooltip: t('Unsubscribe', 'Abbestellen'),
                  icon: const Icon(LucideIcons.trash2),
                  onPressed: busy
                      ? null
                      : () => run(() async {
                          if (await confirm(
                            "${t('Remove subscription', 'Abonnement entfernen')} · ${c['name']}?",
                          )) {
                            await store.api.unsubscribe({'id': c['id']});
                            await store.sync();
                          }
                        }),
                ),
              ),
        ],
      ),
    );
  }
}
