// Hàm dùng chung cho các test giao diện của đợt 2.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/data/memory_store.dart';
import 'package:yui_lich/main.dart';
import 'package:yui_lich/services/assistant.dart';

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

/// Vuốt ngang trên danh sách ngày, bắt đầu sát mép trái để không trúng nút nổi.
Future<void> swipeDay(WidgetTester tester, {required bool next}) async {
  final y = tester.getCenter(find.text('Không có lịch trong ngày này').first).dy;
  await tester.flingFrom(Offset(next ? 120 : 30, y), Offset(next ? -100 : 300, 0), 1500);
}
