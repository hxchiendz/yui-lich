// Test màn Lịch: xem tháng, Yui nói, đổi ngày, ngày lễ, bề rộng 360 với chữ x2.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/data/memory_store.dart';
import 'package:yui_lich/models/holiday.dart';
import 'package:yui_lich/screens/b_lich/calendar_screen.dart';
import 'package:yui_lich/models/schedule_item.dart';
import 'package:yui_lich/screens/chung/ui.dart';
import 'package:yui_lich/services/assistant.dart';

import '../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  group('xem tháng', () {
    testWidgets('chuyển Tuần/Tháng, chạm ngày, đổi tháng', (tester) async {
      await pumpApp(tester, MemoryStore());
      await tester.tap(find.text('Tháng')); // nút chuyển (tiêu đề là "Tháng 12, 2026" nên không trùng)
      await tester.pumpAndSettle();
      final now = DateTime.now();
      expect(find.text('Tháng ${now.month}, ${now.year}'), findsOneWidget);
      // Ngày 15 của tháng này luôn duy nhất trên lưới (ngày ngoài tháng chỉ ≤13 hoặc ≥22).
      await tester.tap(find.text('15'));
      await tester.pumpAndSettle();
      expect(find.text(heading(DateTime(now.year, now.month, 15))), findsOneWidget);
      await tester.tap(find.byTooltip('Tháng sau'));
      await tester.pumpAndSettle();
      final next = addMonths(DateTime(now.year, now.month, 15), 1);
      expect(find.text('Tháng ${next.month}, ${next.year}'), findsOneWidget);
      expect(find.text(heading(next)), findsOneWidget);
      await tester.tap(find.byTooltip('Tháng trước'));
      await tester.pumpAndSettle();
      expect(find.text(heading(DateTime(now.year, now.month, 15))), findsOneWidget);
    });

    Finder dots(WidgetTester tester, Color color) => find.byWidgetPredicate(
        (w) => w is Container && w.constraints?.maxWidth == 6 && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).color == color);

    testWidgets('chấm đỏ nếu ngày có lịch thi, chấm thường nếu không', (tester) async {
      final store = MemoryStore();
      await store.addSchedules([plain('Thi Toán', 0, kind: ScheduleKind.exam)]);
      await pumpApp(tester, store);
      await tester.tap(find.text('Tháng'));
      await tester.pumpAndSettle();
      final scheme = Theme.of(tester.element(find.byType(Scaffold).first)).colorScheme;
      expect(dots(tester, scheme.error), findsOneWidget);
      expect(dots(tester, scheme.tertiary), findsNothing);
    });

    testWidgets('ngày không phải lịch thi dùng chấm thường', (tester) async {
      final store = MemoryStore();
      await store.addSchedules([plain('Họp', 0)]);
      await pumpApp(tester, store);
      await tester.tap(find.text('Tháng'));
      await tester.pumpAndSettle();
      final scheme = Theme.of(tester.element(find.byType(Scaffold).first)).colorScheme;
      expect(dots(tester, scheme.tertiary), findsOneWidget);
      expect(dots(tester, scheme.error), findsNothing);
    });
  });

  group('Yui nói và đổi ngày', () {
    testWidgets('thẻ Tiếp theo hiện câu nhắc thi', (tester) async {
      final store = MemoryStore();
      await store.addSchedules([plain('Cơ sở dữ liệu', 3, kind: ScheduleKind.exam)]);
      await pumpApp(tester, store);
      expect(find.text('Còn 3 ngày nữa là thi Cơ sở dữ liệu, ôn bài nha!'), findsOneWidget);
      await tester.tap(find.text('Tiếp theo')); // thẻ vẫn mở được lịch sắp tới
      await tester.pumpAndSettle();
      expect(find.text('Sửa lịch'), findsOneWidget);
    });

    testWidgets('bấm liên tục đổi ngày không lỗi và đúng ngày cuối', (tester) async {
      await pumpApp(tester, MemoryStore());
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('Tuần sau')); // không chờ animation xong
      }
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.byTooltip('Tuần trước'));
      await tester.pumpAndSettle();
      expect(find.text(heading(day(14))), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Hôm nay'));
      await tester.pumpAndSettle();
      expect(find.text(heading(day(0))), findsOneWidget);
    });

    testWidgets('vuốt ngang sang ngày kế / ngày trước', (tester) async {
      await pumpApp(tester, MemoryStore());
      await swipeDay(tester, next: true); // vuốt sang trái: ngày kế
      await tester.pumpAndSettle();
      expect(find.text(heading(day(1))), findsOneWidget);
      await swipeDay(tester, next: false);
      await tester.pumpAndSettle();
      await swipeDay(tester, next: false);
      await tester.pumpAndSettle();
      expect(find.text(heading(day(-1))), findsOneWidget);
    });

    testWidgets('nhiều cú vuốt dồn dập vẫn ra đúng ngày', (tester) async {
      await pumpApp(tester, MemoryStore());
      for (var i = 0; i < 4; i++) {
        await swipeDay(tester, next: true);
        await tester.pump(const Duration(milliseconds: 30));
      }
      await tester.pumpAndSettle();
      expect(find.text(heading(day(4))), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('giảm chuyển động thì đổi ngày ngay, không trượt', (tester) async {
      final store = MemoryStore();
      await store.addSchedules([plain('Việc ngày mai', 1)]);
      tester.platformDispatcher.accessibilityFeaturesTestValue = const NoMotion();
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pumpApp(tester, store);
      await tester.tap(find.byTooltip('Tuần sau'));
      await tester.pump(); // một khung hình là đủ
      expect(find.byKey(ValueKey(day(0))), findsNothing); // danh sách ngày cũ đã biến mất ngay
      expect(find.byKey(ValueKey(day(7))), findsOneWidget);
    });
  });

  group('bề rộng 360 với chữ x2', () {
    for (final scale in [1.0, 2.0]) {
      testWidgets('các màn mới không tràn (chữ x$scale)', (tester) async {
        final store = MemoryStore(withSample: true);
        final long = 'Một cái tên môn học rất rất dài để thử xem bong bóng và thẻ có tràn khung không ' * 2;
        await store.addSchedules([ExamEvent(title: long, place: long, startsAt: day(1, 9), endsAt: day(1, 11))]);
        await pumpApp(tester, store, textScale: scale, assistant: FakeAssistant((m, now) async => AssistantReply('Yui soạn xong rồi, bạn xem lại nhé. ' * 4, [
              Proposal(ScheduleItem.create(ScheduleKind.exam, title: long, place: long, startsAt: day(1, 9), endsAt: day(1, 11), remindMinutes: 15), 10),
              Proposal(ScheduleItem.create(ScheduleKind.shift, title: 'Ca đêm', startsAt: day(1, 21), endsAt: day(2, 6)), 1),
            ])));
        expect(tester.takeException(), isNull); // màn Lịch tuần với thẻ Yui và bong bóng
        await tester.tap(find.text('Tháng'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull); // xem tháng
        await tester.tap(find.byTooltip('Tìm kiếm'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('searchField')), 'mot cai ten');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull); // kết quả tìm kiếm
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Nhờ Yui'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull); // màn trợ lý trống (3 câu gợi ý)
        await tester.enterText(find.byKey(const Key('assistantInput')), 'xếp giúp');
        await tester.tap(find.byKey(const Key('send')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull); // chat + thẻ đề xuất có trùng giờ
        await tester.scrollUntilVisible(find.byKey(const Key('saveAll')), 200, scrollable: find.byType(Scrollable).first);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('hộp thoại xóa chuỗi không tràn (chữ x2)', (tester) async {
      final store = MemoryStore();
      await store.addSchedules([for (final o in [0, 7]) plain('Mạng máy tính', o, series: 'sid-1')]);
      await pumpApp(tester, store, textScale: 2);
      await tapDayItem(tester, 'Mạng máy tính');
      await tapKey(tester, 'delete');
      expect(find.text('Cả chuỗi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('lịch: ngày lễ có chữ số đỏ, dòng 🎉 đầu danh sách, màn trống có hướng dẫn', (tester) async {
    final today = DateTime.now();
    final h = [Holiday(date: dateKey(today), localName: 'Ngày thử', name: 'Test')];
    await tester.pumpWidget(MaterialApp(home: CalendarScreen(store: MemoryStore(), assistant: DemoAssistant(delay: Duration.zero), items: const [], onChanged: () {}, holidays: h)));
    await tester.pumpAndSettle();
    expect(find.text('🎉 Ngày thử'), findsOneWidget);
    expect(find.text('Không có lịch trong ngày này'), findsOneWidget);
    expect(find.textContaining('Chạm + để thêm lịch'), findsOneWidget);
    // ô hôm nay đang được chọn nên chữ số trắng; kiểm tra một ô ngày lễ khác trong tuần
    final other = today.weekday == DateTime.sunday ? today.subtract(const Duration(days: 1)) : today.add(const Duration(days: 1));
    await tester.pumpWidget(MaterialApp(home: CalendarScreen(store: MemoryStore(), assistant: DemoAssistant(delay: Duration.zero), items: const [], onChanged: () {}, holidays: [Holiday(date: dateKey(other), localName: 'Ngày thử', name: 'Test')])));
    await tester.pumpAndSettle();
    final scheme = Theme.of(tester.element(find.byType(CalendarScreen))).colorScheme;
    expect(tester.widget<Text>(find.text('${other.day}').first).style?.color, scheme.error);
  });
}
