/// Columns shared by every synchronised table.
///
/// * `id`          UUID v4, generated on the device that created the row
/// * `owner_id`    profile that owns (authored) the row
/// * `created_at`  / `updated_at` UTC ISO-8601 (last-write-wins conflict rule)
/// * `deleted`     soft delete flag (tombstones are synced, then purged)
/// * `dirty`       1 when the row has local changes not yet pushed (local only)
abstract class Entity {
  const Entity();

  String get id;
  Map<String, Object?> toMap();
}

int boolToInt(bool v) => v ? 1 : 0;
bool intToBool(Object? v) => v == 1 || v == true || v == '1';
double toDouble(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
int toInt(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
String str(Object? v) => v?.toString() ?? '';
String? strOrNull(Object? v) {
  final s = v?.toString();
  return (s == null || s.isEmpty) ? null : s;
}
