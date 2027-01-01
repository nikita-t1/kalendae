import 'package:material_ui/material_ui.dart';
import '../store.dart';
import '../ui.dart';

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
    name.text = widget.store.data?['user']?['name'] ?? '';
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
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? strings(context).requestOrigin
              : failureLabel(context, e),
        );
      }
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
                Text(strings(context).msgDeviceEventsStayOnThisPhoneSignOut)
              else if (widget.store.data == null &&
                  widget.store.token.isEmpty &&
                  widget.store.pending == 0)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => widget.store.useDevice(
                          strings(context).msgOnThisDevice,
                        ),
                  child: Text(strings(context).msgSkipAndUseOffline),
                ),
              const SizedBox(height: Palette.spaceLg),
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
                title: Text(strings(context).msgAllowLocalHTTPForTesting),
                subtitle: Text(
                  strings(
                    context,
                  ).msgPrivateIPOnlyPasswordAndCalendarsTravelUnencrypted,
                ),
              ),
              TextField(
                controller: name,
                decoration: InputDecoration(
                  labelText: strings(context).msgUsername,
                ),
              ),
              TextField(
                controller: password,
                obscureText: true,
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  labelText: strings(context).msgPassword,
                ),
              ),
              Text(error),
              FilledButton(
                onPressed: busy ? null : submit,
                child: Text(strings(context).msgSignIn),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
