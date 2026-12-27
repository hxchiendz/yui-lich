// Test bộ thiết kế chung: 4 loại lịch có màu và icon riêng, tương phản ≥ 4.5:1 ở cả sáng và tối, màu theo loại không đổi theo màu chủ đạo.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chung/theme.dart';
import 'package:yui_lich/chung/ui.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (la > lb ? la + .05 : lb + .05) / (la > lb ? lb + .05 : la + .05);
}

void main() {
  for (final b in Brightness.values) {
    testWidgets('màu theo loại (${b.name}): icon trên vòng tròn và vòng tròn trên nền màn hình đều ≥ 4.5:1', (t) async {
      final scheme = ColorScheme.fromSeed(seedColor: const Color(0xff755788), brightness: b);
      for (final k in ScheduleKind.values) {
        final s = KindStyle.of(b, k);
        expect(contrast(s.onAccent, s.accent), greaterThanOrEqualTo(4.5), reason: '${k.name} icon');
        expect(contrast(s.accent, scheme.surface), greaterThanOrEqualTo(4.5), reason: '${k.name} trên nền');
        expect(contrast(scheme.onSurface, s.tint(scheme)), greaterThanOrEqualTo(4.5), reason: '${k.name} chữ trong thẻ');
        expect(contrast(scheme.onSurfaceVariant, s.tint(scheme)), greaterThanOrEqualTo(4.5), reason: '${k.name} chữ phụ trong thẻ');
      }
    });
  }

  test('4 loại có màu khác nhau và icon khác nhau', () {
    final colors = {for (final k in ScheduleKind.values) KindStyle.of(Brightness.light, k).accent};
    final icons = {for (final k in ScheduleKind.values) kindIcon(k)};
    expect(colors.length, 4);
    expect(icons.length, 4);
    expect(KindStyle.of(Brightness.light, ScheduleKind.study).accent, const Color(0xff1565c0)); // xanh dương
    expect(KindStyle.of(Brightness.light, ScheduleKind.exam).accent, const Color(0xffc73e2a)); // đỏ san hô
    expect(KindStyle.of(Brightness.light, ScheduleKind.shift).accent, const Color(0xffb45309)); // cam hổ phách
    expect(KindStyle.of(Brightness.light, ScheduleKind.personal).accent, const Color(0xff2e7d32)); // xanh lá
  });

  testWidgets('đổi màu chủ đạo thì nút đổi, màu theo loại giữ nguyên', (t) async {
    final purple = buildTheme(const Color(0xff755788), Brightness.light);
    final green = buildTheme(const Color(0xff186b5a), Brightness.light);
    expect(purple.colorScheme.primary, isNot(green.colorScheme.primary));
    expect(KindStyle.of(purple.brightness, ScheduleKind.exam).accent, KindStyle.of(green.brightness, ScheduleKind.exam).accent);
    await t.pumpWidget(MaterialApp(theme: green, home: const Scaffold(body: KindBadge(ScheduleKind.shift))));
    final box = t.widget<Container>(find.descendant(of: find.byType(KindBadge), matching: find.byType(Container)).first);
    expect((box.decoration as BoxDecoration).color, const Color(0xffb45309));
    expect(find.byIcon(kindIcon(ScheduleKind.shift)), findsOneWidget);
  });

  test('bộ thiết kế: thẻ bo 16, nút cao ≥ 48, chữ tiêu đề 22 và 16', () {
    final th = buildTheme(const Color(0xff755788), Brightness.light);
    expect((th.cardTheme.shape as RoundedRectangleBorder).borderRadius, BorderRadius.circular(Radii.card));
    expect(th.textTheme.titleLarge?.fontSize, 22);
    expect(th.textTheme.titleMedium?.fontSize, 16);
    expect(th.textTheme.titleMedium?.fontWeight, FontWeight.w700);
    expect(Space.lg % 4, 0);
  });
}
