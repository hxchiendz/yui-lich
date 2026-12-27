// Test thêm/sửa/xóa lịch, báo trùng giờ, lưu thất bại giữ nội dung.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  testWidgets('thêm lịch rồi thấy trên trục thời gian', (tester) async {
    final store = MemoryStore();
    await pumpApp(tester, store);
    await addItem(tester, 'Học Flutter');
    expect(find.text('Học Flutter'), findsWidgets);
    expect((await store.loadSchedules()).single.title, 'Học Flutter');
  });

  testWidgets('sửa lịch', (tester) async {
    final store = MemoryStore();
    await pumpApp(tester, store);
    await addItem(tester, 'Tên cũ');
    await tester.tap(find.text('Tên cũ').last);
    await tester.pumpAndSettle();
    expect(find.text('Sửa lịch'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('title')), 'Tên mới');
    await tapKey(tester, 'save');
    expect(find.text('Tên mới'), findsWidgets);
    expect(find.text('Tên cũ'), findsNothing);
    expect((await store.loadSchedules()).length, 1); // sửa, không tạo thêm
  });

  testWidgets('xóa lịch có hỏi lại', (tester) async {
    final store = MemoryStore();
    await pumpApp(tester, store);
    await addItem(tester, 'Sắp xóa');
    await tester.tap(find.text('Sắp xóa').last);
    await tester.pumpAndSettle();
    await tapKey(tester, 'delete');
    expect(find.text('Xóa lịch'), findsWidgets); // hộp thoại hỏi lại đang mở
    await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
    await tester.pumpAndSettle();
    expect(find.text('Sắp xóa'), findsNothing);
    expect(await store.loadSchedules(), isEmpty);
  });

  testWidgets('trùng giờ: nêu tên mục bị trùng, hỏi có lưu không', (tester) async {
    final store = MemoryStore();
    await pumpApp(tester, store);
    await addItem(tester, 'Mục đầu');
    await addItem(tester, 'Mục hai'); // cùng 08:00–09:00
    expect(find.text('Trùng giờ'), findsOneWidget);
    expect(find.textContaining('Mục đầu'), findsWidgets);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect((await store.loadSchedules()).length, 1);
    await tapKey(tester, 'save');
    await tester.tap(find.widgetWithText(FilledButton, 'Vẫn lưu'));
    await tester.pumpAndSettle();
    expect((await store.loadSchedules()).length, 2);
  });

  testWidgets('lưu thất bại: giữ nội dung đang nhập và có nút Thử lại', (tester) async {
    final store = MemoryStore()..failWith = Exception('SocketException: mất mạng');
    await pumpApp(tester, store);
    await addItem(tester, 'Không được mất');
    expect(find.text('Thêm lịch'), findsOneWidget); // vẫn ở form
    expect(find.text('Thử lại'), findsOneWidget);
    // Form đã cuộn xuống nút Lưu; cuộn lên lại thì tên đã nhập vẫn còn.
    await tester.scrollUntilVisible(find.text('Không được mất'), -200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Không được mất'), findsOneWidget);
    store.failWith = null;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect((await store.loadSchedules()).single.title, 'Không được mất');
  });
}
