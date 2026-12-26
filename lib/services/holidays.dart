// Lấy ngày lễ Việt Nam: gọi API công khai bằng dio, lỗi thì dùng file dự phòng trong assets. Chỉ gửi năm, không gửi lịch của người dùng.
// Kiến thức: Lesson 8 (dio, pub.dev), Lesson 9 (REST GET, JSON List → model), Lesson 3 (async/await, try/catch).
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../models/holiday.dart';

const holidayApi = 'https://date.nager.at/api/v3/PublicHolidays';

/// List JSON → danh sách Holiday (giống bài tập Lesson 9).
List<Holiday> parseHolidays(Object? json) => [for (final e in json as List) Holiday.fromJson(e as Map<String, dynamic>)];

/// File dự phòng, cùng định dạng với API.
Future<List<Holiday>> fallbackHolidays() async => parseHolidays(jsonDecode(await rootBundle.loadString('assets/holidays_vn.json')));

/// Ngày lễ của năm [year] và năm sau. Lấy file dự phòng làm gốc (API này thiếu Tết Nguyên đán và Giỗ Tổ), ngày nào API có thì dùng bản của API.
/// Mạng hoặc API lỗi thì chỉ còn file dự phòng. [dio] cho phép test thay bằng bản giả.
Future<List<Holiday>> loadHolidays(int year, {bool online = true, Dio? dio}) async {
  final byDate = {for (final h in await fallbackHolidays()) h.date: h};
  if (online) {
    final client = dio ?? Dio(BaseOptions(connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 8)));
    for (final y in [year, year + 1]) {
      try {
        final res = await client.get<Object?>('$holidayApi/$y/VN');
        for (final h in parseHolidays(res.data)) {
          byDate[h.date] = h;
        }
      } catch (e) {
        debugPrint('Không lấy được ngày lễ $y từ API: $e'); // dùng file dự phòng
      }
    }
  }
  return byDate.values.toList()..sort((a, b) => a.date.compareTo(b.date));
}
