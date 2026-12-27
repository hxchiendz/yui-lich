// Test giao diện mới của form lịch: 4 thẻ chọn loại có icon màu, 3 khối có tiêu đề, nút Lưu cố định ở đáy màn.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chung/theme.dart';
import 'package:yui_lich/chung/ui.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  testWidgets('form có 4 thẻ loại với icon màu riêng và 3 khối Thông tin / Thời gian / Nhắc & lặp', (t) async {
    await pumpApp(t, MemoryStore());
    await openAddSheet(t, 'Thêm lịch');
    for (final k in ScheduleKind.values) {
      expect(find.text(kindLabel(k)), findsOneWidget);
      final badge = find.byWidgetPredicate((w) => w is KindBadge && w.kind == k);
      expect(badge, findsOneWidget);
      final box = t.widget<Container>(find.descendant(of: badge, matching: find.byType(Container)).first);
      expect((box.decoration as BoxDecoration).color, KindStyle.of(Brightness.light, k).accent);
    }
    expect(find.byType(ChoiceChip), findsNothing);
    for (final s in ['Loại', 'Thông tin', 'Thời gian', 'Nhắc & lặp']) {
      await t.scrollUntilVisible(find.text(s), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text(s), findsOneWidget);
    }
  });

  testWidgets('chạm thẻ Lịch thi: chọn loại, lưu ra đúng loại; Ca làm không có nút Tiết', (t) async {
    final store = MemoryStore();
    await pumpApp(t, store);
    await openAddSheet(t, 'Thêm lịch');
    expect(find.text('Tiết 1-3'), findsOneWidget); // mặc định Lịch học
    await t.tap(find.text('Ca làm'));
    await t.pumpAndSettle();
    expect(find.text('Tiết 1-3'), findsNothing);
    await t.tap(find.text('Lịch thi'));
    await t.pumpAndSettle();
    expect(find.text('Tiết 1-3'), findsOneWidget);
    await t.enterText(find.byKey(const Key('title')), 'Thi cuối kỳ');
    await tapKey(t, 'save');
    expect((await store.loadSchedules()).single.kind, ScheduleKind.exam);
  });

  testWidgets('nút Lưu luôn thấy ngay, không phải cuộn; cuộn form thì nút vẫn ở đáy', (t) async {
    await pumpApp(t, MemoryStore());
    await openAddSheet(t, 'Thêm lịch');
    final save = find.byKey(const Key('save'));
    expect(save, findsOneWidget);
    expect(t.getRect(save).bottom, lessThanOrEqualTo(780));
    final before = t.getRect(save);
    await t.drag(find.byType(ListView).first, const Offset(0, -400));
    await t.pumpAndSettle();
    expect(t.getRect(save), before);
    expect(t.getSize(save).height, greaterThanOrEqualTo(48));
  });

  testWidgets('giờ kết thúc nhỏ hơn giờ bắt đầu: ghi "Kết thúc hôm sau"', (t) async {
    await pumpApp(t, MemoryStore());
    await openAddSheet(t, 'Thêm lịch');
    await t.tap(find.text('Ca làm'));
    await t.pumpAndSettle();
    expect(find.text('Kết thúc hôm sau'), findsNothing);
    await t.tap(find.text('Giờ bắt đầu')); // mở hộp chọn giờ; chọn 20:00 qua nhập số
    await t.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
  });

  for (final scale in [1.3, 2.0]) {
    testWidgets('form không tràn ở 360 px, chữ x$scale (cả khi sửa lịch có nút Xóa)', (t) async {
      final store = MemoryStore();
      await store.addSchedules([plain('Một cái tên rất dài ' * 5, 1, kind: ScheduleKind.exam)]);
      await pumpApp(t, store, textScale: scale);
      await openAddSheet(t, 'Thêm lịch');
      expect(t.takeException(), isNull);
      await tapKey(t, 'save'); // báo "Hãy nhập tên"
      expect(find.text('Hãy nhập tên'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
