// Test nhập thời khóa biểu từ ảnh: toJson có ảnh, chọn ảnh bằng bản giả, ảnh giữ trong lịch sử, DEMO ra thẻ, ảnh quá lớn.
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:file_selector/file_selector.dart' show XFile;
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/chuc_nang/c_nho_yui/assistant.dart';
import 'package:yui_lich/chuc_nang/c_nho_yui/image_pick.dart';
import 'package:yui_lich/chuc_nang/c_nho_yui/screens/assistant_screen.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';

import '../../test_helpers.dart';

/// PNG 1×1 thật.
final png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  test('toJson gửi image khi có, đúng loại ảnh', () {
    expect(const ChatMessage(true, 'a').toJson().containsKey('image'), false);
    expect(ChatMessage(true, 'a', image: ChatImage(png)).toJson()['image'], {'mimeType': 'image/png', 'data': base64Encode(png)});
    expect(ChatImage(Uint8List.fromList([0xff, 0xd8, 0xff])).mimeType, 'image/jpeg');
    expect(ChatImage(Uint8List.fromList(ascii.encode('RIFF0000WEBPVP8 '))).mimeType, 'image/webp');
  });

  test('DEMO: tin có ảnh thì ra 6 thẻ theo thời khóa biểu mẫu, đúng thứ và tiết', () async {
    final now = DateTime(2026, 12, 27, 10); // Chủ nhật
    final reply = await DemoAssistant(delay: Duration.zero).ask([ChatMessage(true, 'nhập', image: ChatImage(png))], now);
    expect([for (final p in reply.proposals) (p.item.startsAt.weekday, p.item.startsAt.hour, p.weeks)], [(1, 6, 10), (2, 12, 10), (4, 9, 10), (4, 12, 10), (6, 6, 10), (6, 9, 10)]);
    expect(reply.proposals.every((p) => p.item.startsAt.isAfter(now)), true);
  });

  Future<void> open(WidgetTester t, Assistant assistant, Uint8List bytes, {double scale = 1, String row = 'Chọn ảnh từ thư viện', Future<ChatImage?> Function(ImageFrom)? pick}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 780);
    t.platformDispatcher.textScaleFactorTestValue = scale;
    t.platformDispatcher.accessibilityFeaturesTestValue = const NoMotion();
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await t.pumpWidget(MaterialApp(home: AssistantScreen(store: MemoryStore(), assistant: assistant, existing: const [], pickImage: pick ?? (_) async => ChatImage(bytes))));
    await t.tap(find.byKey(const Key('addImage')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text(row)); // chữ lớn thì bảng chọn phải cuộn
    await t.pumpAndSettle();
    await t.tap(find.text(row));
    await t.pumpAndSettle();
  }

  testWidgets('chọn ảnh: điền sẵn câu nhờ, gửi kèm ảnh, lượt hỏi lại sau vẫn có ảnh', (t) async {
    final assistant = FakeAssistant((m, now) async => const AssistantReply('Ngày học cuối là khi nào?', []));
    await open(t, assistant, png);
    expect(t.widget<TextField>(find.byKey(const Key('assistantInput'))).controller!.text, 'Nhập thời khóa biểu trong ảnh, ngày học cuối là ');
    expect(find.bySemanticsLabel('Ảnh thời khóa biểu'), findsOneWidget);
    await t.tap(find.byKey(const Key('send')));
    await t.pumpAndSettle();
    expect(assistant.sent.single.single.image!.bytes, png);
    expect(find.byTooltip('Bỏ ảnh'), findsNothing);
    await t.enterText(find.byKey(const Key('assistantInput')), '30/5');
    await t.tap(find.byKey(const Key('send')));
    await t.pumpAndSettle();
    expect(assistant.sent.last.first.image!.bytes, png);
    expect(assistant.sent.last.last.image, isNull);
  });

  testWidgets('gửi lỗi thì ảnh và câu vẫn còn; 360 px chữ x2 không tràn', (t) async {
    final assistant = FakeAssistant((m, now) async => throw const AssistantException('Mất mạng'));
    await open(t, assistant, png, scale: 2);
    await t.tap(find.byKey(const Key('send')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('assistantError')), findsOneWidget);
    expect(find.byTooltip('Bỏ ảnh'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('ảnh quá lớn thì báo, không đính kèm', (t) async {
    await open(t, DemoAssistant(delay: Duration.zero), Uint8List(ChatImage.maxBytes + 1));
    expect(find.textContaining('Ảnh quá lớn'), findsOneWidget);
    expect(find.byTooltip('Bỏ ảnh'), findsNothing);
  });

  testWidgets('bảng chọn 3 dòng đúng thứ tự; thẻ gợi ý kéo thả chỉ hiện khi chat trống', (t) async {
    await open(t, DemoAssistant(delay: Duration.zero), png, row: 'Chọn file (kéo thả từ máy tính)', pick: (_) async => null);
    expect(find.textContaining('Kéo thả ảnh vào cửa sổ máy ảo'), findsOneWidget);
    await t.tap(find.byKey(const Key('addImage')));
    await t.pumpAndSettle();
    final y = [for (final row in ['Chọn file (kéo thả từ máy tính)', 'Chọn ảnh từ thư viện', 'Chụp ảnh']) t.getTopLeft(find.text(row)).dy];
    expect(y, [...y]..sort());
    await t.tapAt(const Offset(10, 10)); // đóng bảng chọn
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('assistantInput')), 'Họp nhóm tối nay');
    await t.tap(find.byKey(const Key('send')));
    await t.pumpAndSettle();
    expect(find.textContaining('Kéo thả ảnh vào cửa sổ máy ảo'), findsNothing);
  });

  testWidgets('chọn file: ảnh hợp lệ thì đính kèm, đưa đúng ImageFrom.file', (t) async {
    ImageFrom? asked;
    await open(t, DemoAssistant(delay: Duration.zero), png, row: 'Chọn file (kéo thả từ máy tính)', pick: (from) async {
      asked = from;
      return ChatImage(png);
    });
    expect(asked, ImageFrom.file);
    expect(find.bySemanticsLabel('Ảnh thời khóa biểu'), findsOneWidget);
    expect(t.widget<TextField>(find.byKey(const Key('assistantInput'))).controller!.text, 'Nhập thời khóa biểu trong ảnh, ngày học cuối là ');
  });

  testWidgets('file không phải ảnh hoặc hơn 10 MB: SnackBar, không đính kèm', (t) async {
    for (final (bytes, message) in [(Uint8List.fromList(ascii.encode('day la file van ban')), 'không phải ảnh'), (Uint8List(10 * 1024 * 1024 + 1), '10 MB')]) {
      await t.pumpWidget(const SizedBox());
      await open(t, DemoAssistant(delay: Duration.zero), png, row: 'Chọn file (kéo thả từ máy tính)', pick: (_) => imageFromFile(XFile.fromData(bytes)));
      expect(find.descendant(of: find.byType(SnackBar), matching: find.textContaining(message)), findsOneWidget);
      expect(find.byTooltip('Bỏ ảnh'), findsNothing);
    }
  });

  test('shrink: ảnh nhỏ giữ nguyên, ảnh lớn thu cạnh dài còn 1600', () async {
    expect((await shrink(png)).bytes, png);
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(const Color(0xff2196f3), BlendMode.src);
    final big = await recorder.endRecording().toImage(2000, 1000);
    final bytes = (await big.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    final small = await ui.ImageDescriptor.encoded(await ui.ImmutableBuffer.fromUint8List((await shrink(bytes)).bytes));
    expect((small.width, small.height), (1600, 800));
  });
}
