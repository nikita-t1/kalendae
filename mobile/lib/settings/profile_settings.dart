import 'package:material_ui/material_ui.dart';
import '../store.dart';
import '../ui.dart';
import '../widgets/choices.dart';

class ProfileSettings extends StatefulWidget {
  const ProfileSettings({super.key, required this.store});
  final CalendarStore store;

  @override
  State<ProfileSettings> createState() => _ProfileSettingsState();
}

class _ProfileSettingsState extends State<ProfileSettings> {
  bool saving = false;
  Json get user => widget.store.data?['user'] as Json? ?? {};
  late final displayName = TextEditingController(
    text: user['displayName'] ?? '',
  );
  late String avatarColor = user['avatarColor'] ?? '#3F51B5';
  Future<void> saveProfile() async {
    setState(() => saving = true);
    try {
      await widget.store.call('profile', {
        'displayName': displayName.text.trim(),
        'avatarColor': avatarColor,
      });
      await widget.store.sync();
      if (mounted) message('Profile saved', 'Profil gespeichert');
    } catch (_) {
      if (mounted) {
        message(
          'Could not save profile. Check your connection.',
          'Profil konnte nicht gespeichert werden. Verbindung prüfen.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  final currentPassword = TextEditingController();
  final newPassword = TextEditingController();
  final confirmation = TextEditingController();
  String passwordStatus = '';

  Future<void> changePassword() async {
    String t(String en, String de) => tr(context, en, de);
    final next = newPassword.text;
    if (currentPassword.text.isEmpty || next.length < 12 || next.length > 256) {
      setState(
        () => passwordStatus = t(
          'Enter your current password and a new password of 12–256 characters.',
          'Aktuelles Passwort und neues Passwort mit 12–256 Zeichen eingeben.',
        ),
      );
      return;
    }
    if (next != confirmation.text) {
      setState(
        () => passwordStatus = t(
          'Passwords do not match',
          'Passwörter stimmen nicht überein',
        ),
      );
      return;
    }
    setState(() {
      saving = true;
      passwordStatus = '';
    });
    try {
      await widget.store.call('password', {
        'currentPassword': currentPassword.text,
        'newPassword': next,
      });
      if (!mounted) return;
      currentPassword.clear();
      newPassword.clear();
      confirmation.clear();
      passwordStatus = t('Password changed', 'Passwort geändert');
    } catch (e) {
      if (!mounted) return;
      passwordStatus = e is RequestFailed && e.status == 403
          ? t('Incorrect current password', 'Das aktuelle Passwort ist falsch')
          : t(
              'Could not change password. Check your connection and sign-in.',
              'Passwortänderung fehlgeschlagen. Verbindung und Anmeldung prüfen.',
            );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    displayName.dispose();
    currentPassword.dispose();
    newPassword.dispose();
    confirmation.dispose();
    super.dispose();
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
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: calendarColor({'color': avatarColor}),
            foregroundColor: Colors.white,
            child: Text(
              (displayName.text.trim().isEmpty
                      ? (user['name'] as String? ?? '')
                      : displayName.text.trim())
                  .characters
                  .take(1)
                  .toString()
                  .toUpperCase(),
            ),
          ),
          title: Text(user['name'] ?? ''),
          subtitle: Text(
            user['admin'] == true ? 'Administrator' : t('Member', 'Mitglied'),
          ),
        ),
        TextField(
          controller: displayName,
          enabled: !saving,
          maxLength: 64,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: t('Display name', 'Anzeigename'),
            hintText: user['name'],
          ),
        ),
        Text(t('Avatar color', 'Avatarfarbe')),
        ColorChoices(
          avatarColor,
          saving ? null : (v) => setState(() => avatarColor = v),
        ),
        OutlinedButton(
          onPressed: saving ? null : saveProfile,
          child: Text(t('Save profile', 'Profil speichern')),
        ),
        const Divider(height: 32),
        Text(
          t('Change password', 'Passwort ändern'),
          style: Theme.of(context).textTheme.titleMedium,
        ),

        for (final (controller, label) in [
          (currentPassword, t('Current password', 'Aktuelles Passwort')),
          (
            newPassword,
            t(
              'New password (12–256 characters)',
              'Neues Passwort (12–256 Zeichen)',
            ),
          ),
          (
            confirmation,
            t('Confirm new password', 'Neues Passwort bestätigen'),
          ),
        ])
          TextField(
            controller: controller,
            enabled: !saving,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(labelText: label),
          ),
        const SizedBox(height: 16),
        Text(
          t(
            'Other browsers and phones will be signed out. App passwords stay active.',
            'Andere Browser und Geräte werden abgemeldet. App-Passwörter bleiben gültig.',
          ),
        ),
        FilledButton(
          onPressed: saving ? null : changePassword,
          child: Text(t('Change password', 'Passwort ändern')),
        ),
        if (passwordStatus.isNotEmpty) Text(passwordStatus),
      ],
    );
  }
}
