// Test logic đợt 2: chuỗi lặp, đổi tháng, tìm kiếm bỏ dấu, câu Yui nói, đổi JSON của AI thành lịch.
import 'package:flutter_test/flutter_test.dart';
import 'package:yui_lich/data/memory_store.dart';
import 'package:yui_lich/models/schedule_item.dart';
import 'package:yui_lich/screens/search_screen.dart';
import 'package:yui_lich/screens/ui.dart';
import 'package:yui_lich/services/assistant.dart';
import 'package:yui_lich/services/yui_says.dart';

ScheduleItem study(String title, DateTime s, DateTime e, {String id = '', String place = '', String note = ''}) =>
    StudyEvent(id: id, title: title, place: place, note: note, startsAt: s, endsAt: e);
ScheduleItem exam(String title, DateTime s, DateTime e) => ExamEvent(title: title, startsAt: s, endsAt: e);
DateTime t(int d, int h, int m, {int month = 12}) => DateTime(2026, month, d, h, m);

void main() {
  group('chuỗi lặp (seriesId)', () {
    final first = study('Học', t(21, 7, 0), t(21, 9, 0));

    test('từ 2 tuần thì mọi dòng chung một seriesId dạng UUID v4', () {
      final rows = weeklySeries(first, 4);
      final id = rows.first.seriesId!;
      expect(rows.every((r) => r.seriesId == id), isTrue);
      expect(id, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
      expect(weeklySeries(first, 4).first.seriesId, isNot(id)); // mỗi lần tạo chuỗi mới là một id mới
    });

    test('1 tuần là lịch lẻ (seriesId null), kể cả khi lịch gốc từng có seriesId', () {
      expect(weeklySeries(first, 1).single.seriesId, isNull);
      expect(weeklySeries(first.withSeries('abc'), 1).single.seriesId, isNull);
    });

    test('seriesId đi qua toMap / fromMap / withTimes / withId; dòng cũ không có thì là lịch lẻ', () {
      final item = first.withSeries('11111111-1111-4111-8111-111111111111').withId('x');
      expect(item.toMap()['series_id'], '11111111-1111-4111-8111-111111111111');
      final back = ScheduleItem.fromMap({...item.toMap(), 'id': 'x'});
      expect(back.seriesId, item.seriesId);
      expect(item.withTimes(t(22, 7, 0), t(22, 9, 0)).seriesId, item.seriesId);
      expect(item.withId('y').seriesId, item.seriesId);
      final old = {...item.toMap()}..remove('series_id');
      expect(ScheduleItem.fromMap(old).seriesId, isNull);
    });
  });

  group('xóa chuỗi (MemoryStore)', () {
    Future<(MemoryStore, List<ScheduleItem>)> seeded() async {
      final store = MemoryStore();
      await store.addSchedules(weeklySeries(study('Học', t(7, 7, 0), t(7, 9, 0)), 4)); // 7, 14, 21, 28/12
      await store.addSchedules([study('Lẻ', t(8, 7, 0), t(8, 9, 0))]);
      return (store, await store.loadSchedules());
    }

    test('cả chuỗi', () async {
      final (store, all) = await seeded();
      await store.deleteSeries(all.firstWhere((i) => i.seriesId != null).seriesId!);
      expect((await store.loadSchedules()).map((i) => i.title), ['Lẻ']);
    });

    test('từ lịch này trở đi: giữ các tuần trước', () async {
      final (store, all) = await seeded();
      final third = all.where((i) => i.seriesId != null).toList()[2];
      await store.deleteSeries(third.seriesId!, from: third.startsAt);
      final left = await store.loadSchedules();
      expect(left.where((i) => i.seriesId != null).map((i) => i.startsAt.day), [7, 14]);
      expect(left.any((i) => i.title == 'Lẻ'), isTrue);
    });

    test('chỉ lịch này: deleteSchedule không đụng lịch khác trong chuỗi', () async {
      final (store, all) = await seeded();
      await store.deleteSchedule(all.where((i) => i.seriesId != null).toList()[1].id);
      expect((await store.loadSchedules()).where((i) => i.seriesId != null).length, 3);
    });
  });

  group('đổi tháng', () {
    test('từ ngày 31 không nhảy cóc tháng', () {
      expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
      expect(addMonths(DateTime(2028, 1, 31), 1), DateTime(2028, 2, 29)); // năm nhuận
      expect(addMonths(DateTime(2026, 3, 31), -1), DateTime(2026, 2, 28));
      expect(addMonths(DateTime(2026, 12, 31), 2), DateTime(2027, 2, 28));
      expect(addMonths(DateTime(2026, 12, 15), 1), DateTime(2027, 1, 15));
      expect(addMonths(DateTime(2026, 1, 31), 11), DateTime(2026, 12, 31));
    });
  });

  group('tìm kiếm', () {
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

  group('yuiSays', () {
    final now = t(21, 10, 0); // thứ Hai
    final today = t(21, 0, 0);

    test('1. đang diễn ra', () {
      expect(yuiSays([study('Mạng máy tính', t(21, 9, 0), t(21, 11, 0))], today, now), 'Bạn đang có Mạng máy tính tới 11:00 nè.');
    });

    test('1. ca qua đêm bắt đầu từ hôm qua vẫn đang diễn ra', () {
      expect(yuiSays([ExamEvent(title: 'Ca đêm', startsAt: t(20, 21, 0), endsAt: t(21, 11, 0))], today, now), 'Bạn đang có Ca đêm tới 11:00 nè.');
    });

    test('2. bắt đầu trong 60 phút (mốc 60 tính, 61 thì không)', () {
      expect(yuiSays([study('Họp nhóm', t(21, 10, 20), t(21, 11, 0))], today, now), 'Còn 20 phút nữa là tới Họp nhóm đó!');
      expect(yuiSays([study('Họp nhóm', t(21, 11, 0), t(21, 12, 0))], today, now), 'Còn 60 phút nữa là tới Họp nhóm đó!');
      expect(yuiSays([study('Họp nhóm', t(21, 11, 1), t(21, 12, 0))], today, now), isNot(contains('phút nữa')));
    });

    test('3. xem ngày khác: có thi, có lịch, rảnh', () {
      final friday = t(25, 0, 0);
      expect(yuiSays([exam('Cơ sở dữ liệu', t(25, 9, 20), t(25, 11, 35))], friday, now), 'Thứ 6 bạn có thi Cơ sở dữ liệu lúc 09:20, ôn bài nha!');
      expect(yuiSays([study('A', t(25, 13, 0), t(25, 14, 0)), study('B', t(25, 7, 0), t(25, 8, 0))], friday, now), 'Thứ 6 bạn có 2 lịch, sớm nhất lúc 07:00.');
      expect(yuiSays([], friday, now), 'Thứ 6 bạn rảnh.');
      expect(yuiSays([], t(27, 0, 0), now), 'Chủ nhật bạn rảnh.');
    });

    test('3. thứ tự ưu tiên: đang diễn ra và sắp bắt đầu thắng việc xem ngày khác', () {
      final busy = [study('Mạng máy tính', t(21, 9, 0), t(21, 11, 0))];
      expect(yuiSays(busy, t(25, 0, 0), now), contains('đang có'));
      expect(yuiSays([study('Họp', t(21, 10, 30), t(21, 11, 0))], t(25, 0, 0), now), contains('phút nữa'));
    });

    test('4. lịch thi trong 14 ngày: hôm nay, ngày mai, n ngày', () {
      expect(yuiSays([exam('Cơ sở dữ liệu', t(24, 9, 0), t(24, 11, 0))], today, now), 'Còn 3 ngày nữa là thi Cơ sở dữ liệu, ôn bài nha!');
      expect(yuiSays([exam('Toán', t(21, 15, 0), t(21, 17, 0))], today, now), 'Hôm nay thi Toán lúc 15:00, cố lên nha!');
      expect(yuiSays([exam('Toán', t(22, 7, 0), t(22, 9, 0))], today, now), 'Ngày mai thi Toán, ôn bài nha!');
      expect(yuiSays([exam('Toán', t(4, 9, 0, month: 1).copyWith(year: 2027), t(4, 11, 0, month: 1).copyWith(year: 2027))], today, now), contains('Còn 14 ngày'));
      expect(yuiSays([exam('Toán', t(5, 9, 0, month: 1).copyWith(year: 2027), t(5, 11, 0, month: 1).copyWith(year: 2027))], today, now), 'Hôm nay bạn rảnh, nghỉ ngơi chút nha.'); // 15 ngày: chưa nhắc
    });

    test('4. mốc nửa đêm: tính theo ngày trên lịch, không theo 24 giờ', () {
      final late = t(21, 23, 0);
      expect(yuiSays([exam('Toán', t(22, 7, 0), t(22, 9, 0))], today, late), 'Ngày mai thi Toán, ôn bài nha!'); // chỉ cách 8 giờ
      expect(yuiSays([exam('Toán', t(23, 7, 0), t(23, 9, 0))], today, late), 'Còn 2 ngày nữa là thi Toán, ôn bài nha!'); // cách 32 giờ
      final justBefore = t(21, 23, 59);
      expect(yuiSays([study('Ca sớm', t(22, 0, 30), t(22, 2, 0))], today, justBefore), 'Còn 31 phút nữa là tới Ca sớm đó!');
      final justAfter = t(22, 0, 1);
      expect(yuiSays([exam('Toán', t(22, 23, 0), t(22, 23, 30))], t(22, 0, 0), justAfter), 'Hôm nay thi Toán lúc 23:00, cố lên nha!');
    });

    test('5. hôm nay còn lịch', () {
      expect(yuiSays([study('Lập trình', t(21, 12, 30), t(21, 14, 45)), study('Họp', t(21, 16, 0), t(21, 17, 0))], today, now), 'Hôm nay còn 2 lịch, kế tiếp là Lập trình lúc 12:30.');
    });

    test('6. rảnh', () {
      expect(yuiSays([], today, now), 'Hôm nay bạn rảnh, nghỉ ngơi chút nha.');
      expect(yuiSays([study('Đã xong', t(21, 7, 0), t(21, 8, 0))], today, now), 'Hôm nay bạn rảnh, nghỉ ngơi chút nha.');
    });
  });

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
}
