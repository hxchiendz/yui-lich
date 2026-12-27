// Test Holiday (json_serializable), tải ngày lễ, sao lưu/khôi phục JSON, describeError.
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:yui_lich/du_lieu/supabase_store.dart' show describeError;
import 'package:yui_lich/chuc_nang/b_lich/models/holiday.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chuc_nang/h_cai_dat/backup.dart';
import 'package:yui_lich/chuc_nang/b_lich/holidays.dart';

import '../../test_helpers.dart';

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.status, this.body);
  final int status;
  final String body;
  final urls = <String>[];
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? requestStream, Future<void>? cancelFuture) async {
    urls.add(options.uri.toString());
    return ResponseBody.fromString(body, status, headers: {Headers.contentTypeHeader: ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

Dio fakeDio(FakeAdapter a) => Dio()..httpClientAdapter = a;


void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  group('Holiday (json_serializable)', () {
    const json = '[{"date":"2026-09-02","localName":"Quốc khánh","name":"National Day","countryCode":"VN","fixed":false},'
        '{"date":"2026-05-01","localName":"Ngày Quốc tế lao động","name":"Labour Day"}]';
    test('fromJson / toJson khứ hồi, bỏ qua trường thừa của API', () {
      final h = Holiday.fromJson(jsonDecode(json)[0] as Map<String, dynamic>);
      expect((h.date, h.localName, h.name), ('2026-09-02', 'Quốc khánh', 'National Day'));
      expect(h.toJson(), {'date': '2026-09-02', 'localName': 'Quốc khánh', 'name': 'National Day'});
    });
    test('parseHolidays đọc cả List', () => expect(parseHolidays(jsonDecode(json)).map((h) => h.date), ['2026-09-02', '2026-05-01']));
    test('holidayOn tìm đúng ngày', () {
      final list = parseHolidays(jsonDecode(json));
      expect(holidayOn(list, DateTime(2026, 5, 1, 23))?.name, 'Labour Day');
      expect(holidayOn(list, DateTime(2026, 5, 2)), isNull);
    });
  });

  group('loadHolidays', () {
    test('file dự phòng đọc được, đủ 6 loại ngày lễ cho 2026 và 2027', () async {
      final all = parseHolidays(jsonDecode(await rootBundle.loadString('assets/holidays_vn.json')));
      for (final y in [2026, 2027]) {
        for (final md in ['01-01', '04-30', '05-01', '09-02']) {
          expect(all.any((h) => h.date == '$y-$md'), isTrue, reason: '$y-$md');
        }
        expect(all.where((h) => h.date.startsWith('$y') && h.localName.contains('Tết Nguyên đán')).length, greaterThanOrEqualTo(4));
        expect(all.any((h) => h.date.startsWith('$y') && h.localName.contains('Giỗ Tổ')), isTrue);
      }
    });
    test('offline: chỉ dùng file dự phòng', () async => expect((await loadHolidays(2026, online: false)).length, 20));
    test('API trả về thì ghi đè tên cùng ngày và gọi đúng địa chỉ, chỉ gửi năm', () async {
      final a = FakeAdapter(200, '[{"date":"2026-09-02","localName":"Quốc khánh (API)","name":"National Day"}]');
      final all = await loadHolidays(2026, dio: fakeDio(a));
      expect(all.firstWhere((h) => h.date == '2026-09-02').localName, 'Quốc khánh (API)');
      expect(all.any((h) => h.localName.contains('Giỗ Tổ')), isTrue);
      expect(a.urls, ['$holidayApi/2026/VN', '$holidayApi/2027/VN']);
    });
    test('API lỗi (404) thì vẫn có file dự phòng', () async {
      final all = await loadHolidays(2026, dio: fakeDio(FakeAdapter(404, '{}')));
      expect(all.length, 20);
    });
  });

  group('sao lưu / khôi phục JSON', () {
    final a = item('Toán', DateTime(2026, 10, 2, 6, 45), remind: 15);
    final b = item('Ca tối', DateTime(2026, 10, 3, 21), kind: ScheduleKind.shift);
    test('sao lưu rồi khôi phục ra đúng lịch', () {
      final back = restoreFromJson(backupJson([a, b]));
      expect(back.bad, 0);
      expect(back.items.map((i) => (i.kind, i.title, i.place, i.note, i.startsAt, i.endsAt, i.remindMinutes)), [for (final i in [a, b]) (i.kind, i.title, i.place, i.note, i.startsAt, i.endsAt, i.remindMinutes)]);
      expect(jsonDecode(backupJson([a]))['version'], 1);
    });
    test('dòng sai bị bỏ đúng dòng và đếm đúng', () {
      final data = jsonDecode(backupJson([a, b])) as Map<String, dynamic>;
      final rows = data['schedules'] as List;
      rows.addAll([
        {'kind': 'lạ', 'title': 'x', 'starts_at': '2026-01-01T00:00:00Z', 'ends_at': '2026-01-01T01:00:00Z'}, // loại lạ
        {'kind': 'study', 'title': '  ', 'starts_at': '2026-01-01T00:00:00Z', 'ends_at': '2026-01-01T01:00:00Z'}, // tên trống
        {'kind': 'study', 'title': 'Ngược', 'starts_at': '2026-01-01T02:00:00Z', 'ends_at': '2026-01-01T01:00:00Z'}, // kết thúc trước bắt đầu
        {'kind': 'study', 'title': 'Hỏng ngày', 'starts_at': 'hôm qua', 'ends_at': '2026-01-01T01:00:00Z'},
        {'kind': 'study', 'title': 'Nhắc lạ', 'starts_at': '2026-01-01T00:00:00Z', 'ends_at': '2026-01-01T01:00:00Z', 'remind_minutes': 7},
        'không phải map',
      ]);
      final back = restoreFromJson(jsonEncode(data));
      expect(back.items.map((i) => i.title), ['Toán', 'Ca tối']);
      expect(back.bad, 6);
    });
    test('chuỗi không phải JSON hoặc sai dạng thì ném FormatException tiếng Việt', () {
      for (final bad in ['xin chào', '[]', '{"version":2,"schedules":[]}', '{"version":1}']) {
        expect(() => restoreFromJson(bad), throwsA(isA<FormatException>()), reason: bad);
      }
    });
  });

  group('describeError', () {
    test('không lộ nguyên văn lỗi lạ', () {
      expect(describeError(Exception('chi-tiet-bi-mat-123')), isNot(contains('chi-tiet-bi-mat-123')));
      expect(describeError(const PostgrestException(message: 'cot-nao-do-123')), isNot(contains('cot-nao-do-123')));
    });
  });
}
