// Test giao diện mới của Nhờ Yui: bong bóng chat rõ ai nói, thẻ lịch đề xuất theo màu/icon loại, thanh chọn nhanh có "Bước n/7 · …" và thanh tiến độ.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chung/yui_face.dart';
import 'package:yui_lich/chung/theme.dart';
import 'package:yui_lich/chuc_nang/c_nho_yui/assistant.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  Future<void> open(WidgetTester t, {Assistant? assistant}) async {
    await pumpApp(t, MemoryStore(), assistant: assistant);
    await openAddSheet(t, 'Nhờ Yui');
  }

  testWidgets('bong bóng: bạn ở bên phải nền màu chủ đạo, Yui ở bên trái kèm Yui nhỏ', (t) async {
    final bot = FakeAssistant((m, now) async => const AssistantReply('Yui cần hỏi thêm: học môn gì?', []));
    await open(t, assistant: bot);
    await t.enterText(find.byKey(const Key('assistantInput')), 'xếp giúp mình');
    await t.tap(find.byKey(const Key('send')));
    await t.pumpAndSettle();
    final scheme = Theme.of(t.element(find.byType(Scaffold).last)).colorScheme;
    final mine = find.ancestor(of: find.text('xếp giúp mình'), matching: find.byType(Container)).first;
    final yui = find.ancestor(of: find.text('Yui cần hỏi thêm: học môn gì?'), matching: find.byType(Container)).first;
    expect((t.widget<Container>(mine).decoration as BoxDecoration).color, scheme.primary);
    expect((t.widget<Container>(yui).decoration as BoxDecoration).color, scheme.surfaceContainerHigh);
    expect(t.getCenter(find.text('xếp giúp mình')).dx, greaterThan(t.getCenter(find.text('Yui cần hỏi thêm: học môn gì?')).dx));
    expect(find.descendant(of: find.byType(ListView), matching: find.byType(YuiFace)), findsOneWidget); // Yui nhỏ bên cạnh lời Yui
    expect(t.takeException(), isNull);
  });

  testWidgets('thẻ đề xuất dùng đúng màu và icon của loại như ở màn Lịch', (t) async {
    final bot = FakeAssistant((m, now) async => AssistantReply('Xong rồi', [
          Proposal(ScheduleItem.create(ScheduleKind.exam, title: 'Toán', place: 'B1', startsAt: day(1, 9), endsAt: day(1, 11), remindMinutes: 15), 1),
          Proposal(ScheduleItem.create(ScheduleKind.shift, title: 'Ca đêm', startsAt: day(1, 21), endsAt: day(2, 6)), 4),
        ]));
    await open(t, assistant: bot);
    await t.enterText(find.byKey(const Key('assistantInput')), 'x');
    await t.tap(find.byKey(const Key('send')));
    await t.pumpAndSettle();
    final scheme = Theme.of(t.element(find.byType(Scaffold).last)).colorScheme;
    for (final (i, k) in [(0, ScheduleKind.exam), (1, ScheduleKind.shift)]) {
      final card = find.byKey(Key('proposal$i'));
      expect(t.widget<Card>(card).color, KindStyle.of(Brightness.light, k).tint(scheme));
      final badge = find.descendant(of: card, matching: find.byWidgetPredicate((w) => w is KindBadge && w.kind == k));
      expect(badge, findsOneWidget);
    }
    expect(find.textContaining('kết thúc hôm sau'), findsOneWidget);
    expect(find.textContaining('lặp 4 tuần'), findsOneWidget);
  });

  testWidgets('thanh chọn nhanh: "Bước n/7 · …" và thanh tiến độ mảnh tăng theo bước', (t) async {
    await open(t);
    String title() => t.widget<Text>(find.byKey(const Key('quickTitle'))).data!;
    double progress() => t.widget<LinearProgressIndicator>(find.byKey(const Key('quickProgress'))).value!;
    expect(title(), 'Bước 1/7 · Việc gì');
    expect(progress(), closeTo(1 / 7, .001));
    await t.tap(find.text('Lịch học').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Tên khác').last);
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('assistantInput')), 'Toán');
    await t.pumpAndSettle();
    expect(title().startsWith('Bước'), true);
    expect(progress(), greaterThan(0));
  });
}
