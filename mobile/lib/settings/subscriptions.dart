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
  bool holidays = false;
  String country = 'DE', region = '';
  final form = GlobalKey<FormState>();
  Future<void> add() async {
    await widget.store.api.subscribe({
      'type': holidays ? 'holidays' : 'ics',
      'name': name.trim(),
      if (holidays) ...{
        'country': country.trim().toUpperCase(),
        'region': region.trim().toUpperCase(),
        'lang': t('en', 'de'),
      } else
        'url': url.trim(),
    });
    form.currentState?.reset();
    name = url = region = '';
    country = 'DE';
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
          SwitchListTile(
            value: holidays,
            title: Text(t('Public holidays', 'Feiertage')),
            onChanged: busy
                ? null
                : (v) => setState(() {
                    holidays = v;
                    url = region = '';
                    country = 'DE';
                  }),
          ),
          if (holidays) ...[
            TextFormField(
              key: const ValueKey('country'),
              enabled: !busy,
              initialValue: 'DE',
              maxLength: 2,
              decoration: InputDecoration(
                labelText: t('Country code', 'Ländercode'),
              ),
              onChanged: (v) => country = v,
            ),
            TextFormField(
              enabled: !busy,
              maxLength: 8,
              decoration: InputDecoration(
                labelText: t(
                  'Region (optional, e.g. BE)',
                  'Region (optional, z. B. BE)',
                ),
              ),
              onChanged: (v) => region = v,
            ),
          ] else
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
