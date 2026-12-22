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
              const SizedBox(height: 32),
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
