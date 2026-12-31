import 'package:material_ui/material_ui.dart';
import 'store.dart';
import 'ui.dart';

class Login extends StatefulWidget {
  final CalendarStore store;
  const Login(this.store, {super.key});
  @override
  State<Login> createState() => _Login();
}

class _Login extends State<Login> {
  final host = TextEditingController(),
      name = TextEditingController(),
      password = TextEditingController();
  String error = '';
  bool busy = false, allowLan = false;
  @override
  void initState() {
    super.initState();
    host.text = widget.store.url;
    name.text = widget.store.data?['user']['name'] ?? '';
  }

  @override
  void dispose() {
    host.dispose();
    name.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    final connecting = widget.store.deviceOnly;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await widget.store.login(
        host.text,
        name.text.trim(),
        password.text,
        allowLan: allowLan,
      );
      if (mounted && connecting) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Image(
                image: appMark,
                height: 54,
                excludeFromSemantics: true,
              ),
              const SizedBox(height: 8),
              const Text(
                'kalendae',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
              ),
              if (widget.store.deviceOnly)
                Text(
                  tr(
                    context,
                    'Device events stay on this phone. Sign out to return to them.',
                    'Lokale Termine bleiben auf diesem Gerät. Melde dich ab, um sie wieder anzuzeigen.',
                  ),
                )
              else if (widget.store.data == null &&
                  widget.store.token.isEmpty &&
                  widget.store.pending == 0)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => widget.store.useDevice(
                          tr(context, 'On this device', 'Auf diesem Gerät'),
                        ),
                  child: Text(
                    tr(
                      context,
                      'Skip and use offline',
                      'Überspringen und offline nutzen',
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              TextField(
                controller: host,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Server',
                  hintText: 'https://calendar.example.org',
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: allowLan,
                onChanged: busy
                    ? null
                    : (v) => setState(() => allowLan = v == true),
                title: Text(
                  tr(
                    context,
                    'Allow local HTTP for testing',
                    'Lokales HTTP zum Testen erlauben',
                  ),
                ),
                subtitle: Text(
                  tr(
                    context,
                    'Private IP only. Password and calendars travel unencrypted.',
                    'Nur private IP. Passwort und Kalender werden unverschlüsselt übertragen.',
                  ),
                ),
              ),
              TextField(
                controller: name,
                decoration: InputDecoration(
                  labelText: tr(context, 'Username', 'Benutzername'),
                ),
              ),
              TextField(
                controller: password,
                obscureText: true,
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  labelText: tr(context, 'Password', 'Passwort'),
                ),
              ),
              Text(error),
              FilledButton(
                onPressed: busy ? null : submit,
                child: Text(tr(context, 'Sign in', 'Anmelden')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
