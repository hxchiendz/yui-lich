// Test Nhờ Yui: đổi JSON của AI thành lịch, DemoAssistant, thẻ đề xuất và lưu.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chuc_nang/c_nho_yui/assistant.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  group('JSON của AI → lịch', () {
    Map<String, dynamic> json({String start = '07:00', String end = '09:00', Object? weeks = 1, String date = '2026-12-25', Object? remind = 15}) => {
          'kind': 'study', 'title': 'Toán', 'place': 'A2-301', 'note': '', 'date': date, 'start': start, 'end': end, 'remind_minutes': remind, 'weeks': weeks,
        };

    test('lịch thường', () {
      final p = proposalFromJson(json());
      expect(p.item, isA<StudyEvent>());
      expect(p.item.startsAt, DateTime(2026, 12, 25, 7));
      expect(p.item.endsAt, DateTime(2026, 12, 25, 9));
      expect(p.item.remindMinutes, 15);
      expect(p.weeks, 1);
      expect(p.item.seriesId, isNull);
    });

    test('qua đêm: end nhỏ hơn start thì sang hôm sau', () {
      final p = proposalFromJson({...json(start: '21:00', end: '06:00'), 'kind': 'shift'});
      expect(p.item, isA<WorkShift>());
      expect(p.item.endsAt, DateTime(2026, 12, 26, 6));
    });

    test('lặp tuần: có seriesId, mọi dòng cách 7 ngày; remind null là không nhắc', () {
      final p = proposalFromJson(json(weeks: 10, remind: null));
      expect(p.weeks, 10);
      expect(p.item.remindMinutes, isNull);
      final rows = p.rows;
      expect(rows.length, 10);
      expect(rows.last.startsAt, DateTime(2027, 2, 26, 7));
      expect(rows.map((r) => r.seriesId).toSet().length, 1);
      expect(rows.first.seriesId, p.item.seriesId); // id ổn định giữa các lần gọi rows
    });

    test('số tuần bị kẹp 1–52', () {
      expect(proposalFromJson(json(weeks: 99)).weeks, 52);
      expect(proposalFromJson(json(weeks: 0)).weeks, 1);
    });

    test('dữ liệu sai thì ném lỗi, không đoán', () {
      expect(() => proposalFromJson(json(date: '2026-02-31')), throwsFormatException);
      expect(() => proposalFromJson(json(start: '8h', end: '9h')), throwsFormatException);
      expect(() => proposalFromJson(json(start: '07:00', end: '07:00')), throwsFormatException);
      expect(() => proposalFromJson({...json(), 'title': '  '}), throwsFormatException);
    });

    test('replyFromJson: items rỗng là Yui hỏi lại; sai định dạng thì báo bằng tiếng Việt', () {
      final ask = replyFromJson({'reply': 'Bạn học môn gì?', 'items': []});
      expect(ask.proposals, isEmpty);
      expect(ask.reply, 'Bạn học môn gì?');
      expect(() => replyFromJson({'reply': 'x', 'items': [json(date: 'hôm qua')]}), throwsA(isA<AssistantException>().having((e) => e.message, 'message', contains('Yui'))));
    });
  });

  group('trùng giờ của lịch AI', () {
    test('trùng lịch đã có (kiểm tra mọi tuần) và trùng giữa các đề xuất', () {
      final existing = [study('Họp', t(28, 7, 30), t(28, 8, 30), id: 'h')]; // chỉ trùng tuần thứ 4
      final proposals = [
        Proposal(study('Toán', t(7, 7, 0), t(7, 9, 0)), 4), // 7, 14, 21, 28/12
        Proposal(study('Anh', t(14, 8, 0), t(14, 10, 0)), 1), // trùng Toán tuần 2
        Proposal(study('Lý', t(15, 8, 0), t(15, 10, 0)), 1), // không trùng gì
      ];
      final c = proposalConflicts(proposals, existing);
      expect(c[0].any((s) => s.startsWith('Họp')), isTrue);
      expect(c[0].any((s) => s.contains('"Anh"')), isTrue);
      expect(c[1].single, contains('"Toán"'));
      expect(c[2], isEmpty);
    });
  });

  group('DemoAssistant', () {
    test('lượt đầu hỏi lại, lượt sau ra lịch (có ca qua đêm)', () async {
      final bot = DemoAssistant(delay: Duration.zero);
      final now = t(21, 10, 0);
      final first = await bot.ask([const ChatMessage(true, 'Học Toán')], now);
      expect(first.proposals, isEmpty);
      final second = await bot.ask([const ChatMessage(true, 'Học Toán'), ChatMessage(false, first.reply), const ChatMessage(true, 'thứ 6, 6h45, A2-301')], now);
      expect(second.proposals.length, 2);
      expect(second.proposals.first.weeks, 10);
      expect(second.proposals.first.item.startsAt.weekday, DateTime.friday);
      expect(second.proposals.last.item.endsAt.day, second.proposals.last.item.startsAt.day + 1);
    });
  });

  group('trợ lý AI', () {
    Future<void> openAssistant(WidgetTester tester) async {
      await openAddSheet(tester, 'Nhờ Yui');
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
      // thẻ đề xuất cao hơn nên thẻ đầu có thể nằm trên khung nhìn: cuộn lên tới khi thấy
      await tester.scrollUntilVisible(find.textContaining('Trùng giờ với: Họp cũ'), -100, scrollable: find.byType(Scrollable).first);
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
}
