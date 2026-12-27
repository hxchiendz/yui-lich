// Sao lưu / khôi phục lịch bằng chuỗi JSON: hàm thuần để test được.
// Kiến thức: Lesson 9 (jsonEncode / jsonDecode, Map, List), Lesson 3 (try/catch, null safety).
import 'dart:convert';

import '../b_lich/models/schedule_item.dart';

/// Kết quả đọc chuỗi khôi phục: [items] hợp lệ và [bad] số dòng sai.
class RestoreResult {
  const RestoreResult(this.items, this.bad);
  final List<ScheduleItem> items;
  final int bad;
}

/// Chuỗi JSON `{version: 1, schedules: [...]}` dùng lại `toMap` của từng lịch (không có id, không có user_id).
String backupJson(List<ScheduleItem> items) => jsonEncode({'version': 1, 'schedules': [for (final i in items) i.toMap()]});

/// Đọc chuỗi sao lưu, kiểm tra từng dòng. Cả chuỗi không đúng dạng thì ném [FormatException] (câu tiếng Việt).
RestoreResult restoreFromJson(String text) {
  final Object? data;
  try {
    data = jsonDecode(text.trim());
  } on FormatException {
    throw const FormatException('Chuỗi này không phải JSON. Hãy dán đúng chuỗi đã sao lưu.');
  }
  if (data is! Map || data['version'] != 1 || data['schedules'] is! List) {
    throw const FormatException('Không đúng định dạng sao lưu của Yui Lịch (version 1).');
  }
  final items = <ScheduleItem>[];
  var bad = 0;
  for (final row in data['schedules'] as List) {
    try {
      final item = ScheduleItem.fromMap({...(row as Map<String, dynamic>), 'id': ''}); // không mang id cũ sang
      final ok = item.title.trim().isNotEmpty && item.endsAt.isAfter(item.startsAt) && remindChoices.contains(item.remindMinutes);
      ok ? items.add(item) : bad++;
    } catch (_) {
      bad++; // thiếu trường, sai kiểu, ngày hỏng, loại lạ…
    }
  }
  return RestoreResult(items, bad);
}
