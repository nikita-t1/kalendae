import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../calendars/create_calendar.dart';
import '../preferences.dart';
import '../settings/settings_page.dart';
import '../store.dart';
import '../ui.dart';

class PlannerDrawer extends StatelessWidget {
  const PlannerDrawer({
    super.key,
    required this.store,
    required this.prefs,
    required this.update,
    required this.onShowList,
    required this.hidden,
    required this.onVisibility,
    required this.motion,
  });
  final CalendarStore store;
  final Preferences prefs;
  final VoidCallback update;
  final ValueChanged<bool> onShowList;
  final Set<String> hidden;
  final void Function(String, bool) onVisibility;
  final Duration motion;

  @override
  Widget build(BuildContext context) {
    final user = store.data?['user'];
    final inbox = (store.data?['inbox'] as List? ?? []).cast<Json>();
    final theme = Theme.of(context);
    return NavigationDrawer(
      onDestinationSelected: (index) {
        Navigator.pop(context);
        if (index == 1 || index == 2) onShowList(index == 2);
        if (index == 3) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SettingsPage(store, prefs, update),
            ),
          );
        }
      },
      footer: store.deviceOnly
          ? SafeArea(
              child: ListTile(
                leading: const Icon(LucideIcons.smartphone),
                title: Text(strings(context).msgOnlyOnThisDevice),
              ),
            )
          : SafeArea(
              top: false,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 28),
                leading: Icon(
                  store.pending > 0 || store.status.isNotEmpty
                      ? LucideIcons.cloudUpload
                      : LucideIcons.cloudCheck,
                ),
                title: Text(
                  store.status.isNotEmpty
                      ? syncLabel(context, store.status)
                      : store.pending > 0
                      ? "${store.pending} ${strings(context).msgPending}"
                      : strings(context).msgAllSynced,
                ),
                subtitle: Text(strings(context).syncHelp),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          SettingsPage(store, prefs, update, panel: Panel.sync),
                    ),
                  );
                },
              ),
            ),
      header: Padding(
        padding: const EdgeInsets.fromLTRB(26, 24, 16, 20),
        child: Row(
          children: [
            const Image(
              image: appMark,
              width: 38,
              height: 38,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('kalendae', style: theme.textTheme.titleLarge),
                  if (user?['name'] != null)
                    Text(
                      (user['displayName'] as String? ?? '').isEmpty
                          ? user['name']
                          : user['displayName'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
            if (!store.deviceOnly)
              IconButton(
                tooltip: strings(context).msgSyncNow,
                onPressed: store.syncing ? null : store.sync,
                icon: AnimatedSwitcher(
                  duration: motion,
                  child: store.syncing
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(LucideIcons.refreshCw, size: 20),
                ),
              ),
          ],
        ),
      ),
      children: [
        NavigationDrawerDestination(
          icon: const Icon(LucideIcons.calendarDays),
          label: Text(strings(context).msgCalendar),
        ),
        NavigationDrawerDestination(
          icon: const Icon(LucideIcons.search),
          label: Text(strings(context).msgAgendaSearch),
        ),
        NavigationDrawerDestination(
          icon: const Icon(LucideIcons.trash2),
          label: Text(strings(context).msgTrash),
        ),
        if (inbox.isNotEmpty)
          ListTile(
            leading: const Icon(LucideIcons.bell),
            title: Text(
              "${strings(context).msgSharedChanges} · ${inbox.length}",
            ),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(strings(context).msgSharedChanges),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final n in inbox)
                          ListTile(
                            title: Text(
                              store.calendars.firstWhere(
                                (c) => c['id'] == n['cal'],
                              )['name'],
                            ),
                            subtitle: Text(
                              "${n['removed'] ? strings(context).msgDeleted : strings(context).msgUpdated} · ${n['at'].substring(0, 10)}",
                            ),
                          ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(strings(context).msgMarkAsRead),
                    ),
                  ],
                ),
              );
              if (ok == true && context.mounted) {
                try {
                  await store.dismissInbox(inbox.first['rev']);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(strings(context).requestOffline)),
                    );
                  }
                }
              }
            },
          ),
        const Divider(indent: 24, endIndent: 24),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 12, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  strings(context).msgMyCalendars,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              IconButton(
                tooltip: strings(context).msgAddCalendar,
                icon: const Icon(LucideIcons.plus),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => CreateCalendar(store),
                ),
              ),
            ],
          ),
        ),
        for (final c in store.calendars)
          CheckboxListTile(
            secondary: c['role'] == 'owner'
                ? IconButton(
                    icon: const Icon(LucideIcons.pencil),
                    tooltip: strings(context).msgEditCalendar,
                    onPressed: () => showDialog(
                      context: context,
                      builder: (_) => CreateCalendar(store, calendar: c),
                    ),
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(horizontal: 22),
            controlAffinity: ListTileControlAffinity.leading,
            checkboxShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
            value: !hidden.contains(c['id']),
            activeColor: calendarColor(c),
            onChanged: (v) => onVisibility(c['id'], v == true),
            title: Text(c['name']),
          ),
        const Divider(indent: 24, endIndent: 24),
        NavigationDrawerDestination(
          icon: const Icon(LucideIcons.settings),
          label: Text(strings(context).msgSettings),
        ),
        if (!store.deviceOnly)
          ListTile(
            title: Text(strings(context).msgSignOut),
            enabled: store.pending == 0 && !store.syncing,
            leading: const Icon(LucideIcons.logOut),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                await store.logout();
                prefs.setPlace(null);
              } catch (e) {
                if (context.mounted) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(failureLabel(context, e))),
                  );
                }
              }
            },
          ),
      ],
    );
  }
}
