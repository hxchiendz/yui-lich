// Test tìm kiếm lịch: logic bỏ dấu và màn Tìm kiếm.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';
import 'package:yui_lich/chuc_nang/b_lich/screens/search_screen.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  group('tìm kiếm (logic)', () {
    final now = t(21, 10, 0);
    final items = [
      study('Toán cao cấp', t(25, 7, 0), t(25, 9, 0), place: 'A2-301'),
      study('Lập trình trên thiết bị di động', t(22, 12, 30), t(22, 14, 45)),
      study('Họp nhóm', t(20, 8, 0), t(20, 9, 0), note: 'Chuẩn bị báo cáo Đồ án'),
      study('Toán rời rạc', t(10, 7, 0), t(10, 9, 0)),
    ];

    test('bỏ dấu và không phân biệt hoa thường', () {
      expect(foldText('Toán ĐỘNG đồ án'), 'toan dong do an');
      expect(searchItems(items, 'toan', now).map((i) => i.title), contains('Toán cao cấp'));
      expect(searchItems(items, 'di dong', now).map((i) => i.title), ['Lập trình trên thiết bị di động']);
      expect(searchItems(items, 'DI ĐỘNG', now).length, 1);
    });

    test('tìm cả địa điểm và ghi chú, cần đủ mọi từ', () {
      expect(searchItems(items, 'a2-301', now).single.title, 'Toán cao cấp');
      expect(searchItems(items, 'do an', now).single.title, 'Họp nhóm');
      expect(searchItems(items, 'toan roi', now).single.title, 'Toán rời rạc');
      expect(searchItems(items, 'toan xyz', now), isEmpty);
      expect(searchItems(items, '   ', now), isEmpty);
    });

    test('lịch sắp tới xếp trước (gần nhất trước), đã qua xếp sau (mới nhất trước)', () {
      final order = searchItems([...items, study('Toán thi thử', t(23, 7, 0), t(23, 9, 0)), study('Toán ôn', t(1, 7, 0), t(1, 9, 0))], 'toan', now);
      expect(order.map((i) => i.title), ['Toán thi thử', 'Toán cao cấp', 'Toán rời rạc', 'Toán ôn']);
    });
  });

  group('tìm kiếm (giao diện)', () {
    testWidgets('không dấu vẫn ra, chạm kết quả mở form sửa', (tester) async {
      final store = MemoryStore();
      await store.addSchedules([plain('Toán cao cấp', 2), plain('Lập trình trên thiết bị di động', 3)]);
      await pumpApp(tester, store);
      await tester.tap(find.byTooltip('Tìm kiếm'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('searchField')), 'toan');
      await tester.pumpAndSettle();
      expect(find.text('Toán cao cấp'), findsOneWidget);
      expect(find.text('Lập trình trên thiết bị di động'), findsNothing);
      await tester.enterText(find.byKey(const Key('searchField')), 'di dong');
      await tester.pumpAndSettle();
      expect(find.text('Lập trình trên thiết bị di động'), findsOneWidget);
      await tester.tap(find.text('Lập trình trên thiết bị di động'));
      await tester.pumpAndSettle();
      expect(find.text('Sửa lịch'), findsOneWidget);
    });

    testWidgets('không khớp thì báo, chưa gõ thì gợi ý', (tester) async {
      await pumpApp(tester, MemoryStore());
      await tester.tap(find.byTooltip('Tìm kiếm'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Không cần gõ dấu'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('searchField')), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Không có lịch nào khớp.'), findsOneWidget);
    });
  });
}
