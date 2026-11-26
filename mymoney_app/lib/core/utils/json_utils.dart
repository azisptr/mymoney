/// Helper parsing JSON agar model Flutter toleran terhadap int/double/string
/// (Prisma Decimal dikirim backend sebagai number, tetapi tetap defensif).
double asDouble(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0;
}

double? asDoubleOrNull(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

int asInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString()) ?? 0;
}

DateTime? asDateOrNull(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

DateTime asDate(dynamic value) {
  return asDateOrNull(value) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}

Map<String, dynamic> asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return <String, dynamic>{};
}

List<Map<String, dynamic>> asMapList(dynamic value) {
  if (value is List) {
    return value.map((e) => asMap(e)).toList();
  }
  return <Map<String, dynamic>>[];
}
