// Test Công việc: tạo và đóng vụ, nộp report chỉ ghi giờ lần đầu.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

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
}
