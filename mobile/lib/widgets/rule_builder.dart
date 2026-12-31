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
    String t(String en, String de) => tr(context, en, de);
    final labels = t(
      'Mon Tue Wed Thu Fri Sat Sun',
      'Mo Di Mi Do Fr Sa So',
    ).split(' ');
    return ExpansionTile(
      title: Text(t('Build a rule', 'Regel erstellen')),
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
            monthly ? t('Monthly', 'Monatlich') : t('Weekly', 'Wöchentlich'),
          ),
        ),
        TextFormField(
          initialValue: '1',
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: monthly
                ? t('Interval in months', 'Abstand in Monaten')
                : t('Interval in weeks', 'Abstand in Wochen'),
          ),
          onChanged: (v) => setState(() => interval = int.tryParse(v) ?? 0),
        ),
        if (monthly)
          DropdownButton<int>(
            value: ordinal,
            items: [
              DropdownMenuItem(value: -1, child: Text(t('Last', 'Letzte'))),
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
          child: Text(t('Replace rule', 'Regel übernehmen')),
        ),
      ],
    );
  }
}
