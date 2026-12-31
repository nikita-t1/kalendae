import '../palette.dart';
import 'package:uuid/uuid.dart';
import 'cache.dart';
import 'json.dart';

/// Snapshot 2 belongs to this device. Server reconciliation only writes 1.
class DeviceCalendar {
  DeviceCalendar(this.db);
  final Cache db;
  Future<Json?> read() => db.read(id: 2);

  Future<void> start(String name) => db.transaction(() async {
    if (await read() != null) return;
    await db.put({
      'deviceOnly': true,
      'calendars': [calendar(name, Palette.brand)],
      'events': [],
    }, id: 2);
  });

  Json calendar(String name, String color) => {
    'id': const Uuid().v4(),
    'role': 'owner',
    'name': name.trim(),
    'color': color,
  };

  Future<void> update(void Function(Json) edit) => db.transaction(() async {
    final snapshot = await read();
    if (snapshot == null) throw StateError('Missing device calendar');
    edit(snapshot);
    await db.put(snapshot, id: 2);
  });

  Future<void> change(String kind, Json event, Json? fields) => update((
    snapshot,
  ) {
    final events = snapshot['events'] as List;
    if (kind == 'create') {
      final id = const Uuid().v4();
      events.add({
        ...?fields,
        'id': id,
        'uid': id,
        'calendarId': event['calendarId'],
      });
      return;
    }
    final row = events.cast<Json>().singleWhere((e) => e['id'] == event['id']);
    switch (kind) {
      case 'update':
        row.addAll(fields!);
      case 'delete':
        row['deleted'] = DateTime.now().toUtc().toIso8601String();
      case 'restore':
        row.remove('deleted');
      default:
        throw ArgumentError(kind);
    }
  });
}
