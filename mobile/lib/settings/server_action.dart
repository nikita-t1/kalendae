import 'package:material_ui/material_ui.dart';
import '../ui.dart';

mixin ServerAction<T extends StatefulWidget> on State<T> {
  bool busy = false;
  String t(String en, String de) => tr(context, en, de);
  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t(
                'Check your input and connection',
                'Eingabe und Verbindung prüfen',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<bool> confirm(String title) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Cancel', 'Abbrechen')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('Remove', 'Entfernen')),
            ),
          ],
        ),
      ) ??
      false;
}
