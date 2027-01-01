import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../preferences.dart';
import '../store.dart';
import '../ui.dart';

class WeatherSettings extends StatefulWidget {
  const WeatherSettings({
    super.key,
    required this.store,
    required this.prefs,
    required this.apply,
  });
  final CalendarStore store;
  final Preferences prefs;
  final ValueChanged<VoidCallback> apply;

  @override
  State<WeatherSettings> createState() => _WeatherSettingsState();
}

class _WeatherSettingsState extends State<WeatherSettings> {
  Preferences get p => widget.prefs;
  final city = TextEditingController();
  List<Json> places = [];
  bool searching = false, failed = false, empty = false;
  @override
  void dispose() {
    city.dispose();
    super.dispose();
  }

  Future<void> searchCity() async {
    if (searching || city.text.trim().length < 2) return;
    setState(() {
      searching = true;
      failed = empty = false;
      places = [];
    });
    try {
      final results = await widget.store.searchCities(
        city.text,
        Localizations.localeOf(context).languageCode,
      );
      if (!mounted) return;
      places = results;
      empty = places.isEmpty;
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => searching = false);
    }
  }

  void choosePlace(Json? value) {
    widget.apply(() {
      p.setPlace(value);
      places = [];
      city.clear();
      failed = empty = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(strings(context).msgForA16DayForecastInCYour),
        if (p.place != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(p.place!['name']),
            trailing: TextButton(
              onPressed: () => choosePlace(null),
              child: Text(strings(context).msgTurnOff),
            ),
          ),
        const SizedBox(height: Palette.spaceMd),
        TextField(
          controller: city,
          maxLength: 80,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => searchCity(),
          decoration: InputDecoration(
            labelText: strings(context).msgCityOrPostalCode,
            suffixIcon: IconButton(
              tooltip: strings(context).msgSearchAlt,
              onPressed: searching ? null : searchCity,
              icon: const Icon(LucideIcons.search),
            ),
          ),
        ),
        if (searching) const LinearProgressIndicator(),
        if (empty) Text(strings(context).msgNoPlacesFound),
        ValueListenableBuilder(
          valueListenable: p.unavailable,
          builder: (_, offline, _) => failed || offline
              ? Text(strings(context).msgWeatherUnavailable)
              : const SizedBox(),
        ),
        for (final place in places)
          ListTile(
            leading: const Icon(LucideIcons.mapPin),
            title: Text(place['name']),
            onTap: () => choosePlace(place),
          ),
      ],
    );
  }
}
