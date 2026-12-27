// Test giao diện xóa chuỗi lịch lặp.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  group('xóa chuỗi lặp', () {
    Future<MemoryStore> seededStore() async {
      final store = MemoryStore();
      // Tuần trước, hôm nay, +7, +14 ngày, cùng một chuỗi; thêm một lịch lẻ.
      await store.addSchedules([for (final o in [-7, 0, 7, 14]) plain('Mạng máy tính', o, series: 'sid-1')]);
      await store.addSchedules([plain('Lịch lẻ', 0, h: 15)]);
      return store;
    }

    Future<void> openTodaySeriesItemAndDelete(WidgetTester tester) async {
      await tapDayItem(tester, 'Mạng máy tính');
      await tapKey(tester, 'delete');
      expect(find.text('Chỉ lịch này'), findsOneWidget);
    }

    testWidgets('Chỉ lịch này', (tester) async {
      final store = await seededStore();
      await pumpApp(tester, store);
      await openTodaySeriesItemAndDelete(tester);
      await tester.tap(find.text('Chỉ lịch này'));
      await tester.pumpAndSettle();
      final left = await store.loadSchedules();
      expect(left.where((i) => i.seriesId == 'sid-1').length, 3);
      expect(left.where((i) => i.seriesId == 'sid-1').any((i) => i.startsAt.day == day(0).day && i.startsAt.month == day(0).month), isFalse);
    });

    testWidgets('Lịch này và các tuần sau', (tester) async {
      final store = await seededStore();
      await pumpApp(tester, store);
      await openTodaySeriesItemAndDelete(tester);
      await tester.tap(find.text('Lịch này và các tuần sau'));
      await tester.pumpAndSettle();
      final left = (await store.loadSchedules()).where((i) => i.seriesId == 'sid-1').toList();
      expect(left.length, 1); // chỉ còn tuần trước
      expect(left.single.startsAt.isBefore(day(0)), isTrue);
    });

    testWidgets('Cả chuỗi (lịch lẻ vẫn còn)', (tester) async {
      final store = await seededStore();
      await pumpApp(tester, store);
      await openTodaySeriesItemAndDelete(tester);
      await tester.tap(find.text('Cả chuỗi'));
      await tester.pumpAndSettle();
      expect((await store.loadSchedules()).map((i) => i.title), ['Lịch lẻ']);
    });

    testWidgets('Hủy thì không xóa gì; lịch lẻ vẫn dùng hộp thoại cũ', (tester) async {
      final store = await seededStore();
      await pumpApp(tester, store);
      await openTodaySeriesItemAndDelete(tester);
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect((await store.loadSchedules()).length, 5);
      expect(find.text('Sửa lịch'), findsOneWidget); // vẫn ở form
      await tester.tap(find.byType(BackButton));
    });

    testWidgets('lịch lẻ giữ hộp thoại hỏi lại cũ', (tester) async {
      final store = await seededStore();
      await pumpApp(tester, store);
      await tapDayItem(tester, 'Lịch lẻ');
      await tapKey(tester, 'delete');
      expect(find.text('Chỉ lịch này'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Xóa'), findsOneWidget);
    });
  });
}
