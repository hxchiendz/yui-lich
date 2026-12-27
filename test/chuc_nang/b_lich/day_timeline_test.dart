// Test trục thời gian trong ngày: vạch "bây giờ" (có khi xem hôm nay, không có ngày khác), dòng "Rảnh …", ca qua đêm, lịch đã qua mờ đi, chiều cao theo thời lượng.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/holiday.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chuc_nang/b_lich/screens/day_timeline.dart';

final today = DateTime(2026, 12, 26);
final now = DateTime(2026, 12, 26, 14, 0);

ScheduleItem item(String title, int sh, int sm, int eh, int em, {ScheduleKind kind = ScheduleKind.study, int endDay = 26, String? series, int? remind}) =>
    ScheduleItem.create(kind, title: title, startsAt: DateTime(2026, 12, 26, sh, sm), endsAt: DateTime(2026, 12, endDay, eh, em), seriesId: series, remindMinutes: remind);

Widget timeline(List<ScheduleItem> items, {DateTime? day, Holiday? holiday}) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: DayTimeline(day: day ?? today, items: items, now: now, holiday: holiday, onOpen: (_) {}))),
    );

void main() {
  const nowLine = Key('nowLine');

  testWidgets('xem hôm nay: có vạch "bây giờ" giữa lịch đã qua và lịch sắp tới, ghi giờ hiện tại', (t) async {
    await t.pumpWidget(timeline([item('Sáng', 8, 0, 9, 0), item('Chiều', 16, 0, 17, 0)]));
    expect(find.byKey(nowLine), findsOneWidget);
    expect(find.text('14:00'), findsOneWidget);
    final y = t.getCenter(find.byKey(nowLine)).dy;
    expect(y, greaterThan(t.getCenter(find.text('Sáng')).dy));
    expect(y, lessThan(t.getCenter(find.text('Chiều')).dy));
  });

  testWidgets('xem ngày khác: không có vạch "bây giờ"', (t) async {
    await t.pumpWidget(timeline([item('Sáng', 8, 0, 9, 0)], day: DateTime(2026, 12, 27)));
    expect(find.byKey(nowLine), findsNothing);
  });

  testWidgets('đang diễn ra: vạch nằm cạnh đúng thẻ đó, không đè lên thẻ hay giờ, không thêm vạch thứ hai', (t) async {
    await t.pumpWidget(timeline([item('Đang học', 13, 0, 15, 0), item('Sau đó', 16, 0, 17, 0)]));
    expect(find.byKey(nowLine), findsOneWidget);
    final card = t.getRect(find.text('Đang học'));
    final y = t.getCenter(find.byKey(nowLine)).dy;
    expect(y, greaterThan(card.top - 20)); // nằm trong khoảng thẻ đang diễn ra
    expect(y, lessThan(t.getCenter(find.text('Sau đó')).dy));
    final line = t.getRect(find.byKey(nowLine));
    expect(line.right, lessThanOrEqualTo(t.getRect(find.byType(Card).first).left + 4)); // Card có lề 4
    expect(line.overlaps(t.getRect(find.text('13:00'))), false);
    expect(line.overlaps(t.getRect(find.text('15:00'))), false);
  });

  testWidgets('mọi lịch đã qua: vạch nằm cuối danh sách', (t) async {
    await t.pumpWidget(timeline([item('Sáng', 8, 0, 9, 0)]));
    expect(t.getCenter(find.byKey(nowLine)).dy, greaterThan(t.getCenter(find.text('Sáng')).dy));
  });

  testWidgets('dòng "Rảnh …": cách nhau ≥ 30 phút thì hiện, ngắn hơn thì không', (t) async {
    await t.pumpWidget(timeline([item('A', 8, 0, 9, 0), item('B', 10, 30, 11, 0), item('C', 11, 20, 12, 0), item('D', 12, 30, 13, 0)]));
    expect(find.text('Rảnh 1 giờ 30 phút'), findsOneWidget); // A → B
    expect(find.text('Rảnh 20 phút'), findsNothing); // B → C chỉ cách 20 phút
    expect(find.text('Rảnh 30 phút'), findsOneWidget); // C kết thúc 12:00 → D 12:30: đúng 30 phút
    expect(find.textContaining('Rảnh'), findsNWidgets(2));
  });

  testWidgets('lịch bao trùm nhau không tạo dòng "Rảnh" sai', (t) async {
    await t.pumpWidget(timeline([item('Dài', 8, 0, 12, 0), item('Ngắn', 9, 0, 10, 0), item('Sau', 12, 10, 13, 0)]));
    expect(find.textContaining('Rảnh'), findsNothing); // sau "Dài" (tới 12:00) chỉ cách 10 phút
  });

  testWidgets('ca qua đêm ghi "→ 06:00 hôm sau"; lịch lặp có icon lặp, có nhắc có icon chuông', (t) async {
    await t.pumpWidget(timeline([item('Ca đêm', 21, 0, 6, 0, kind: ScheduleKind.shift, endDay: 27, series: 's', remind: 15)]));
    expect(find.text('Ca làm · → 06:00 hôm sau'), findsOneWidget);
    expect(find.byIcon(Icons.repeat), findsOneWidget);
    expect(find.byIcon(Icons.notifications_active_outlined), findsOneWidget);
  });

  testWidgets('lịch đã qua mờ đi, lịch chưa qua rõ nét', (t) async {
    await t.pumpWidget(timeline([item('Đã qua', 8, 0, 9, 0), item('Sắp tới', 16, 0, 17, 0)]));
    double opacityOf(String title) => t.widget<Opacity>(find.ancestor(of: find.text(title), matching: find.byType(Opacity)).first).opacity;
    expect(opacityOf('Đã qua'), lessThan(1));
    expect(opacityOf('Sắp tới'), 1);
  });

  testWidgets('thẻ cao theo thời lượng, có chặn dưới và chặn trên', (t) async {
    expect(cardMinHeight(item('a', 8, 0, 8, 30)), 72); // ngắn: chặn dưới
    expect(cardMinHeight(item('b', 8, 0, 10, 0)), greaterThan(cardMinHeight(item('c', 8, 0, 9, 0)))); // dài hơn thì cao hơn
    expect(cardMinHeight(item('d', 8, 0, 20, 0)), 160); // rất dài: chặn trên
    await t.pumpWidget(timeline([item('Ngắn', 8, 0, 9, 0), item('Dài', 10, 0, 14, 0)]));
    expect(t.getSize(find.byType(Card).last).height, greaterThan(t.getSize(find.byType(Card).first).height));
  });

  testWidgets('màn trống có câu hướng dẫn; ngày lễ có dòng riêng', (t) async {
    await t.pumpWidget(timeline(const [], holiday: Holiday(date: '2026-12-26', localName: 'Ngày thử', name: 'Test')));
    expect(find.text('Ngày này trống. Bấm + để thêm, hoặc Nhờ Yui xếp lịch.'), findsOneWidget);
    expect(find.text('🎉 Ngày thử'), findsOneWidget);
    expect(find.byKey(nowLine), findsNothing);
  });

  testWidgets('bề rộng 360, chữ x2, tên rất dài: không tràn', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 780);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await t.pumpWidget(timeline([item('Một cái tên môn học rất rất dài ' * 4, 13, 0, 15, 0), item('Ca đêm', 21, 0, 6, 0, kind: ScheduleKind.shift, endDay: 27, series: 's', remind: 15)]));
    expect(t.takeException(), isNull);
  });
}
