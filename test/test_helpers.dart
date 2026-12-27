// Hàm và dữ liệu dùng chung cho các test (lịch mẫu, mở app 360 px, bấm theo key, giả lập trợ lý).
import 'dart:ui' show AccessibilityFeatures;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';
import 'package:yui_lich/main.dart';
import 'package:yui_lich/chuc_nang/b_lich/screens/day_timeline.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chung/ui.dart';
import 'package:yui_lich/chuc_nang/c_nho_yui/assistant.dart';

/// Plugin thông báo không có trên máy test: trả về null cho mọi lời gọi.
void mockNotifications() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('dexterous.com/flutter/local_notifications'),
    (call) async => null,
  );
}

/// Mở app với bề rộng 360 (điện thoại hẹp) và cỡ chữ [textScale].
Future<void> pumpApp(WidgetTester tester, MemoryStore store, {double textScale = 1, Assistant? assistant}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 780);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(YuiApp(store: store, assistant: assistant ?? DemoAssistant(delay: Duration.zero)));
  await tester.pumpAndSettle();
}

/// Cuộn tới khi thấy widget có [key] rồi chạm.
Future<void> tapKey(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Trợ lý giả: [handler] quyết định trả lời gì; đếm số lần được hỏi.
class FakeAssistant implements Assistant {
  FakeAssistant(this.handler);
  final Future<AssistantReply> Function(List<ChatMessage> messages, DateTime now) handler;
  int calls = 0;
  final sent = <List<ChatMessage>>[];

  @override
  Future<AssistantReply> ask(List<ChatMessage> messages, DateTime now) {
    calls++;
    sent.add(messages);
    return handler(messages, now);
  }
}

/// Cuộn danh sách của màn Lịch lên rồi chạm lịch có tên [title] (hai nút nổi ở góc dưới có thể che mục ở cuối màn).
Future<void> tapDayItem(WidgetTester tester, String title) async {
  await tester.drag(find.byType(ListView).first, const Offset(0, -300));
  await tester.pumpAndSettle();
  await tester.tap(find.text(title).last);
  await tester.pumpAndSettle();
}

/// Vuốt ngang trên trục thời gian của ngày (sát mép trái để không trúng nút "+").
Future<void> swipeDay(WidgetTester tester, {required bool next}) async {
  final y = tester.getTopLeft(find.byType(DayTimeline).first).dy + 20;
  await tester.flingFrom(Offset(next ? 120 : 30, y), Offset(next ? -100 : 300, 0), 1500);
}

ScheduleItem study(String title, DateTime s, DateTime e, {String id = '', String place = '', String note = ''}) =>
    StudyEvent(id: id, title: title, place: place, note: note, startsAt: s, endsAt: e);
ScheduleItem exam(String title, DateTime s, DateTime e) => ExamEvent(title: title, startsAt: s, endsAt: e);
DateTime t(int d, int h, int m, {int month = 12}) => DateTime(2026, month, d, h, m);

DateTime day(int offset, [int h = 0, int m = 0]) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day + offset, h, m);
}

String heading(DateTime d) => '${weekdayName(d)}, ${fmtDate(d)}';

/// Lịch tạm: ngày `offset` so với hôm nay, giờ cố định.
ScheduleItem plain(String title, int offset, {int h = 10, ScheduleKind kind = ScheduleKind.personal, String? series}) =>
    ScheduleItem.create(kind, title: title, startsAt: day(offset, h), endsAt: day(offset, h + 1), seriesId: series);

/// Bấm nút "+" rồi chọn một trong hai lựa chọn của bảng: 'Thêm lịch' hoặc 'Nhờ Yui'.
Future<void> openAddSheet(WidgetTester tester, String choice) async {
  await tester.tap(find.byTooltip('Thêm'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(choice)); // chữ lớn thì bảng phải cuộn
  await tester.pumpAndSettle();
  await tester.tap(find.text(choice));
  await tester.pumpAndSettle();
}

Future<void> addItem(WidgetTester tester, String title) async {
  await openAddSheet(tester, 'Thêm lịch');
  await tester.enterText(find.byKey(const Key('title')), title);
  await tapKey(tester, 'save');
}

ScheduleItem item(String title, DateTime start, {ScheduleKind kind = ScheduleKind.study, int? remind}) =>
    ScheduleItem.create(kind, title: title, place: 'A2-301', note: 'ghi chú', startsAt: start, endsAt: start.add(const Duration(hours: 2)), remindMinutes: remind);

/// Giả lập "giảm chuyển động" của hệ thống.
class NoMotion implements AccessibilityFeatures {
  const NoMotion();
  @override
  bool get disableAnimations => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => false;
}
