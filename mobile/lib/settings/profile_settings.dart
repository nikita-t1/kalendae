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
  late String avatarColor = user['avatarColor'] ?? Palette.brand;
  Future<void> saveProfile() async {
    setState(() => saving = true);
    try {
      await widget.store.saveProfile(displayName.text, avatarColor);
      if (mounted) message(strings(context).msgProfileSaved);
    } catch (_) {
      if (mounted) {
        message(strings(context).msgCouldNotSaveProfile);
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
    final next = newPassword.text;
    if (currentPassword.text.isEmpty || next.length < 12 || next.length > 256) {
      setState(
        () => passwordStatus = strings(
          context,
        ).msgEnterYourCurrentPasswordAndANewPassword,
      );
      return;
    }
    if (next != confirmation.text) {
      setState(() => passwordStatus = strings(context).msgPasswordsDoNotMatch);
      return;
    }
    setState(() {
      saving = true;
      passwordStatus = '';
    });
    try {
      await widget.store.changePassword(currentPassword.text, next);
      if (!mounted) return;
      currentPassword.clear();
      newPassword.clear();
      confirmation.clear();
      passwordStatus = strings(context).msgPasswordChanged;
    } catch (e) {
      if (!mounted) return;
      passwordStatus = e is RequestFailed && e.status == 403
          ? strings(context).msgIncorrectCurrentPassword
          : strings(context).msgCouldNotChangePasswordCheckYourConnectionAnd;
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

  void message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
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
            user['admin'] == true
                ? 'Administrator'
                : strings(context).msgMember,
          ),
        ),
        TextField(
          controller: displayName,
          enabled: !saving,
          maxLength: 64,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: strings(context).msgDisplayName,
            hintText: user['name'],
          ),
        ),
        Text(strings(context).msgAvatarColor),
        ColorChoices(
          avatarColor,
          saving ? null : (v) => setState(() => avatarColor = v),
        ),
        OutlinedButton(
          onPressed: saving ? null : saveProfile,
          child: Text(strings(context).msgSaveProfile),
        ),
        const Divider(height: 32),
        Text(
          strings(context).msgChangePassword,
          style: Theme.of(context).textTheme.titleMedium,
        ),

        for (final (controller, label) in [
          (currentPassword, strings(context).msgCurrentPassword),
          (newPassword, strings(context).msgNewPassword12256Characters),
          (confirmation, strings(context).msgConfirmNewPassword),
        ])
          TextField(
            controller: controller,
            enabled: !saving,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(labelText: label),
          ),
        const SizedBox(height: Palette.spaceLg),
        Text(strings(context).msgOtherBrowsersAndPhonesWillBeSignedOut),
        FilledButton(
          onPressed: saving ? null : changePassword,
          child: Text(strings(context).msgChangePassword),
        ),
        if (passwordStatus.isNotEmpty) Text(passwordStatus),
      ],
    );
  }
}
