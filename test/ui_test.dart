// Test giao diện: thêm/sửa/xóa lịch, báo trùng giờ, tạo và đóng vụ, bề rộng 360 với chữ lớn.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/data/memory_store.dart';
import 'package:yui_lich/main.dart';

Future<void> pumpApp(WidgetTester tester, MemoryStore store, {double textScale = 1}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 780); // điện thoại hẹp
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(YuiApp(store: store));
  await tester.pumpAndSettle();
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> addItem(WidgetTester tester, String title) async {
  await tester.tap(find.byTooltip('Thêm lịch'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('title')), title);
  await tapKey(tester, 'save');
}

void main() {
  setUp(() {
    // Plugin thông báo không có trên máy test: trả về null cho mọi lời gọi.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (call) async => null,
    );
  });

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

  testWidgets('tạo vụ rồi đóng vụ', (tester) async {
    final store = MemoryStore();
    await pumpApp(tester, store);
    await tester.tap(find.text('Công việc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tạo vụ'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('driver')), 'Tài xế Nam');
    await tester.enterText(find.byKey(const Key('body')), 'Flat tire, ETA in 20 minutes');
    await tester.tap(find.byKey(const Key('create')));
    await tester.pumpAndSettle();
    expect(find.text('Tài xế Nam'), findsOneWidget);
    expect(find.text('Đang mở (1)'), findsOneWidget);

    await tester.tap(find.text('Tài xế Nam'));
    await tester.pumpAndSettle();
    expect(find.textContaining('đặt nhắc'), findsOneWidget); // đề xuất ETA để duyệt
    await tapKey(tester, 'report');
    await tapKey(tester, 'close');
    var c = (await store.loadCases()).single;
    expect(c.isOpen, isFalse);
    expect(c.submittedAt, isNotNull);
    expect(c.etaAt, isNull);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Đã đóng'));
    await tester.pumpAndSettle();
    expect(find.text('Tài xế Nam'), findsOneWidget);
    c = (await store.loadCases()).single;
    expect(c.seen, isTrue);
  });

  testWidgets('nộp report chỉ ghi giờ lần đầu', (tester) async {
    final store = MemoryStore(withSample: true);
    await pumpApp(tester, store);
    await tester.tap(find.text('Công việc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trần Thị Bình'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'report');
    final first = (await store.loadCases()).firstWhere((c) => c.driver == 'Trần Thị Bình').submittedAt;
    expect(first, isNotNull);
    expect(tester.widget<OutlinedButton>(find.byKey(const Key('report'))).onPressed, isNull); // bấm lại không được
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('bề rộng 360, chữ x$scale, tên dài: không tràn khung (cả 3 tab, form)', (tester) async {
      final store = MemoryStore(withSample: true);
      await pumpApp(tester, store, textScale: scale);
      expect(tester.takeException(), isNull);
      // Thêm lịch tên rất dài.
      await addItem(tester, 'Một cái tên lịch rất rất rất dài để thử xem có tràn khung không ' * 2);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Công việc'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Tạo vụ'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Tạo vụ').last); // bấm nút tạo khi trống: hiện lỗi nhập
      await tester.pumpAndSettle();
      tester.state<NavigatorState>(find.byType(Navigator).first).pop(); // đóng sheet
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nguyễn Văn An'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cài đặt'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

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
