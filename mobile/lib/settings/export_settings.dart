import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../store.dart';
import '../ui.dart';

class ExportSettings extends StatefulWidget {
  const ExportSettings({super.key, required this.store});
  final CalendarStore store;

  @override
  State<ExportSettings> createState() => _ExportSettingsState();
}

class _ExportSettingsState extends State<ExportSettings> {
  bool saving = false;
  Future<void> saveFile(Json calendar) async {
    setState(() => saving = true);
    try {
      final result = await widget.store.request(
        'export?id=${Uri.encodeQueryComponent(calendar['id'])}',
      );
      if (!mounted) return;
      if (!(result.headers['content-type'] ?? '').startsWith('text/calendar')) {
        throw const FormatException();
      }
      final name = calendar['name'].toString().replaceAll(
        RegExp(r'[^a-zA-Z0-9 _.-]'),
        '_',
      );
      final saved = await const MethodChannel('kalendae/device')
          .invokeMethod<bool>('export', {
            'bytes': result.bodyBytes,
            'name': '$name.ics',
          });
      if (mounted && saved == true) {
        message('Calendar saved', 'Kalender gespeichert');
      }
    } catch (_) {
      if (mounted) {
        message(
          'Export failed. Check your connection.',
          'Export fehlgeschlagen. Verbindung prüfen.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void message(String en, String de) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(tr(context, en, de))));

  @override
  Widget build(BuildContext context) {
    String t(String en, String de) => tr(context, en, de);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t(
            'Save the last synced version as an iCalendar file.',
            'Letzten synchronisierten Stand als iCalendar-Datei speichern.',
          ),
        ),
        if (saving) const LinearProgressIndicator(),
        for (final c in widget.store.calendars)
          ListTile(
            contentPadding: EdgeInsets.zero,
            enabled: !saving,
            title: Text(c['name']),
            subtitle: const Text('.ics'),
            trailing: const Icon(LucideIcons.download),
            onTap: () => saveFile(c),
          ),
      ],
    );
  }
}
