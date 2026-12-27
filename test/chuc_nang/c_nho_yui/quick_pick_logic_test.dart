// Test hàm thuần của chọn nhanh: thứ tự bước, tính ngày T2…CN, qua đêm, câu ghép, Quay lại / Làm lại.
import 'package:flutter_test/flutter_test.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chuc_nang/c_nho_yui/quick_pick.dart';

import '../../test_helpers.dart';

void main() {
  final friday = DateTime(2027, 1, 1); // thứ 6
  QuickPick base() => const QuickPick().withKind(ScheduleKind.study).withName('Toán').withDay(friday);

  test('đủ 7 bước đúng thứ tự (giờ tay thì có bước kéo dài)', () {
    var p = const QuickPick();
    final seen = <PickStep>[];
    final answers = <QuickPick Function(QuickPick)>[
      (p) => p.withKind(ScheduleKind.shift),
      (p) => p.withName('Ca tối'),
      (p) => p.withDay(friday),
      (p) => p.withStart(21 * 60),
      (p) => p.withLength(120),
      (p) => p.withPlace('Quận 1'),
      (p) => p.withRemind(30),
      (p) => p.withRepeat(4),
    ];
    for (final a in answers) {
      seen.add(p.next!);
      p = a(p);
    }
    expect(seen, PickStep.values);
    expect([for (final s in seen) stepNumber(s)], [1, 1, 2, 3, 4, 5, 6, 7]);
    expect(p.next, isNull);
    expect(p.message, isNotNull);
  });

  test('chọn tiết thì có giờ kết thúc và bỏ bước kéo dài', () {
    final p = base().withPeriod('1-3');
    expect(p.next, PickStep.place);
    expect(p.startAt, DateTime(2027, 1, 1, 6, 45));
    expect(p.endAt, DateTime(2027, 1, 1, 9, 0));
  });

  test('21:00 + 9 tiếng là kết thúc hôm sau; "Tới giờ" 06:00 cũng vậy; trùng giờ bắt đầu thì bỏ qua', () {
    final a = base().withStart(21 * 60).withLength(9 * 60);
    expect(a.endsNextDay, isTrue);
    expect(a.endAt, DateTime(2027, 1, 2, 6, 0));
    final b = base().withStart(21 * 60).withUntil(6 * 60);
    expect(b.durationMin, 9 * 60);
    expect(b.endsNextDay, isTrue);
    expect(b.summary, contains('21:00–06:00 (hôm sau)'));
    expect(base().withStart(60).withLength(60).endsNextDay, isFalse);
    final same = base().withStart(21 * 60);
    expect(identical(same.withUntil(21 * 60), same), isTrue);
  });

  test('hôm nay thứ 3 chọn T2 thì ra T2 tuần sau; chọn T6 thì tuần này; chọn T3 là hôm nay', () {
    final tue = DateTime(2026, 12, 29, 15, 30); // thứ 3
    expect(weekdayDate(tue, DateTime.monday), DateTime(2027, 1, 4));
    expect(weekdayDate(tue, DateTime.friday), DateTime(2027, 1, 1));
    expect(weekdayDate(tue, DateTime.tuesday), DateTime(2026, 12, 29));
    final picks = dayPicks(tue);
    expect(picks.map((e) => e.$1), ['Hôm nay', 'Mai', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN']);
    expect(picks[1].$2, DateTime(2026, 12, 30));
  });

  test('tóm tắt cập nhật dần và câu ghép có "từ … tới …"', () {
    var p = const QuickPick();
    expect(p.summary, '');
    p = p.withKind(ScheduleKind.study);
    expect(p.summary, 'Lịch học');
    p = base().withPeriod('1-3').withPlace('A2-301').withRemind(15).withRepeat(10);
    expect(p.summary, 'Lịch học Toán · T6 01/01 · 06:45–09:00 · A2-301 · nhắc 15 phút · lặp 10 tuần');
    expect(p.message, 'Xếp lịch học Toán vào Thứ 6, ngày 01/01/2027, từ 06:45 tới 09:00, ở A2-301, nhắc trước 15 phút, lặp hằng tuần trong 10 tuần.');
    final night = const QuickPick().withKind(ScheduleKind.shift).withName('Ca tối').withDay(friday).withStart(21 * 60).withLength(540).withPlace('').withRemind(null).withRepeat(1);
    expect(night.message, 'Xếp ca làm Ca tối vào Thứ 6, ngày 01/01/2027, từ 21:00 tới 06:00 ngày hôm sau, không cần nhắc, không lặp.');
    expect(base().message, isNull); // chưa đủ bước
  });

  test('Quay lại bỏ lựa chọn cuối, Làm lại xóa hết', () {
    final p = base().withPeriod('4-6');
    expect(p.back().next, PickStep.start);
    expect(p.back().period, isNull);
    expect(const QuickPick().back().isEmpty, isTrue);
    expect(p.back().back().back().next, PickStep.name);
    expect(const QuickPick().next, PickStep.kind);
  });

  test('tên và địa điểm gần đây: tối đa 4, không trùng, mới nhất trước, đúng loại', () {
    final items = [
      for (var i = 1; i <= 6; i++) study('Môn $i', t(i, 7, 0), t(i, 9, 0), place: 'P$i'),
      study('Môn 6', t(10, 7, 0), t(10, 9, 0), place: 'P6'),
      exam('Thi cuối kỳ', t(12, 7, 0), t(12, 9, 0)),
    ];
    expect(recentValues(items, (i) => i.title, kind: ScheduleKind.study), ['Môn 6', 'Môn 5', 'Môn 4', 'Môn 3']);
    expect(recentValues(items, (i) => i.title, kind: ScheduleKind.exam), ['Thi cuối kỳ']);
    expect(recentValues(items, (i) => i.place), ['P6', 'P5', 'P4', 'P3']); // lịch thi không có phòng thì bỏ
  });

  test('Yui hỏi lại: hiện bước đầu tiên chưa chọn; đủ rồi thì đoán theo câu hỏi, không đoán được thì bước 4', () {
    expect(stepForQuestion('Bạn học môn gì?', const QuickPick().withKind(ScheduleKind.study)), PickStep.name);
    final full = base().withPeriod('1-3').withPlace('').withRemind(null).withRepeat(1);
    expect(stepForQuestion('Bạn học ở đâu?', full), PickStep.place);
    expect(stepForQuestion('Yui chưa hiểu lắm.', full), PickStep.length);
  });
}
