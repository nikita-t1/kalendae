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
      final bytes = await widget.store.exportCalendar(calendar['id']);
      if (!mounted) return;
      final name = calendar['name'].toString().replaceAll(
        RegExp(r'[^a-zA-Z0-9 _.-]'),
        '_',
      );
      final saved = await const MethodChannel(
        'kalendae/device',
      ).invokeMethod<bool>('export', {'bytes': bytes, 'name': '$name.ics'});
      if (mounted && saved == true) {
        message(strings(context).msgCalendarSaved);
      }
    } catch (_) {
      if (mounted) {
        message(strings(context).msgExportFailed);
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(strings(context).msgSaveTheLastSyncedVersionAsAnICalendar),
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
