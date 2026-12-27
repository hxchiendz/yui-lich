// Test cuộn: app tắt hiệu ứng giãn (stretch/glow) khi cuộn quá đầu/cuối ở mọi tab.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';

import '../test_helpers.dart';

void main() {
  setUp(mockNotifications);

  testWidgets('Lịch, Công việc, Cài đặt không có hiệu ứng giãn khi kéo quá đầu', (t) async {
    await pumpApp(t, MemoryStore(withSample: true));
    for (final tab in ['Lịch', 'Công việc', 'Cài đặt']) {
      await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)));
      await t.pumpAndSettle();
      await t.fling(find.byType(Scrollable).first, const Offset(0, 400), 1000, warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byType(StretchingOverscrollIndicator), findsNothing, reason: tab);
      expect(find.byType(GlowingOverscrollIndicator), findsNothing, reason: tab);
      await t.pumpAndSettle();
    }
  });
}
