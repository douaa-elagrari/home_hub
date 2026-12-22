import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// New random (v4) identifier, used as primary key for every synced row so
/// rows created offline on different devices never collide.
String newId() => _uuid.v4();

/// UTC timestamp in ISO-8601, the format used for every date column.
String nowIso() => DateTime.now().toUtc().toIso8601String();
