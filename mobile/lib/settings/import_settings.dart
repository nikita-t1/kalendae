import '../data/calendar_models.dart';
import 'import_preview.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../data/import_events.dart';
import '../store.dart';
import '../ui.dart';

class ImportSettings extends StatefulWidget {
  final CalendarStore store;
  const ImportSettings(this.store, {super.key});
  @override
  State<ImportSettings> createState() => _ImportSettings();
}

class _ImportSettings extends State<ImportSettings> {
  bool busy = false;
  Future<void> choose(Json calendar) async {
    final store = widget.store;
    final l = strings(context);
    setState(() => busy = true);
    try {
      final bytes = await const MethodChannel(
        'kalendae/device',
      ).invokeMethod<Uint8List>('import');
      if (bytes == null || !mounted) return;
      final data = await store.api.previewImport(
        ApiPreviewImportRequest(ics: utf8.decode(bytes)),
      );
      if (!mounted) return;
      final existing = store.importedIds(calendar['id']);
      final items = await Navigator.push<List<Json>>(
        context,
        MaterialPageRoute(
          builder: (_) => ImportPreview(
            calendar['name'],
            data.events.map((e) => e.toJson()).toList(),
            existing,
          ),
        ),
      );
      if (items != null && items.isNotEmpty && mounted) {
        await store.queueImport(calendar['id'], items);
        if (mounted) Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.importFailed)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(strings(context).importNote),
      if (busy) const LinearProgressIndicator(),
      for (final c in widget.store.calendars.where(
        (c) => c['role'] != 'viewer',
      ))
        ListTile(title: Text(c['name']), onTap: busy ? null : () => choose(c)),
    ],
  );
}
