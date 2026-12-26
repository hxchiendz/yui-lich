// Test đợt 3: Holiday (JSON), ngày lễ, luật Yui ngày lễ, sao lưu/khôi phục, màn Liên kết, Lottie.
import 'dart:convert';
import 'dart:ui' show AccessibilityFeatures;

import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show MethodCall, SystemChannels, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:yui_lich/config.dart';
import 'package:yui_lich/data/memory_store.dart';
import 'package:yui_lich/data/supabase_store.dart' show describeError;
import 'package:yui_lich/links.dart';
import 'package:yui_lich/models/holiday.dart';
import 'package:yui_lich/models/schedule_item.dart';
import 'package:yui_lich/screens/calendar_screen.dart';
import 'package:yui_lich/screens/links_screen.dart';
import 'package:yui_lich/screens/yui_lottie.dart';
import 'package:yui_lich/services/assistant.dart';
import 'package:yui_lich/services/backup.dart';
import 'package:yui_lich/services/holidays.dart';
import 'package:yui_lich/services/yui_says.dart';

import 'test_helpers.dart';

/// Dio giả: trả về [body] với mã [status], không đụng mạng.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.status, this.body);
  final int status;
  final String body;
  final urls = <String>[];
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? requestStream, Future<void>? cancelFuture) async {
    urls.add(options.uri.toString());
    return ResponseBody.fromString(body, status, headers: {Headers.contentTypeHeader: ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

Dio fakeDio(FakeAdapter a) => Dio()..httpClientAdapter = a;

ScheduleItem item(String title, DateTime start, {ScheduleKind kind = ScheduleKind.study, int? remind}) =>
    ScheduleItem.create(kind, title: title, place: 'A2-301', note: 'ghi chú', startsAt: start, endsAt: start.add(const Duration(hours: 2)), remindMinutes: remind);

class _NoMotion implements AccessibilityFeatures {
  const _NoMotion();
  @override
  bool get disableAnimations => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  group('Holiday (json_serializable)', () {
    const json = '[{"date":"2026-09-02","localName":"Quốc khánh","name":"National Day","countryCode":"VN","fixed":false},'
        '{"date":"2026-05-01","localName":"Ngày Quốc tế lao động","name":"Labour Day"}]';
    test('fromJson / toJson khứ hồi, bỏ qua trường thừa của API', () {
      final h = Holiday.fromJson(jsonDecode(json)[0] as Map<String, dynamic>);
      expect((h.date, h.localName, h.name), ('2026-09-02', 'Quốc khánh', 'National Day'));
      expect(h.toJson(), {'date': '2026-09-02', 'localName': 'Quốc khánh', 'name': 'National Day'});
    });
    test('parseHolidays đọc cả List', () => expect(parseHolidays(jsonDecode(json)).map((h) => h.date), ['2026-09-02', '2026-05-01']));
    test('holidayOn tìm đúng ngày', () {
      final list = parseHolidays(jsonDecode(json));
      expect(holidayOn(list, DateTime(2026, 5, 1, 23))?.name, 'Labour Day');
      expect(holidayOn(list, DateTime(2026, 5, 2)), isNull);
    });
  });

  group('loadHolidays', () {
    test('file dự phòng đọc được, đủ 6 loại ngày lễ cho 2026 và 2027', () async {
      final all = parseHolidays(jsonDecode(await rootBundle.loadString('assets/holidays_vn.json')));
      for (final y in [2026, 2027]) {
        for (final md in ['01-01', '04-30', '05-01', '09-02']) {
          expect(all.any((h) => h.date == '$y-$md'), isTrue, reason: '$y-$md');
        }
        expect(all.where((h) => h.date.startsWith('$y') && h.localName.contains('Tết Nguyên đán')).length, greaterThanOrEqualTo(4));
        expect(all.any((h) => h.date.startsWith('$y') && h.localName.contains('Giỗ Tổ')), isTrue);
      }
    });
    test('offline: chỉ dùng file dự phòng', () async => expect((await loadHolidays(2026, online: false)).length, 20));
    test('API trả về thì ghi đè tên cùng ngày và gọi đúng địa chỉ, chỉ gửi năm', () async {
      final a = FakeAdapter(200, '[{"date":"2026-09-02","localName":"Quốc khánh (API)","name":"National Day"}]');
      final all = await loadHolidays(2026, dio: fakeDio(a));
      expect(all.firstWhere((h) => h.date == '2026-09-02').localName, 'Quốc khánh (API)');
      expect(all.any((h) => h.localName.contains('Giỗ Tổ')), isTrue);
      expect(a.urls, ['$holidayApi/2026/VN', '$holidayApi/2027/VN']);
    });
    test('API lỗi (404) thì vẫn có file dự phòng', () async {
      final all = await loadHolidays(2026, dio: fakeDio(FakeAdapter(404, '{}')));
      expect(all.length, 20);
    });
  });

  group('Yui nói ngày lễ', () {
    final now = DateTime(2026, 4, 29, 8); // mai là 30/4
    final hol = [const Holiday(date: '2026-04-30', localName: 'Ngày Giải phóng miền Nam', name: 'x')];
    test('mai là ngày lễ', () => expect(yuiSays([], DateTime(2026, 4, 29), now, holidays: hol), 'Mai là Ngày Giải phóng miền Nam nè!'));
    test('đang diễn ra và trong 60 phút vẫn nói trước', () {
      expect(yuiSays([item('Toán', DateTime(2026, 4, 29, 7))], now, now, holidays: hol), contains('đang có Toán'));
      expect(yuiSays([item('Toán', DateTime(2026, 4, 29, 8, 30))], now, now, holidays: hol), contains('30 phút nữa'));
    });
    test('đứng trước luật còn lại và không có ngày lễ thì như cũ', () {
      expect(yuiSays([item('Thi', DateTime(2026, 5, 3, 7), kind: ScheduleKind.exam)], now, now, holidays: hol), startsWith('Mai là'));
      expect(yuiSays([], now, now), 'Hôm nay bạn rảnh, nghỉ ngơi chút nha.');
    });
    test('ngày lễ ở 2 ngày nữa chưa nhắc', () => expect(yuiSays([], now, DateTime(2026, 4, 28, 8), holidays: hol), isNot(startsWith('Mai là'))));
  });

  group('sao lưu / khôi phục JSON', () {
    final a = item('Toán', DateTime(2026, 10, 2, 6, 45), remind: 15);
    final b = item('Ca tối', DateTime(2026, 10, 3, 21), kind: ScheduleKind.shift);
    test('sao lưu rồi khôi phục ra đúng lịch', () {
      final back = restoreFromJson(backupJson([a, b]));
      expect(back.bad, 0);
      expect(back.items.map((i) => (i.kind, i.title, i.place, i.note, i.startsAt, i.endsAt, i.remindMinutes)), [for (final i in [a, b]) (i.kind, i.title, i.place, i.note, i.startsAt, i.endsAt, i.remindMinutes)]);
      expect(jsonDecode(backupJson([a]))['version'], 1);
    });
    test('dòng sai bị bỏ đúng dòng và đếm đúng', () {
      final data = jsonDecode(backupJson([a, b])) as Map<String, dynamic>;
      final rows = data['schedules'] as List;
      rows.addAll([
        {'kind': 'lạ', 'title': 'x', 'starts_at': '2026-01-01T00:00:00Z', 'ends_at': '2026-01-01T01:00:00Z'}, // loại lạ
        {'kind': 'study', 'title': '  ', 'starts_at': '2026-01-01T00:00:00Z', 'ends_at': '2026-01-01T01:00:00Z'}, // tên trống
        {'kind': 'study', 'title': 'Ngược', 'starts_at': '2026-01-01T02:00:00Z', 'ends_at': '2026-01-01T01:00:00Z'}, // kết thúc trước bắt đầu
        {'kind': 'study', 'title': 'Hỏng ngày', 'starts_at': 'hôm qua', 'ends_at': '2026-01-01T01:00:00Z'},
        {'kind': 'study', 'title': 'Nhắc lạ', 'starts_at': '2026-01-01T00:00:00Z', 'ends_at': '2026-01-01T01:00:00Z', 'remind_minutes': 7},
        'không phải map',
      ]);
      final back = restoreFromJson(jsonEncode(data));
      expect(back.items.map((i) => i.title), ['Toán', 'Ca tối']);
      expect(back.bad, 6);
    });
    test('chuỗi không phải JSON hoặc sai dạng thì ném FormatException tiếng Việt', () {
      for (final bad in ['xin chào', '[]', '{"version":2,"schedules":[]}', '{"version":1}']) {
        expect(() => restoreFromJson(bad), throwsA(isA<FormatException>()), reason: bad);
      }
    });
  });

  group('describeError', () {
    test('không lộ nguyên văn lỗi lạ', () {
      expect(describeError(Exception('chi-tiet-bi-mat-123')), isNot(contains('chi-tiet-bi-mat-123')));
      expect(describeError(const PostgrestException(message: 'cot-nao-do-123')), isNot(contains('cot-nao-do-123')));
    });
  });

  group('giao diện', () {
    testWidgets('màn Liên kết có đủ link, không lộ khóa', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 780);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: LinksScreen(email: 'a@b.c')));
      for (final l in appLinks) {
        await tester.scrollUntilVisible(find.text(l.url), 200, scrollable: find.byType(Scrollable).first);
        expect(find.text(l.name), findsOneWidget);
      }
      expect(appLinks.length, 10);
      expect(appLinks.any((l) => l.url == supabaseUrl) && appLinks.any((l) => l.url == '$supabaseUrl/functions/v1/ai-schedule'), isTrue);
      final texts = [for (final t in tester.widgetList<Text>(find.byType(Text, skipOffstage: false))) t.data ?? ''];
      await tester.scrollUntilVisible(find.text('Thông tin'), -200, scrollable: find.byType(Scrollable).first);
      expect(texts.where((t) => t.contains('sb_') || t.contains(supabaseKey)), isEmpty);
      // chữ "key" chỉ được có trong địa chỉ Google AI Studio (…/apikey), không có ở đâu khác
      expect(texts.where((t) => t.toLowerCase().contains('key')), everyElement('https://aistudio.google.com/apikey'));
      expect(find.text('Đang đăng nhập: a@b.c'), findsOneWidget);
    });

    testWidgets('Sao chép báo "Đã sao chép"; Mở không được thì báo lỗi, không crash', (tester) async {
      String? copied;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
        return null;
      });
      await tester.pumpWidget(const MaterialApp(home: LinksScreen()));
      await tester.tap(find.text('Sao chép').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Đã sao chép'), findsOneWidget);
      expect(copied, appLinks.first.url);
      await tester.tap(find.text('Mở').first); // máy test không có trình duyệt
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200))); // cho lời gọi nền tảng trả lời
      await tester.pumpAndSettle();
      expect(find.textContaining('Không mở được liên kết'), findsOneWidget);
      expect(tester.takeException(), isNull);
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

    testWidgets('Lottie: file tự viết đọc được; giảm chuyển động thì đứng yên', (tester) async {
      for (final n in ['dang_nghi', 'lap_lanh']) {
        final c = await LottieComposition.fromByteData(await rootBundle.load('assets/lottie/$n.json'));
        expect(c.duration.inMilliseconds, 2000, reason: n);
        expect(c.layers, isNotEmpty);
      }
      await tester.pumpWidget(const MaterialApp(home: YuiLottie('dang_nghi')));
      await tester.pump();
      expect(tester.widget<Lottie>(find.byType(Lottie)).animate, isTrue);
      tester.platformDispatcher.accessibilityFeaturesTestValue = const _NoMotion();
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(const MaterialApp(home: YuiLottie('dang_nghi')));
      await tester.pump();
      expect(tester.widget<Lottie>(find.byType(Lottie)).animate, isFalse);
    });

    testWidgets('Cài đặt: sao lưu hiện JSON, khôi phục báo X lịch / Y dòng sai, hỏi lại, thêm mà không xóa lịch cũ', (tester) async {
      final store = MemoryStore(withSample: true);
      final before = (await store.loadSchedules()).length;
      await pumpApp(tester, store);
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Cài đặt')));
      await tester.pumpAndSettle();
      Future<void> tapText(String t) async {
        await tester.scrollUntilVisible(find.text(t), 200, scrollable: find.byType(Scrollable).first);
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
  });
}
