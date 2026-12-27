// Test hàm thuần yuiSays: các luật Yui nói, kể cả ngày lễ.
import 'package:flutter_test/flutter_test.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/holiday.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chuc_nang/b_lich/yui_says.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  group('yuiSays', () {
    final now = t(21, 10, 0); // thứ Hai
    final today = t(21, 0, 0);

    test('1. đang diễn ra', () {
      expect(yuiSays([study('Mạng máy tính', t(21, 9, 0), t(21, 11, 0))], today, now), 'Bạn đang có Mạng máy tính tới 11:00 nè.');
    });

    test('1. ca qua đêm bắt đầu từ hôm qua vẫn đang diễn ra', () {
      expect(yuiSays([ExamEvent(title: 'Ca đêm', startsAt: t(20, 21, 0), endsAt: t(21, 11, 0))], today, now), 'Bạn đang có Ca đêm tới 11:00 nè.');
    });

    test('2. bắt đầu trong 60 phút (mốc 60 tính, 61 thì không)', () {
      expect(yuiSays([study('Họp nhóm', t(21, 10, 20), t(21, 11, 0))], today, now), 'Còn 20 phút nữa là tới Họp nhóm đó!');
      expect(yuiSays([study('Họp nhóm', t(21, 11, 0), t(21, 12, 0))], today, now), 'Còn 60 phút nữa là tới Họp nhóm đó!');
      expect(yuiSays([study('Họp nhóm', t(21, 11, 1), t(21, 12, 0))], today, now), isNot(contains('phút nữa')));
    });

    test('5. xem ngày khác: có thi, có lịch, rảnh', () {
      final friday = t(25, 0, 0);
      expect(yuiSays([exam('Cơ sở dữ liệu', t(25, 9, 20), t(25, 11, 35))], friday, now), 'Thứ 6 bạn có thi Cơ sở dữ liệu lúc 09:20, ôn bài nha!');
      expect(yuiSays([study('A', t(25, 13, 0), t(25, 14, 0)), study('B', t(25, 7, 0), t(25, 8, 0))], friday, now), 'Thứ 6 bạn có 2 lịch, sớm nhất lúc 07:00.');
      expect(yuiSays([], friday, now), 'Thứ 6 bạn rảnh.');
      expect(yuiSays([], t(27, 0, 0), now), 'Chủ nhật bạn rảnh.');
    });

    test('5. thứ tự ưu tiên: đang diễn ra và sắp bắt đầu thắng việc xem ngày khác', () {
      final busy = [study('Mạng máy tính', t(21, 9, 0), t(21, 11, 0))];
      expect(yuiSays(busy, t(25, 0, 0), now), contains('đang có'));
      expect(yuiSays([study('Họp', t(21, 10, 30), t(21, 11, 0))], t(25, 0, 0), now), contains('phút nữa'));
    });

    test('6. lịch thi trong 14 ngày: hôm nay, ngày mai, n ngày', () {
      expect(yuiSays([exam('Cơ sở dữ liệu', t(24, 9, 0), t(24, 11, 0))], today, now), 'Còn 3 ngày nữa là thi Cơ sở dữ liệu, ôn bài nha!');
      expect(yuiSays([exam('Toán', t(21, 15, 0), t(21, 17, 0))], today, now), 'Hôm nay thi Toán lúc 15:00, cố lên nha!');
      expect(yuiSays([exam('Toán', t(22, 7, 0), t(22, 9, 0))], today, now), 'Ngày mai thi Toán, ôn bài nha!');
      expect(yuiSays([exam('Toán', t(4, 9, 0, month: 1).copyWith(year: 2027), t(4, 11, 0, month: 1).copyWith(year: 2027))], today, now), contains('Còn 14 ngày'));
      expect(yuiSays([exam('Toán', t(5, 9, 0, month: 1).copyWith(year: 2027), t(5, 11, 0, month: 1).copyWith(year: 2027))], today, now), 'Hôm nay bạn rảnh, nghỉ ngơi chút nha.'); // 15 ngày: chưa nhắc
    });

    test('6. mốc nửa đêm: tính theo ngày trên lịch, không theo 24 giờ', () {
      final late = t(21, 23, 0);
      expect(yuiSays([exam('Toán', t(22, 7, 0), t(22, 9, 0))], today, late), 'Ngày mai thi Toán, ôn bài nha!'); // chỉ cách 8 giờ
      expect(yuiSays([exam('Toán', t(23, 7, 0), t(23, 9, 0))], today, late), 'Còn 2 ngày nữa là thi Toán, ôn bài nha!'); // cách 32 giờ
      final justBefore = t(21, 23, 59);
      expect(yuiSays([study('Ca sớm', t(22, 0, 30), t(22, 2, 0))], today, justBefore), 'Còn 31 phút nữa là tới Ca sớm đó!');
      final justAfter = t(22, 0, 1);
      expect(yuiSays([exam('Toán', t(22, 23, 0), t(22, 23, 30))], t(22, 0, 0), justAfter), 'Hôm nay thi Toán lúc 23:00, cố lên nha!');
    });

    test('7. hôm nay còn lịch', () {
      expect(yuiSays([study('Lập trình', t(21, 12, 30), t(21, 14, 45)), study('Họp', t(21, 16, 0), t(21, 17, 0))], today, now), 'Hôm nay còn 2 lịch, kế tiếp là Lập trình lúc 12:30.');
    });

    test('8. rảnh', () {
      expect(yuiSays([], today, now), 'Hôm nay bạn rảnh, nghỉ ngơi chút nha.');
      expect(yuiSays([study('Đã xong', t(21, 7, 0), t(21, 8, 0))], today, now), 'Hôm nay bạn rảnh, nghỉ ngơi chút nha.');
    });
  });

  group('Yui nói ngày lễ', () {
    final now = DateTime(2026, 4, 29, 8); // mai là 30/4
    final hol = [const Holiday(date: '2026-04-30', localName: 'Ngày Giải phóng miền Nam', name: 'x')];
    test('mai là ngày lễ', () => expect(yuiSays([], DateTime(2026, 4, 29), now, holidays: hol), 'Mai là Ngày Giải phóng miền Nam nè!'));
    test('đang diễn ra và trong 60 phút vẫn nói trước', () {
      expect(yuiSays([item('Toán', DateTime(2026, 4, 29, 7))], now, now, holidays: hol), contains('đang có Toán'));
      expect(yuiSays([item('Toán', DateTime(2026, 4, 29, 8, 30))], now, now, holidays: hol), contains('30 phút nữa'));
    });
    test('đứng trước luật còn lại và không có ngày lễ thì như cũ', () {
      expect(yuiSays([item('Thi', DateTime(2026, 5, 3, 7), kind: ScheduleKind.exam)], now, now, holidays: hol), startsWith('Mai là'));
      expect(yuiSays([], now, now), 'Hôm nay bạn rảnh, nghỉ ngơi chút nha.');
    });
    test('ngày lễ ở 2 ngày nữa chưa nhắc', () => expect(yuiSays([], now, DateTime(2026, 4, 28, 8), holidays: hol), isNot(startsWith('Mai là'))));
  });

  group('Yui nói khi xem ngày lễ', () {
    final now = DateTime(2026, 12, 28, 8); // thứ 2
    final friday = DateTime(2027, 1, 1); // thứ 6, Tết dương lịch
    final hol = [const Holiday(date: '2027-01-01', localName: 'Tết dương lịch', name: 'New Year')];

    test('ngày lễ không có lịch', () => expect(yuiSays([], friday, now, holidays: hol), 'Thứ 6 là Tết dương lịch, nghỉ ngơi nha!'));
    test('ngày lễ có 1 lịch hoặc nhiều lịch thì nêu số lịch và giờ sớm nhất', () {
      final one = [item('Toán', DateTime(2027, 1, 1, 6, 45))];
      expect(yuiSays(one, friday, now, holidays: hol), 'Thứ 6 là Tết dương lịch, nghỉ ngơi nha! Bạn có 1 lịch lúc 06:45.');
      final two = [...one, item('Anh văn', DateTime(2027, 1, 1, 9, 20))];
      expect(yuiSays(two, friday, now, holidays: hol), 'Thứ 6 là Tết dương lịch, nghỉ ngơi nha! Bạn có 2 lịch, sớm nhất lúc 06:45.');
    });
    test('đang diễn ra, sắp bắt đầu hoặc mai là lễ vẫn nói trước; ngày không phải lễ thì như cũ', () {
      expect(yuiSays([item('Toán', DateTime(2026, 12, 28, 7))], friday, now, holidays: hol), contains('đang có Toán'));
      expect(yuiSays([], friday, DateTime(2026, 12, 31, 9), holidays: hol), 'Mai là Tết dương lịch nè!');
      expect(yuiSays([], DateTime(2026, 12, 31), now, holidays: hol), 'Thứ 5 bạn rảnh.');
    });
    test('đang xem đúng hôm nay là lễ thì không dùng luật này', () {
      expect(yuiSays([], friday, DateTime(2027, 1, 1, 10), holidays: hol), 'Hôm nay bạn rảnh, nghỉ ngơi chút nha.');
    });
  });
}
