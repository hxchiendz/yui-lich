// Test thẻ Bây giờ / Tiếp theo: đang diễn ra có thanh tiến độ, sắp tới có "Còn …", xem ngày khác chỉ còn Yui và câu nói.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chuc_nang/b_lich/screens/now_card.dart';
import 'package:yui_lich/chung/ui.dart';

final now = DateTime(2026, 12, 26, 14, 0);
ScheduleItem at(String title, int sh, int sm, int eh, int em, {String place = ''}) =>
    ScheduleItem.create(ScheduleKind.study, title: title, place: place, startsAt: DateTime(2026, 12, 26, sh, sm), endsAt: DateTime(2026, 12, 26, eh, em));

Widget card(List<ScheduleItem> items, {bool showInfo = true, ValueChanged<ScheduleItem>? onOpen}) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: NowCard(items: items, now: now, showInfo: showInfo, says: 'Câu của Yui', look: Offset.zero, blinking: false, onOpen: onOpen ?? (_) {}))),
    );

void main() {
  test('fmtDuration: phút, giờ, giờ + phút, ngày', () {
    expect(fmtDuration(const Duration(seconds: 20)), 'dưới 1 phút');
    expect(fmtDuration(const Duration(minutes: 25)), '25 phút');
    expect(fmtDuration(const Duration(minutes: 60)), '1 giờ');
    expect(fmtDuration(const Duration(minutes: 90)), '1 giờ 30 phút');
    expect(fmtDuration(const Duration(days: 3, hours: 2)), '3 ngày');
  });

  test('currentItem / nextItem chọn đúng lịch', () {
    final a = at('A', 13, 0, 15, 0), b = at('B', 16, 0, 17, 0), c = at('C', 18, 0, 19, 0);
    expect(currentItem([b, a, c], now), a);
    expect(nextItem([b, a, c], now), b);
    expect(currentItem([b, c], now), isNull);
    expect(nextItem([a], now), isNull);
  });

  testWidgets('đang diễn ra: nhãn, tên, giờ, phòng, thanh tiến độ đúng tỉ lệ và "Còn …"', (t) async {
    await t.pumpWidget(card([at('Lập trình', 13, 0, 15, 0, place: 'A2-301'), at('Họp', 16, 0, 17, 0)])); // 14:00 là giữa 13:00–15:00
    expect(find.text('Đang diễn ra'), findsOneWidget);
    expect(find.text('Lập trình'), findsOneWidget);
    expect(find.text('13:00–15:00 · A2-301'), findsOneWidget);
    expect(t.widget<LinearProgressIndicator>(find.byKey(const Key('progress'))).value, closeTo(.5, .001));
    expect(find.text('Còn 1 giờ'), findsOneWidget);
    expect(find.text('Câu của Yui'), findsOneWidget);
  });

  testWidgets('sắp tới: "Tiếp theo", giờ và "Còn 25 phút", không có thanh tiến độ', (t) async {
    await t.pumpWidget(card([at('Họp nhóm', 14, 25, 15, 0)]));
    expect(find.text('Tiếp theo'), findsOneWidget);
    expect(find.text('Còn 25 phút'), findsOneWidget);
    expect(find.byKey(const Key('progress')), findsNothing);
  });

  testWidgets('không còn lịch nào: báo chưa có lịch sắp tới', (t) async {
    await t.pumpWidget(card([at('Đã xong', 8, 0, 9, 0)]));
    expect(find.text('Chưa có lịch sắp tới'), findsOneWidget);
  });

  testWidgets('bong bóng Yui nằm dưới, tên lịch có bề ngang rộng', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 780);
    addTearDown(t.view.reset);
    await t.pumpWidget(card([at('Lập trình trên thiết bị di động', 16, 0, 17, 0)]));
    expect(t.getTopLeft(find.text('Câu của Yui')).dy, greaterThan(t.getBottomLeft(find.text('Còn 2 giờ')).dy));
    expect(t.getSize(find.text('Lập trình trên thiết bị di động')).width, greaterThan(220));
  });

  testWidgets('xem ngày khác: chỉ còn Yui và câu nói, không có Đang diễn ra / Tiếp theo', (t) async {
    await t.pumpWidget(card([at('Họp', 14, 25, 15, 0)], showInfo: false));
    expect(find.text('Câu của Yui'), findsOneWidget);
    expect(find.text('Tiếp theo'), findsNothing);
    expect(find.text('Đang diễn ra'), findsNothing);
    expect(find.text('Họp'), findsNothing);
  });

  testWidgets('chạm thẻ mở lịch đang diễn ra / sắp tới', (t) async {
    ScheduleItem? opened;
    final a = at('A', 13, 0, 15, 0);
    await t.pumpWidget(card([a], onOpen: (i) => opened = i));
    await t.tap(find.text('Đang diễn ra'));
    expect(opened, a);
  });

  testWidgets('bề rộng 360, chữ x2: không tràn', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 780);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    final long = 'Một cái tên môn học rất rất dài ' * 3;
    await t.pumpWidget(card([at(long, 13, 0, 15, 0, place: long)]));
    expect(t.takeException(), isNull);
  });
}
