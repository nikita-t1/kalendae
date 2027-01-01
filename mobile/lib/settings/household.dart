import '../data/calendar_models.dart';
import '../ui.dart';
import 'package:material_ui/material_ui.dart';
import '../store.dart';
import 'server_action.dart';

class Household extends StatefulWidget {
  const Household(this.store, {super.key});
  final CalendarStore store;
  @override
  State<Household> createState() => _Household();
}

class _Household extends State<Household> with ServerAction {
  final name = TextEditingController(), password = TextEditingController();
  List<Json> users = [];
  @override
  void initState() {
    super.initState();
    run(load);
  }

  @override
  void dispose() {
    name.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> load() async {
    users = (await widget.store.api.household()).users
        .map((u) => u.toJson())
        .toList();
  }

  Future<void> create() async {
    await widget.store.api.createUser(
      ApiCreateUserRequest(name: name.text, password: password.text),
    );
    if (!mounted) return;
    name.clear();
    password.clear();
    await load();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        enabled: !busy,
        controller: name,
        decoration: InputDecoration(labelText: strings(context).msgUsername),
      ),
      TextField(
        enabled: !busy,
        controller: password,
        obscureText: true,
        enableSuggestions: false,
        autocorrect: false,
        decoration: InputDecoration(labelText: strings(context).msgPassword),
      ),
      FilledButton(
        onPressed: busy ? null : () => run(create),
        child: Text(strings(context).msgCreateUser),
      ),
      if (busy) const LinearProgressIndicator(),
      for (final user in users)
        if (user['admin'] == true)
          ListTile(title: Text(user['name']), subtitle: const Text('Admin'))
        else
          SwitchListTile(
            title: Text(user['name']),
            subtitle: Text(strings(context).msgAccountActive),
            value: user['disabled'] != true,
            onChanged: busy
                ? null
                : (v) => run(() async {
                    if (!v &&
                        !await confirm(
                          "${strings(context).msgRemoveSignInAccess} · ${user['name']}?",
                        )) {
                      return;
                    }
                    await widget.store.api.setDisabled(
                      ApiSetDisabledRequest(id: user['id'], disabled: !v),
                    );
                    await load();
                  }),
          ),
    ],
  );
}
