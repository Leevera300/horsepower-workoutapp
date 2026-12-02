import 'package:json_annotation/json_annotation.dart';

/// Calendar date as 'yyyy-MM-dd'. Callers pass `DateTime.utc(y, m, d)`.
class DateOnlyConverter implements JsonConverter<DateTime, String> {
  const DateOnlyConverter();

  @override
  DateTime fromJson(String json) {
    final p = json.split('-').map(int.parse).toList();
    return DateTime.utc(p[0], p[1], p[2]);
  }

  @override
  String toJson(DateTime object) =>
      object.toIso8601String().substring(0, 10);
}
