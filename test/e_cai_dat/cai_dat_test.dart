// Test Cài đặt: chế độ tối, sao lưu/khôi phục, màn Liên kết.
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/config.dart';
import 'package:yui_lich/data/memory_store.dart';
import 'package:yui_lich/links.dart';
import 'package:yui_lich/screens/e_cai_dat/links_screen.dart';

import '../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  testWidgets('màn Liên kết có đủ link, không lộ khóa', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LinksScreen(email: 'a@b.c')));
    for (final l in appLinks) {
      await tester.scrollUntilVisible(find.text(l.url), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text(l.name), findsOneWidget);
    }
    expect(appLinks.length, 10);
    expect(appLinks.any((l) => l.url == supabaseUrl) && appLinks.any((l) => l.url == '$supabaseUrl/functions/v1/ai-schedule'), isTrue);
    final texts = [for (final t in tester.widgetList<Text>(find.byType(Text, skipOffstage: false))) t.data ?? ''];
    await tester.scrollUntilVisible(find.text('Thông tin'), -200, scrollable: find.byType(Scrollable).first);
    expect(texts.where((t) => t.contains('sb_') || t.contains(supabaseKey)), isEmpty);
    // chữ "key" chỉ được có trong địa chỉ Google AI Studio (…/apikey), không có ở đâu khác
    expect(texts.where((t) => t.toLowerCase().contains('key')), everyElement('https://aistudio.google.com/apikey'));
    expect(find.text('Đang đăng nhập: a@b.c'), findsOneWidget);
  });

  testWidgets('Sao chép báo "Đã sao chép"; Mở không được thì báo lỗi, không crash', (tester) async {
    String? copied;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: LinksScreen()));
    await tester.tap(find.text('Sao chép').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Đã sao chép'), findsOneWidget);
    expect(copied, appLinks.first.url);
    await tester.tap(find.text('Mở').first); // máy test không có trình duyệt
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200))); // cho lời gọi nền tảng trả lời
    await tester.pumpAndSettle();
    expect(find.textContaining('Không mở được liên kết'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cài đặt: sao lưu hiện JSON, khôi phục báo X lịch / Y dòng sai, hỏi lại, thêm mà không xóa lịch cũ', (tester) async {
    final store = MemoryStore(withSample: true);
    final before = (await store.loadSchedules()).length;
    await pumpApp(tester, store);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Cài đặt')));
    await tester.pumpAndSettle();
    Future<void> tapText(String t) async {
      await tester.scrollUntilVisible(find.text(t), 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text(t));
      await tester.pumpAndSettle();
    }

    await tapText('Sao lưu lịch');
    expect(find.text('Sao lưu $before lịch'), findsOneWidget);
    expect(find.textContaining('"version":1'), findsOneWidget);
    await tester.tap(find.text('Sao chép'));
    await tester.pump();
    await tester.tap(find.text('Đóng'));
    await tester.pumpAndSettle();

    final data = {'version': 1, 'schedules': [item('Từ bản sao lưu', DateTime(2030, 1, 2, 9)).toMap(), {'kind': 'xxx'}]};
    await tapText('Khôi phục từ JSON');
    await tester.enterText(find.byKey(const Key('restoreInput')), jsonEncode(data));
    await tester.tap(find.text('Kiểm tra'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Thêm được 1 lịch, bỏ 1 dòng sai'), findsOneWidget);
    expect((await store.loadSchedules()).length, before); // chưa hỏi xong thì chưa lưu
    await tester.tap(find.text('Thêm'));
    await tester.pumpAndSettle();
    final after = await store.loadSchedules();
    expect(after.length, before + 1);
    expect(after.any((i) => i.title == 'Từ bản sao lưu'), isTrue);
  });

  testWidgets('chế độ tối và đổi màu/ảnh nền trong Cài đặt', (tester) async {
    final store = MemoryStore(withSample: true);
    await pumpApp(tester, store);
    await tester.tap(find.text('Cài đặt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tối'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.byType(Scaffold).first)).brightness, Brightness.dark);
    await tester.tap(find.text('Đồi sương'));
    await tester.pumpAndSettle();
    final saved = await store.loadSettings();
    expect(saved.theme, 'dark');
    expect(saved.background, 'mist');
    expect(tester.takeException(), isNull);
  });
}
