// Test giao diện mới của màn Lịch (cả màn): nút "+" duy nhất và bảng 2 lựa chọn, lịch tháng thu gọn, vạch "bây giờ", lời chào, đệm dưới.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chuc_nang/b_lich/screens/day_timeline.dart';
import 'package:yui_lich/chung/theme.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  testWidgets('chỉ còn một nút "+"; bấm thì hiện bảng có 2 lựa chọn kèm mô tả', (t) async {
    await pumpApp(t, MemoryStore());
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.byTooltip('Thêm'), findsOneWidget);
    expect(find.byTooltip('Nhờ Yui soạn lịch'), findsNothing);
    await t.tap(find.byTooltip('Thêm'));
    await t.pumpAndSettle();
    expect(find.text('Thêm lịch'), findsOneWidget);
    expect(find.text('Nhờ Yui'), findsOneWidget);
    expect(find.textContaining('Điền tên, giờ'), findsOneWidget);
    expect(find.textContaining('Yui soạn lịch giúp'), findsOneWidget);
    expect(find.byIcon(Icons.edit_calendar), findsOneWidget);
    expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('chọn "Thêm lịch" mở form, chọn "Nhờ Yui" mở màn trợ lý', (t) async {
    await pumpApp(t, MemoryStore());
    await openAddSheet(t, 'Thêm lịch');
    expect(find.byKey(const Key('title')), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await openAddSheet(t, 'Nhờ Yui');
    expect(find.byKey(const Key('assistantInput')), findsOneWidget);
  });

  testWidgets('bảng "+" ở bề rộng 360, chữ x2: đủ 2 lựa chọn, không tràn', (t) async {
    await pumpApp(t, MemoryStore(), textScale: 2);
    await t.tap(find.byTooltip('Thêm'));
    await t.pumpAndSettle();
    expect(find.text('Thêm lịch'), findsOneWidget);
    expect(find.text('Nhờ Yui'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('lịch tháng: mặc định một tuần, tay cầm mở cả tháng, vuốt lên thu lại; không còn nút Tuần/Tháng', (t) async {
    await pumpApp(t, MemoryStore());
    expect(find.byType(SegmentedButton<bool>), findsNothing);
    expect(find.byKey(const Key('weekRow')), findsOneWidget);
    await t.tap(find.byKey(const Key('monthHandle')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('monthGrid')), findsOneWidget);
    await t.fling(find.text('15'), const Offset(0, -150), 1000);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('weekRow')), findsOneWidget);
  });

  testWidgets('vuốt ngang trên hàng ngày sang tuần sau, tiêu đề tháng đổi theo khi sang tháng khác', (t) async {
    await pumpApp(t, MemoryStore());
    final now = DateTime.now();
    await t.fling(find.byKey(const Key('weekRow')), const Offset(-250, 0), 1500);
    await t.pumpAndSettle();
    final next = DateTime(now.year, now.month, now.day + 7);
    expect(find.text(heading(next)), findsOneWidget);
    expect(find.text('Tháng ${next.month}, ${next.year}'), findsOneWidget);
    await t.fling(find.byKey(const Key('weekRow')), const Offset(250, 0), 1500);
    await t.pumpAndSettle();
    expect(find.text(heading(now)), findsOneWidget);
  });

  testWidgets('vạch "bây giờ" có khi xem hôm nay, mất khi sang ngày khác', (t) async {
    final store = MemoryStore();
    await store.addSchedules([plain('Việc hôm nay', 0), plain('Việc ngày mai', 1)]);
    await pumpApp(t, store);
    expect(find.byKey(const Key('nowLine')), findsOneWidget);
    await t.tap(find.byTooltip('Tuần sau'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('nowLine')), findsNothing);
    await t.tap(find.text('Hôm nay'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('nowLine')), findsOneWidget);
  });

  testWidgets('"Chào {tên}" nằm ngay trên tiêu đề tháng', (t) async {
    await pumpApp(t, MemoryStore(withSample: true));
    final greeting = t.getTopLeft(find.byKey(const Key('greeting'))).dy;
    final month = t.getTopLeft(find.textContaining('Tháng ${DateTime.now().month},')).dy;
    expect(greeting, lessThan(month));
  });

  testWidgets('mỗi loại lịch hiện đúng màu và icon trên trục thời gian', (t) async {
    final store = MemoryStore();
    await store.addSchedules([
      for (final (i, k) in ScheduleKind.values.indexed) ScheduleItem.create(k, title: 'Mục ${k.name}', startsAt: day(1, 8 + i * 2), endsAt: day(1, 9 + i * 2)),
    ]);
    await pumpApp(t, store);
    await swipeDay(t, next: true); // sang ngày mai
    await t.pumpAndSettle();
    expect(find.text(heading(day(1))), findsOneWidget);
    for (final k in ScheduleKind.values) {
      final badge = find.descendant(of: find.byType(DayTimeline), matching: find.byWidgetPredicate((w) => w is KindBadge && w.kind == k));
      expect(badge, findsOneWidget, reason: k.name);
      final box = t.widget<Container>(find.descendant(of: badge, matching: find.byType(Container)).first);
      expect((box.decoration as BoxDecoration).color, KindStyle.of(Brightness.light, k).accent);
    }
  });

  testWidgets('nút "+" không che lịch cuối danh sách', (t) async {
    final store = MemoryStore();
    await store.addSchedules([for (var i = 0; i < 8; i++) plain('Mục $i', 0, h: 8 + i)]);
    await pumpApp(t, store);
    await t.drag(find.byType(ListView).first, const Offset(0, -3000));
    await t.pumpAndSettle();
    final fab = t.getRect(find.byType(FloatingActionButton));
    final last = t.getRect(find.text('Mục 7'));
    expect(last.bottom, lessThanOrEqualTo(fab.top + 1));
  });
}
