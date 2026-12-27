// Test Cài đặt: chế độ tối, sao lưu/khôi phục.
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  testWidgets('Cài đặt: sao lưu hiện JSON, khôi phục báo X lịch / Y dòng sai, hỏi lại, thêm mà không xóa lịch cũ', (tester) async {
    final store = MemoryStore(withSample: true);
    final before = (await store.loadSchedules()).length;
    await pumpApp(tester, store);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Cài đặt')));
    await tester.pumpAndSettle();
    Future<void> tapText(String t) async {
      await tester.scrollUntilVisible(find.text(t), 200, scrollable: find.byType(Scrollable).first);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -150)); // đưa dòng lên khỏi thanh điều hướng đáy
      await tester.pumpAndSettle();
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

  testWidgets('Cài đặt không hiện chữ DEMO cho người dùng', (tester) async {
    await pumpApp(tester, MemoryStore(withSample: true));
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Cài đặt')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.textContaining('DEMO'), findsNothing);
    expect(find.textContaining('chế độ'), findsNothing);
  });
}
