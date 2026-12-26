// Ngày lễ: model sinh fromJson/toJson bằng json_serializable (đúng tên trường của API date.nager.at).
// Kiến thức: Lesson 9 (JSON, json_annotation, json_serializable, build_runner).
import 'package:json_annotation/json_annotation.dart';

part 'holiday.g.dart';

@JsonSerializable()
class Holiday {
  const Holiday({required this.date, required this.localName, required this.name});

  factory Holiday.fromJson(Map<String, dynamic> json) => _$HolidayFromJson(json);
  Map<String, dynamic> toJson() => _$HolidayToJson(this);

  final String date; // yyyy-MM-dd
  final String localName; // tên tiếng Việt
  final String name; // tên tiếng Anh
}

String dateKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Ngày lễ rơi vào [day] (theo ngày lịch), không có thì null.
Holiday? holidayOn(List<Holiday> holidays, DateTime day) {
  final key = dateKey(day);
  for (final h in holidays) {
    if (h.date == key) return h;
  }
  return null;
}
