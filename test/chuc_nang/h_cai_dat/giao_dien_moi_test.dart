// Test giao diện mới của Cài đặt (nhóm thẻ, Đăng xuất hỏi lại) và danh sách vụ (viền trái theo trạng thái).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/app_store.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';
import 'package:yui_lich/chuc_nang/g_cong_viec/models/work_case.dart';
import 'package:yui_lich/chuc_nang/g_cong_viec/screens/work_screen.dart';
import 'package:yui_lich/chuc_nang/h_cai_dat/screens/settings_screen.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  Future<void> pumpSettings(WidgetTester t, {Future<void> Function()? onSignOut, double scale = 1}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 780);
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await t.pumpWidget(MaterialApp(
      home: SettingsScreen(store: MemoryStore(), settings: const UserSettings(), onSettings: (_) {}, items: const [], onChanged: () {}, email: 'a@b.c', onSignOut: onSignOut),
    ));
    await t.pumpAndSettle();
  }

  testWidgets('Cài đặt chia nhóm có tiêu đề nhỏ; dòng chạm được có mũi tên phải', (t) async {
    await pumpSettings(t, onSignOut: () async {});
    for (final s in ['Hồ sơ', 'Giao diện', 'Học tập', 'Dữ liệu', 'Tài khoản']) {
      await t.scrollUntilVisible(find.text(s), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text(s), findsOneWidget);
    }
    expect(find.widgetWithIcon(ListTile, Icons.chevron_right), findsNWidgets(4)); // Thống kê, Chuyên cần, Sao lưu, Khôi phục
    expect(find.byIcon(Icons.upload_file), findsOneWidget);
    expect(find.byIcon(Icons.download), findsOneWidget);
  });

  testWidgets('Đăng xuất màu đỏ, hỏi lại: Hủy thì không đăng xuất, đồng ý thì gọi onSignOut một lần', (t) async {
    var calls = 0;
    await pumpSettings(t, onSignOut: () async => calls++);
    final btn = find.byKey(const Key('signOut'));
    await t.scrollUntilVisible(btn, 200, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(btn);
    await t.pumpAndSettle();
    final scheme = Theme.of(t.element(btn)).colorScheme;
    expect(t.widget<FilledButton>(btn).style!.backgroundColor!.resolve({}), scheme.error);
    expect(t.getSize(btn).height, greaterThanOrEqualTo(48));
    await t.tap(btn);
    await t.pumpAndSettle();
    expect(find.text('Đăng xuất'), findsWidgets);
    expect(calls, 0); // chưa gọi khi mới hiện hộp hỏi
    await t.tap(find.text('Hủy'));
    await t.pumpAndSettle();
    expect(calls, 0);
    await t.tap(btn);
    await t.pumpAndSettle();
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Đăng xuất')));
    await t.pumpAndSettle();
    expect(calls, 1);
  });

  testWidgets('DEMO không có nhóm Tài khoản và không có nút Đăng xuất', (t) async {
    await pumpSettings(t);
    expect(find.text('Tài khoản'), findsNothing);
    expect(find.byKey(const Key('signOut')), findsNothing);
  });

  testWidgets('Cài đặt không tràn ở 360 px, chữ x2', (t) async {
    await pumpSettings(t, onSignOut: () async {}, scale: 2);
    expect(t.takeException(), isNull);
    await t.scrollUntilVisible(find.byKey(const Key('signOut')), 200, scrollable: find.byType(Scrollable).first);
    expect(t.takeException(), isNull);
  });

  testWidgets('thẻ vụ có viền trái: đỏ chưa xem, vàng đang xử lý, xanh đã đóng', (t) async {
    final now = DateTime.now();
    final cases = [
      WorkCase(id: 'a', driver: 'Chưa xem', createdAt: now),
      WorkCase(id: 'b', driver: 'Đang xử lý', seen: true, createdAt: now),
      WorkCase(id: 'c', driver: 'Đã đóng', seen: true, closedAt: now, createdAt: now),
    ];
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 780);
    addTearDown(t.view.reset);
    Future<void> show(bool open) async {
      await t.pumpWidget(MaterialApp(home: WorkScreen(store: MemoryStore(), cases: cases, onChanged: () {})));
      await t.pumpAndSettle();
      if (!open) {
        await t.tap(find.textContaining('Đã đóng ('));
        await t.pumpAndSettle();
      }
    }

    Color border(String id) => ((t.widget<Container>(find.byKey(Key('caseBorder$id'))).decoration as BoxDecoration).border as Border).left.color;
    await show(true);
    expect(border('a'), Colors.red);
    expect(border('b'), Colors.amber);
    await show(false);
    expect(border('c'), Colors.green);
  });
}
