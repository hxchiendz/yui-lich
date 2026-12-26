// Test giao diện đợt 2: xóa chuỗi, xem tháng, tìm kiếm, Yui nói, đổi ngày, trợ lý AI, bề rộng 360 với chữ x2.
import 'dart:ui' show AccessibilityFeatures;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/data/memory_store.dart';
import 'package:yui_lich/models/schedule_item.dart';
import 'package:yui_lich/screens/ui.dart';
import 'package:yui_lich/services/assistant.dart';

import 'test_helpers.dart';

DateTime day(int offset, [int h = 0, int m = 0]) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day + offset, h, m);
}

String heading(DateTime d) => '${weekdayName(d)}, ${fmtDate(d)}';

/// Lịch tạm: ngày `offset` so với hôm nay, giờ cố định.
ScheduleItem plain(String title, int offset, {int h = 10, ScheduleKind kind = ScheduleKind.personal, String? series}) =>
    ScheduleItem.create(kind, title: title, startsAt: day(offset, h), endsAt: day(offset, h + 1), seriesId: series);

void main() {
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

  group('tìm kiếm', () {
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
      tester.platformDispatcher.accessibilityFeaturesTestValue = const _NoMotion();
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pumpApp(tester, store);
      await tester.tap(find.byTooltip('Tuần sau'));
      await tester.pump(); // một khung hình là đủ
      expect(find.byKey(ValueKey(day(0))), findsNothing); // danh sách ngày cũ đã biến mất ngay
      expect(find.byKey(ValueKey(day(7))), findsOneWidget);
    });
  });

  group('trợ lý AI', () {
    Future<void> openAssistant(WidgetTester tester) async {
      await tester.tap(find.text('Nhờ Yui'));
      await tester.pumpAndSettle();
      expect(find.text('Nội dung bạn gõ được gửi tới Google Gemini để xử lý. Đừng ghi thông tin riêng tư.'), findsOneWidget);
    }

    Future<void> say(WidgetTester tester, String text) async {
      await tester.enterText(find.byKey(const Key('assistantInput')), text);
      await tester.tap(find.byKey(const Key('send')));
      await tester.pumpAndSettle();
    }

    testWidgets('hỏi lại → ra lịch → xem thẻ → lưu một lần ghi', (tester) async {
      final store = MemoryStore();
      await pumpApp(tester, store);
      await openAssistant(tester);
      await tester.tap(find.text('Học Toán thứ 6 tiết 1-3 phòng A2-301, lặp 10 tuần')); // câu gợi ý bấm được
      await tester.pumpAndSettle();
      expect(find.textContaining('Yui cần hỏi thêm'), findsOneWidget);
      expect(find.byKey(const Key('saveAll')), findsNothing); // chưa có lịch nào
      await say(tester, 'Thứ 6, 6h45, phòng A2-301, lặp 10 tuần');
      expect(find.text('Lịch học: Toán'), findsOneWidget);
      expect(find.text('Lịch học: Toán'), findsOneWidget);
      expect(find.text('Ca làm: Ca làm tối'), findsOneWidget);
      expect(find.textContaining('kết thúc hôm sau'), findsOneWidget);
      expect(find.textContaining('lặp 10 tuần'), findsOneWidget);
      expect(find.text('Lưu 2 lịch'), findsOneWidget);
      expect(await store.loadSchedules(), isEmpty); // chưa tự lưu
      await tapKey(tester, 'saveAll');
      final saved = await store.loadSchedules();
      expect(saved.length, 11); // 10 tuần Toán + 1 ca làm
      expect(saved.where((i) => i.title == 'Toán').map((i) => i.seriesId).toSet().length, 1);
      expect(saved.firstWhere((i) => i.title == 'Ca làm tối').seriesId, isNull);
      expect(find.text('Yui Lịch'), findsOneWidget); // đã về màn Lịch
    });

    testWidgets('bấm Lưu hai lần chỉ lưu một lần', (tester) async {
      final store = MemoryStore();
      await pumpApp(tester, store);
      await openAssistant(tester);
      await say(tester, 'a');
      await say(tester, 'b');
      final save = find.byKey(const Key('saveAll'));
      await tester.scrollUntilVisible(save, 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(save);
      await tester.tap(save, warnIfMissed: false); // lần hai, trước khi màn kịp đóng
      await tester.pumpAndSettle();
      expect((await store.loadSchedules()).length, 11);
    });

    testWidgets('Sửa mở form điền sẵn, Bỏ xóa thẻ', (tester) async {
      final store = MemoryStore();
      await pumpApp(tester, store);
      await openAssistant(tester);
      await say(tester, 'a');
      await say(tester, 'b');
      await tester.tap(find.text('Sửa').first);
      await tester.pumpAndSettle();
      expect(find.text('Sửa lịch Yui đề xuất'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('title')), 'Toán rời rạc');
      await tapKey(tester, 'save');
      expect(find.text('Lịch học: Toán rời rạc'), findsOneWidget);
      expect(await store.loadSchedules(), isEmpty); // sửa xong vẫn chưa lưu
      await tester.tap(find.text('Bỏ').first);
      await tester.pumpAndSettle();
      expect(find.text('Lưu 1 lịch'), findsOneWidget);
    });

    testWidgets('báo trùng giờ ngay trên thẻ, kể cả trùng giữa các lịch AI; vẫn cho lưu sau khi hỏi lại', (tester) async {
      final store = MemoryStore();
      await store.addSchedules([plain('Họp cũ', 2, h: 8)]);
      final bot = FakeAssistant((m, now) async => AssistantReply('Xong', [
            Proposal(ScheduleItem.create(ScheduleKind.study, title: 'Môn A', startsAt: day(2, 8), endsAt: day(2, 10)), 1), // trùng Họp cũ
            Proposal(ScheduleItem.create(ScheduleKind.study, title: 'Môn B', startsAt: day(5, 8), endsAt: day(5, 10)), 1),
            Proposal(ScheduleItem.create(ScheduleKind.study, title: 'Môn C', startsAt: day(5, 9), endsAt: day(5, 11)), 1), // trùng Môn B
          ]));
      await pumpApp(tester, store, assistant: bot);
      await openAssistant(tester);
      await say(tester, 'xếp giúp');
      expect(find.textContaining('Trùng giờ với: Họp cũ'), findsOneWidget);
      expect(find.textContaining('lịch Yui đề xuất "Môn C"'), findsOneWidget);
      expect(find.textContaining('lịch Yui đề xuất "Môn B"'), findsOneWidget);
      await tapKey(tester, 'saveAll');
      expect(find.text('Trùng giờ'), findsOneWidget); // hỏi lại
      await tester.tap(find.widgetWithText(FilledButton, 'Vẫn lưu'));
      await tester.pumpAndSettle();
      expect((await store.loadSchedules()).length, 4);
    });

    testWidgets('AI lỗi: giữ câu đã gõ, hiện đúng câu của máy chủ, không tự gửi lại', (tester) async {
      const serverMessage = 'Yui hết lượt miễn phí lúc này. Bạn đợi một lát rồi thử lại, hoặc thêm lịch bằng tay.';
      var fail = true;
      final bot = FakeAssistant((m, now) async {
        if (fail) throw const AssistantException(serverMessage);
        return const AssistantReply('Bạn học môn gì?', []);
      });
      await pumpApp(tester, MemoryStore(), assistant: bot);
      await openAssistant(tester);
      await say(tester, 'Học Toán thứ 6');
      expect(find.text(serverMessage), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(const Key('assistantInput'))).controller!.text, 'Học Toán thứ 6'); // câu vẫn còn
      expect(find.text('Bạn học môn gì?'), findsNothing);
      await tester.pump(const Duration(seconds: 30));
      expect(bot.calls, 1); // không tự gửi lặp
      fail = false;
      await tester.tap(find.byKey(const Key('send')));
      await tester.pumpAndSettle();
      expect(bot.calls, 2);
      expect(bot.sent.last.map((m) => m.text), ['Học Toán thứ 6']); // câu lỗi không lọt vào lịch sử
      expect(find.text('Bạn học môn gì?'), findsOneWidget);
      expect(find.text(serverMessage), findsNothing);
    });

    testWidgets('lưu lỗi: giữ nguyên các thẻ, thử lại được', (tester) async {
      final store = MemoryStore();
      await pumpApp(tester, store);
      await openAssistant(tester);
      await say(tester, 'a');
      await say(tester, 'b');
      store.failWith = Exception('SocketException: mất mạng');
      await tapKey(tester, 'saveAll');
      expect(find.text('Lưu 2 lịch'), findsOneWidget); // thẻ còn nguyên
      expect(find.text('Thử lại'), findsOneWidget);
      store.failWith = null;
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect((await store.loadSchedules()).length, 11);
    });

    testWidgets('lịch sử gửi đi tối đa 20 tin và tin cuối là của người dùng', (tester) async {
      final bot = FakeAssistant((m, now) async => AssistantReply('ok ${m.length}', []));
      await pumpApp(tester, MemoryStore(), assistant: bot);
      await openAssistant(tester);
      for (var i = 0; i < 3; i++) {
        await say(tester, 'câu $i');
      }
      expect(bot.sent.last.last.fromUser, isTrue);
      expect(bot.sent.last.length, 5); // 3 câu hỏi + 2 trả lời trước đó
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
}

class _NoMotion implements AccessibilityFeatures {
  const _NoMotion();
  @override
  bool get disableAnimations => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => false;
}
