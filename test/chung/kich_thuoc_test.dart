// Test đợt 5 mục H: nút chạm được cao ≥ 48, không tràn ở 360 px với chữ x1.3 / x2, cả sáng và tối.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/app_store.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';

import '../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  Future<void> goTab(WidgetTester t, String name) async {
    await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(name)));
    await t.pumpAndSettle();
  }

  void expectBigButtons(WidgetTester t, String where) {
    for (final f in [find.byType(ButtonStyleButton), find.byType(IconButton), find.byType(FloatingActionButton)]) {
      for (final e in f.evaluate()) {
        final box = e.renderObject! as RenderBox;
        if (!box.attached || !box.hasSize) continue;
        final r = t.getRect(find.byWidget(e.widget).first);
        if (r.top > 780 || r.bottom < 0) continue; // ngoài màn hình
        expect(r.height, greaterThanOrEqualTo(48), reason: '$where: ${e.widget.runtimeType} cao ${r.height}');
        expect(r.width, greaterThanOrEqualTo(40), reason: '$where: ${e.widget.runtimeType} rộng ${r.width}');
      }
    }
  }

  testWidgets('3 tab: nút chạm được cao ≥ 48 ở bề rộng 360', (t) async {
    await pumpApp(t, MemoryStore(withSample: true));
    expectBigButtons(t, 'Lịch');
    await goTab(t, 'Công việc');
    expectBigButtons(t, 'Công việc');
    await goTab(t, 'Cài đặt');
    expectBigButtons(t, 'Cài đặt');
  });

  for (final scale in [1.3, 2.0]) {
    for (final dark in [false, true]) {
      testWidgets('3 tab, chữ x$scale, ${dark ? 'tối' : 'sáng'}: không tràn ở 360 px', (t) async {
        final store = MemoryStore(withSample: true);
        if (dark) await store.saveSettings(const UserSettings(theme: 'dark'));
        await pumpApp(t, store, textScale: scale);
        expect(t.takeException(), isNull);
        await goTab(t, 'Công việc');
        expect(t.takeException(), isNull);
        await goTab(t, 'Cài đặt');
        expect(t.takeException(), isNull);
        await t.drag(find.byType(Scrollable).first, const Offset(0, -2000));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });
    }
  }
}
