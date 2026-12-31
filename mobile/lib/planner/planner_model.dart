import '../dates.dart';
import '../preferences.dart';
import '../store.dart';

class PlannerModel {
  final CalendarStore store;
  final Preferences prefs;
  final Set<String> hidden;
  const PlannerModel(this.store, this.prefs, this.hidden);

  Json calendar(Json event) =>
      store.calendars.firstWhere((c) => c['id'] == event['calendarId']);

  // Search and Trash include hidden calendars. Only the grid and agenda filter them.
  Iterable<Json> search(String term, {required bool trash}) {
    final query = term.toLowerCase();
    return store.events.where((event) {
      if ((event['deleted'] != null) != trash) return false;
      final fields = [event['title'], event['notes'], event['location']];
      return fields.join(' ').toLowerCase().contains(query);
    });
  }

  List<Appointment> agenda(int year, String query) {
    final result = <Appointment>[];
    for (final e in search(query, trash: false)) {
      try {
        result.addAll(expand(e, DateTime(year), DateTime(year + 1)));
      } on FormatException {
        continue;
      }
    }
    return result..sort((a, b) => a.start.compareTo(b.start));
  }

  List<Appointment> inRange(DateTime start, int count) {
    final end = date(start, count);
    final appointments = <Appointment>[];
    for (final e in store.events.where(
      (e) => !hidden.contains(e['calendarId']),
    )) {
      try {
        appointments.addAll(expand(e, start, end));
      } on FormatException {
        continue;
      }
    }
    appointments.sort((a, b) => a.start.compareTo(b.start));
    return appointments;
  }

  int offset(DateTime d) => prefs.sunday ? d.weekday % 7 : d.weekday - 1;

  static const weeks = 6;
}
