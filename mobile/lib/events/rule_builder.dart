import 'package:material_ui/material_ui.dart';
import '../ui.dart';

class RuleBuilder extends StatefulWidget {
  const RuleBuilder(this.controller, {super.key});
  final TextEditingController controller;
  @override
  State<RuleBuilder> createState() => _RuleBuilder();
}

class _RuleBuilder extends State<RuleBuilder> {
  bool monthly = false;
  int interval = 1, ordinal = -1;
  final days = {4};
  static const codes = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];
  @override
  Widget build(BuildContext context) {
    final labels = strings(context).msgMonTueWedThuFriSatSun.split(' ');
    return ExpansionTile(
      title: Text(strings(context).msgBuildARule),
      children: [
        SwitchListTile(
          value: monthly,
          onChanged: (v) => setState(() {
            monthly = v;
            days
              ..clear()
              ..add(4);
          }),
          title: Text(
            monthly ? strings(context).msgMonthly : strings(context).msgWeekly,
          ),
        ),
        TextFormField(
          initialValue: '1',
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: monthly
                ? strings(context).msgIntervalInMonths
                : strings(context).msgIntervalInWeeks,
          ),
          onChanged: (v) => setState(() => interval = int.tryParse(v) ?? 0),
        ),
        if (monthly)
          DropdownButton<int>(
            value: ordinal,
            items: [
              DropdownMenuItem(
                value: -1,
                child: Text(strings(context).msgLast),
              ),
              for (int i = 1; i <= 4; i++)
                DropdownMenuItem(value: i, child: Text('$i.')),
            ],
            onChanged: (v) => setState(() => ordinal = v!),
          ),
        Wrap(
          spacing: 4,
          children: [
            for (int i = 0; i < 7; i++)
              FilterChip(
                label: Text(labels[i]),
                selected: days.contains(i),
                onSelected: (v) => setState(() {
                  if (monthly) {
                    days
                      ..clear()
                      ..add(i);
                  } else if (v) {
                    days.add(i);
                  } else {
                    days.remove(i);
                  }
                }),
              ),
          ],
        ),
        TextButton(
          onPressed: days.isEmpty || interval < 1 || interval > 1000
              ? null
              : () {
                  final freq = monthly ? 'MONTHLY' : 'WEEKLY';
                  final by = monthly
                      ? '$ordinal${codes[days.single]}'
                      : days.map((i) => codes[i]).join(',');
                  widget.controller.text =
                      'FREQ=$freq;INTERVAL=$interval;BYDAY=$by';
                },
          child: Text(strings(context).msgReplaceRule),
        ),
      ],
    );
  }
}
