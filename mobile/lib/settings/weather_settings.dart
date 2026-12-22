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
      final response = await widget.store.call('weather', {
        'city': city.text.trim(),
        'language': Localizations.localeOf(context).languageCode,
      });
      if (!mounted) return;
      places = (response['places'] as List).cast<Json>();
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
    String t(String en, String de) => tr(context, en, de);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t(
            'For a 16-day forecast in °C, your server sends the search and city coordinates to Open-Meteo (open-meteo.com).',
            'Für die 16-Tage-Vorhersage in °C sendet dein Server Suchbegriff und Ortskoordinaten an Open-Meteo (open-meteo.com).',
          ),
        ),
        if (p.place != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(p.place!['name']),
            trailing: TextButton(
              onPressed: () => choosePlace(null),
              child: Text(t('Turn off', 'Ausschalten')),
            ),
          ),
        const SizedBox(height: 12),
        TextField(
          controller: city,
          maxLength: 80,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => searchCity(),
          decoration: InputDecoration(
            labelText: t('City or postal code', 'Ort oder Postleitzahl'),
            suffixIcon: IconButton(
              tooltip: t('Search', 'Suchen'),
              onPressed: searching ? null : searchCity,
              icon: const Icon(LucideIcons.search),
            ),
          ),
        ),
        if (searching) const LinearProgressIndicator(),
        if (empty) Text(t('No places found', 'Keine Orte gefunden')),
        ValueListenableBuilder(
          valueListenable: p.unavailable,
          builder: (_, offline, _) => failed || offline
              ? Text(t('Weather unavailable', 'Wetter nicht verfügbar'))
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
