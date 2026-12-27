// Test phần tính toán: trùng giờ, ca qua đêm, lặp tuần, đọc ETA, đổi model <-> map, giới hạn nhắc.
import 'package:flutter_test/flutter_test.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chuc_nang/g_cong_viec/models/work_case.dart';
import 'package:yui_lich/chuc_nang/g_cong_viec/eta.dart';
import 'package:yui_lich/chuc_nang/b_lich/reminders.dart';

ScheduleItem item(String title, DateTime s, DateTime e, {String id = '', int? remind}) =>
    StudyEvent(id: id, title: title, startsAt: s, endsAt: e, remindMinutes: remind);

void main() {
  final day = DateTime(2026, 12, 21); // thứ Hai

  group('trùng giờ', () {
    final a = item('A', DateTime(2026, 12, 21, 8), DateTime(2026, 12, 21, 10), id: '1');

    test('chồng giờ thì trùng, và nêu đúng mục bị trùng', () {
      final b = item('B', DateTime(2026, 12, 21, 9), DateTime(2026, 12, 21, 11));
      expect(conflictsOf([a], b).map((e) => e.title), ['A']);
    });

    test('nối tiếp nhau (10:00 hết, 10:00 bắt đầu) không trùng', () {
      final b = item('B', DateTime(2026, 12, 21, 10), DateTime(2026, 12, 21, 11));
      expect(conflictsOf([a], b), isEmpty);
    });

    test('mục đang sửa không tự trùng với chính nó', () {
      final edited = item('A (sửa)', DateTime(2026, 12, 21, 8, 30), DateTime(2026, 12, 21, 9, 30), id: '1');
      expect(conflictsOf([a], edited), isEmpty);
    });

    test('ca qua đêm trùng với lịch sáng hôm sau', () {
      final night = item('Ca đêm', DateTime(2026, 12, 21, 21), DateTime(2026, 12, 22, 6));
      final morning = item('Học sáng', DateTime(2026, 12, 22, 5), DateTime(2026, 12, 22, 7));
      expect(conflictsOf([night], morning).length, 1);
    });
  });

  group('giờ kết thúc', () {
    test('cùng ngày', () {
      expect(computeEnd(DateTime(2026, 12, 21, 8), 9 * 60), DateTime(2026, 12, 21, 9));
    });
    test('ca 21:00–06:00 sang hôm sau', () {
      expect(computeEnd(DateTime(2026, 12, 21, 21), 6 * 60), DateTime(2026, 12, 22, 6));
    });
    test('qua đêm cuối tháng sang tháng sau', () {
      expect(computeEnd(DateTime(2026, 12, 31, 22), 2 * 60), DateTime(2027, 1, 1, 2));
    });
    test('hai giờ bằng nhau là lỗi (null)', () {
      expect(computeEnd(DateTime(2026, 12, 21, 8, 15), 8 * 60 + 15), isNull);
    });
  });

  group('lặp hằng tuần', () {
    test('tạo đúng số dòng, mỗi dòng cách 7 ngày, chỉ dòng đầu giữ id', () {
      final first = item('Học', DateTime(2026, 12, 21, 7), DateTime(2026, 12, 21, 9), id: 'x');
      final series = weeklySeries(first, 4);
      expect(series.length, 4);
      expect(series[3].startsAt, DateTime(2027, 1, 11, 7));
      expect(series[1].id, '');
    });
    test('ca qua đêm lặp vẫn kết thúc hôm sau', () {
      final first = item('Ca', DateTime(2026, 12, 21, 21), DateTime(2026, 12, 22, 6));
      expect(weeklySeries(first, 2)[1].endsAt, DateTime(2026, 12, 29, 6));
    });
    test('mọi tuần đều được kiểm tra trùng: chỉ tuần thứ 3 bị trùng', () {
      final existing = [item('Họp', DateTime(2027, 1, 4, 7, 30), DateTime(2027, 1, 4, 8, 30), id: 'h')];
      final series = weeklySeries(item('Học', DateTime(2026, 12, 21, 7), DateTime(2026, 12, 21, 9)), 3);
      expect(series.expand((s) => conflictsOf(existing, s)).length, 1);
    });
  });

  group('đổi model <-> map', () {
    test('lịch: lưu UTC, đọc lại ra giờ địa phương, đúng lớp con', () {
      final original = ExamEvent(id: 'abc', title: 'Thi', place: 'B1', note: 'n', startsAt: DateTime(2026, 12, 21, 9, 20), endsAt: DateTime(2026, 12, 21, 11, 35), remindMinutes: 30);
      final map = original.toMap();
      expect(map['starts_at'], DateTime(2026, 12, 21, 9, 20).toUtc().toIso8601String());
      expect(map.containsKey('user_id'), isFalse);
      expect(map.containsKey('id'), isFalse);
      final back = ScheduleItem.fromMap({...map, 'id': 'abc'});
      expect(back, isA<ExamEvent>());
      expect(back.startsAt, original.startsAt);
      expect(back.remindMinutes, 30);
    });
    test('vụ và tin nhắn', () {
      final c = WorkCase.fromMap({
        'id': 'c1', 'driver': 'An', 'summary': '', 'owner': '', 'seen': false, 'eta_at': null,
        'submitted_at': null, 'closed_at': '2026-12-20T03:00:00Z', 'created_at': '2026-12-19T03:00:00Z',
      });
      expect(c.isOpen, isFalse);
      expect(c.copyWith(clearClosed: true).isOpen, isTrue);
      expect(c.toMap()['closed_at'], '2026-12-20T03:00:00.000Z');
      final m = CaseMessage.fromMap({'id': 'm', 'case_id': 'c1', 'source': 'Quo', 'body': 'hi', 'received_at': '2026-12-19T03:00:00Z'});
      expect(m.toMap()['case_id'], 'c1');
    });
    test('nhãn Ưu tiên theo từ khóa', () {
      WorkCase make(String body) => WorkCase(id: 'a', driver: 'A', createdAt: day, messages: [CaseMessage(source: 'Quo', body: body, receivedAt: day)]);
      expect(make('There was an ACCIDENT on I-5').isPriority, isTrue);
      expect(make('Running late').isPriority, isFalse);
    });
  });

  group('đọc ETA', () {
    final received = DateTime(2026, 12, 21, 14, 0);

    test('ETA in 25 minutes', () {
      final o = etaOptions('Tow truck ETA in 25 minutes', received);
      expect(o.single.at, DateTime(2026, 12, 21, 14, 25));
    });
    test('ETA 18:30', () {
      expect(etaOptions('ETA 18:30 at dock', received).single.at, DateTime(2026, 12, 21, 18, 30));
    });
    test('ETA 6:30 PM', () {
      expect(etaOptions('ETA 6:30 PM', received).single.at, DateTime(2026, 12, 21, 18, 30));
    });
    test('12:15 AM là 00:15', () {
      expect(etaOptions('ETA 12:15 AM', DateTime(2026, 12, 21, 23, 0)).single.at, DateTime(2026, 12, 22, 0, 15));
    });
    test('giờ đã qua trong ngày hiểu là hôm sau', () {
      expect(etaOptions('ETA 09:00', received).single.at, DateTime(2026, 12, 22, 9, 0));
    });
    test('có múi giờ khác thì không tự đoán', () {
      final o = etaOptions('ETA 6:30 PM PT', received).single;
      expect(o.at, isNull);
      expect(o.zone, 'PT');
      expect(o.clock, '18:30');
    });
    test('không có ETA hoặc giờ vô lý thì không đề xuất', () {
      expect(etaOptions('Please call me at 18:30', received), isEmpty);
      expect(etaOptions('ETA 25:99', received), isEmpty);
    });
  });

  group('nhắc lịch', () {
    final now = DateTime(2026, 12, 21, 12);
    test('chỉ lấy 60 mốc gần nhất, đã sắp theo giờ', () {
      final items = [for (var i = 0; i < 100; i++) item('L$i', DateTime(2026, 12, 22).add(Duration(hours: i)), DateTime(2026, 12, 22).add(Duration(hours: i + 1)), remind: 5)];
      final list = upcomingReminders(items.reversed.toList(), [], now);
      expect(list.length, 60);
      expect(list.first.title, 'L0');
    });
    test('bỏ mốc đã qua, bỏ lịch không nhắc, bỏ ETA của vụ đã đóng', () {
      final items = [
        item('Đã qua', DateTime(2026, 12, 21, 11), DateTime(2026, 12, 21, 12), remind: 0),
        item('Không nhắc', DateTime(2026, 12, 22, 8), DateTime(2026, 12, 22, 9)),
        item('Có nhắc', DateTime(2026, 12, 22, 8), DateTime(2026, 12, 22, 9), remind: 15),
      ];
      final cases = [
        WorkCase(id: '1', driver: 'Mở', createdAt: now, etaAt: DateTime(2026, 12, 21, 15)),
        WorkCase(id: '2', driver: 'Đóng', createdAt: now, etaAt: DateTime(2026, 12, 21, 16), closedAt: now),
      ];
      final list = upcomingReminders(items, cases, now);
      expect(list.map((r) => r.title), ['ETA của Mở', 'Có nhắc']);
      expect(list.last.at, DateTime(2026, 12, 22, 7, 45));
    });
  });
}
