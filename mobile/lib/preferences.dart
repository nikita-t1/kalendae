import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'store.dart';

class Preferences {
  String theme = 'system', lang = 'system', calendar = '';
  int hour = 9, minutes = 60;
  bool sunday = false, ampm = false, dots = true;
  List<int> reminders = [];
  bool weekNumbers = false;
  Json? place;
  Json days = {};
  final unavailable = ValueNotifier(false);
  DateTime? lastCheck;
  Future<void> forecast(CalendarStore store) async {
    final current = place;
    if (current == null || store.token.isEmpty) return;
    if (lastCheck != null &&
        DateTime.now().difference(lastCheck!).inMinutes <
            (unavailable.value ? 5 : 60)) {
      return;
    }
    lastCheck = DateTime.now();
    try {
      final data = await store.call('weather', current);
      if (place == current) {
        days = data['days'] as Json;
        unavailable.value = false;
      }
    } catch (_) {
      if (place == current) unavailable.value = true;
    }
  }

  void setPlace(Json? value) {
    place = value;
    days = {};
    lastCheck = null;
    unavailable.value = false;
  }

  Future<void> read(CalendarStore store) async {
    final v =
        jsonDecode(await store.storage.read(key: 'preferences') ?? '{}')
            as Json;
    theme = v['theme'] ?? await store.storage.read(key: 'theme') ?? theme;
    lang = v['lang'] ?? await store.storage.read(key: 'lang') ?? lang;
    hour = v['hour'] ?? hour;
    minutes = v['minutes'] ?? minutes;
    sunday = v['sunday'] ?? sunday;
    ampm = v['ampm'] ?? ampm;
    calendar = v['calendar'] ?? calendar;
    weekNumbers = v['weekNumbers'] ?? false;
    setPlace(v['place']);
    dots = v['dots'] ?? dots;
    reminders = (v['reminders'] as List? ?? []).cast<int>();
  }

  Future<void> save(CalendarStore store) => store.storage.write(
    key: 'preferences',
    value: jsonEncode({
      'theme': theme,
      'lang': lang,
      'hour': hour,
      'minutes': minutes,
      'sunday': sunday,
      'ampm': ampm,
      'calendar': calendar,
      'weekNumbers': weekNumbers,
      'place': place,
      'dots': dots,
      'reminders': reminders,
    }),
  );
}
