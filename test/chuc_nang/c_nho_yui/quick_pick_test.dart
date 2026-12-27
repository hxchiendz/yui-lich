// Test giao diện chọn nhanh ở màn Nhờ Yui: bấm đủ bước rồi gửi, Tên khác, Quay lại / Làm lại, Yui hỏi lại, bề rộng 360.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chuc_nang/c_nho_yui/assistant.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  Future<MemoryStore> store() async {
    final s = MemoryStore();
    await s.addSchedules([study('Toán', day(-3, 7), day(-3, 9), place: 'A2-301')]);
    return s;
  }

  Future<void> open(WidgetTester tester, MemoryStore s, Assistant a, {double textScale = 1}) async {
    await pumpApp(tester, s, assistant: a, textScale: textScale);
    await openAddSheet(tester, 'Nhờ Yui');
    await tester.pumpAndSettle();
  }

  Future<void> pick(WidgetTester tester, String label) async {
    final f = find.widgetWithText(OutlinedButton, label);
    await tester.ensureVisible(f); // ở chữ x2 phần dưới tự cuộn
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  String title(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('quickTitle'))).data!;
  String summary(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('quickSummary'))).data!;

  Future<void> pickAllWithPeriod(WidgetTester tester) async {
    await pick(tester, 'Lịch học');
    await pick(tester, 'Toán'); // tên gần đây lấy từ lịch đang có
    await pick(tester, 'Mai');
    await pick(tester, 'Tiết 1-3');
    await pick(tester, 'A2-301');
    await pick(tester, '15 phút');
    await pick(tester, '10 tuần');
  }

  testWidgets('bấm đủ bước (chọn tiết bỏ bước 4), rồi gửi một lần với câu "từ … tới …"', (tester) async {
    final done = Completer<AssistantReply>();
    final fake = FakeAssistant((_, _) => done.future);
    await open(tester, await store(), fake);
    expect(title(tester), 'Bước 1/7 · Việc gì');
    await pick(tester, 'Lịch học');
    expect(title(tester), 'Bước 1/7 · Tên gì');
    await pick(tester, 'Toán');
    expect(title(tester), 'Bước 2/7 · Ngày nào');
    await pick(tester, 'Mai');
    expect(title(tester), 'Bước 3/7 · Bắt đầu lúc');
    await pick(tester, 'Tiết 1-3');
    expect(title(tester), 'Bước 5/7 · Ở đâu'); // bỏ bước 4
    await pick(tester, 'A2-301');
    await pick(tester, '15 phút');
    await pick(tester, '10 tuần');
    expect(find.byKey(const Key('quickTitle')), findsNothing);
    expect(summary(tester), contains('06:45–09:00 · A2-301 · nhắc 15 phút · lặp 10 tuần'));
    expect(fake.calls, 0); // bấm chọn không gọi AI

    await tester.tap(find.byKey(const Key('quickSend')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('quickSend')), warnIfMissed: false); // bấm lần hai khi Yui đang nghĩ
    await tester.pump();
    expect(fake.calls, 1);
    expect(fake.sent.single.last.text, contains('từ 06:45 tới 09:00'));
    done.complete(const AssistantReply('Yui soạn xong rồi.', []));
    await tester.pumpAndSettle();
    expect(fake.calls, 1);
  });

  testWidgets('Yui soạn xong: thẻ lịch hiện và thanh chọn nhanh nhường chỗ', (tester) async {
    final fake = FakeAssistant((_, _) async => AssistantReply('Xong', [Proposal(ScheduleItem.create(ScheduleKind.study, title: 'Toán', startsAt: day(1, 7), endsAt: day(1, 9)), 1)]));
    await open(tester, await store(), fake);
    await pickAllWithPeriod(tester);
    await tester.tap(find.byKey(const Key('quickSend')));
    await tester.pumpAndSettle();
    expect(find.text('Lịch học: Toán'), findsOneWidget);
    expect(find.byKey(const Key('quickTitle')), findsNothing);
    expect(find.byKey(const Key('quickSend')), findsNothing);
    expect(fake.calls, 1);
  });

  testWidgets('Yui hỏi lại: giữ các lựa chọn, hiện bước 4 khi không biết bước nào, chọn lại rồi gửi tiếp', (tester) async {
    final fake = FakeAssistant((_, _) async => const AssistantReply('Yui chưa rõ, bạn nói lại giúp nhé.', []));
    await open(tester, await store(), fake);
    await pickAllWithPeriod(tester);
    await tester.tap(find.byKey(const Key('quickSend')));
    await tester.pumpAndSettle();
    expect(title(tester), 'Bước 4/7 · Kéo dài bao lâu');
    expect(find.byKey(const Key('quickSummary')), findsOneWidget); // vẫn còn lựa chọn cũ
    await pick(tester, '2 tiếng');
    expect(find.byKey(const Key('quickSend')), findsOneWidget);
    await tester.tap(find.byKey(const Key('quickSend')));
    await tester.pumpAndSettle();
    expect(fake.calls, 2);
  });

  testWidgets('Tên khác: chữ gõ vào ô nhập thành tên, chưa gọi AI', (tester) async {
    final fake = FakeAssistant((_, _) async => const AssistantReply('', []));
    await open(tester, await store(), fake);
    await pick(tester, 'Lịch thi');
    await pick(tester, 'Tên khác');
    expect(find.textContaining('Gõ tên vào ô bên dưới'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('assistantInput')), 'Cơ sở dữ liệu');
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    expect(summary(tester), 'Lịch thi Cơ sở dữ liệu');
    expect(title(tester), 'Bước 2/7 · Ngày nào');
    expect(fake.calls, 0);
  });

  testWidgets('Quay lại bỏ lựa chọn cuối, Làm lại về bước 1', (tester) async {
    await open(tester, await store(), FakeAssistant((_, _) async => const AssistantReply('', [])));
    await pick(tester, 'Lịch học');
    await pick(tester, 'Toán');
    expect(title(tester), 'Bước 2/7 · Ngày nào');
    await tester.tap(find.byKey(const Key('quickBack')));
    await tester.pumpAndSettle();
    expect(title(tester), 'Bước 1/7 · Tên gì');
    await tester.tap(find.byKey(const Key('quickReset')));
    await tester.pumpAndSettle();
    expect(title(tester), 'Bước 1/7 · Việc gì');
    expect(find.byKey(const Key('quickSummary')), findsNothing);
  });

  testWidgets('Chọn ngày mở lịch chọn; ca làm không có nút Tiết', (tester) async {
    await open(tester, await store(), FakeAssistant((_, _) async => const AssistantReply('', [])));
    await pick(tester, 'Ca làm');
    await pick(tester, 'Tên khác');
    await tester.enterText(find.byKey(const Key('assistantInput')), 'Ca tối');
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    await pick(tester, 'Chọn ngày');
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tapAt(const Offset(2, 2)); // chạm ngoài để đóng
    await tester.pumpAndSettle();
    await pick(tester, 'T2');
    expect(find.textContaining('Tiết'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, '21:00'), findsOneWidget);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('bề rộng 360, chữ x$scale: các bước không tràn', (tester) async {
      await open(tester, await store(), FakeAssistant((_, _) async => const AssistantReply('', [])), textScale: scale);
      await pick(tester, 'Lịch học');
      await pick(tester, 'Toán');
      await pick(tester, 'Mai');
      expect(tester.takeException(), isNull);
      await pick(tester, 'Tiết 7-11');
      await pick(tester, 'A2-301');
      await pick(tester, '1 tiếng');
      await pick(tester, 'Không');
      expect(tester.takeException(), isNull);
    });
  }
}
