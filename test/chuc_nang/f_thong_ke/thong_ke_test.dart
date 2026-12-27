// Test thống kê tuần: thứ 2 → CN, ca qua đêm theo ngày bắt đầu, tuần trống, màn hình đổi tuần, 360 px chữ x2.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chuc_nang/f_thong_ke/models/week_stats.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  test('tuần từ thứ 2 tới hết Chủ nhật; ca qua đêm tính theo ngày bắt đầu; tuần trống', () {
    final monday = mondayOf(t(27, 15, 0)); // Chủ nhật 27/12/2026
    expect(monday, DateTime(2026, 12, 21));
    final items = [
      study('Đầu tuần', t(21, 0, 0), t(21, 1, 0)),
      study('Tối CN', t(27, 23, 0), t(28, 0, 30)),
      ScheduleItem.create(ScheduleKind.shift, title: 'Ca đêm', startsAt: t(27, 21, 0), endsAt: t(28, 6, 0)),
      study('Tuần trước', t(20, 23, 0), t(21, 1, 0)),
      study('Tuần sau', t(28, 0, 0), t(28, 1, 0)),
    ];
    final stats = statsOfWeek(items, monday);
    expect([for (final s in stats) (s.kind, s.sessions, s.minutes)], [(ScheduleKind.study, 2, 150), (ScheduleKind.shift, 1, 540)]);
    expect(statsOfWeek(items, DateTime(2027, 3, 1)), isEmpty);
    expect(fmtHours(45), '45 phút');
    expect(fmtHours(1800), '30 giờ'); // không đổi sang ngày
    expect(fmtHours(750), '12 giờ 30 phút');
  });

  testWidgets('mở từ nút trên màn Lịch, đổi tuần, chữ x2 không tràn', (tester) async {
    final store = MemoryStore();
    await store.addSchedules([plain('Hôm nay', 0, kind: ScheduleKind.study)]);
    await pumpApp(tester, store, textScale: 2);
    await tester.tap(find.byTooltip('Thống kê'));
    await tester.pumpAndSettle();
    expect(find.text('Tổng cả tuần: 1 giờ'), findsOneWidget);
    expect(find.text('1 giờ · 1 buổi'), findsOneWidget);
    await tester.tap(find.byTooltip('Tuần trước'));
    await tester.pumpAndSettle();
    expect(find.text('Tổng cả tuần: 0 phút'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Chuyên cần (cả kỳ)'), 200, scrollable: find.byType(Scrollable).last);
    expect(tester.takeException(), isNull);
  });
}
