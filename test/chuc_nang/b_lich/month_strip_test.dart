// Test lịch tháng thu gọn: một hàng tuần ↔ cả tháng (chạm tay cầm, vuốt dọc), vuốt ngang đổi kỳ, chấm màu tối đa 3, ngày lễ và Chủ nhật.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/holiday.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chuc_nang/b_lich/screens/month_strip.dart';
import 'package:yui_lich/chung/theme.dart';

import '../../test_helpers.dart';

/// Khung thử: giữ trạng thái mở/thu và ghi lại các lần vuốt.
class Harness extends StatefulWidget {
  const Harness({super.key, required this.items, this.holidays = const [], this.selected});
  final List<ScheduleItem> items;
  final List<Holiday> holidays;
  final DateTime? selected;

  @override
  State<Harness> createState() => HarnessState();
}

class HarnessState extends State<Harness> {
  bool expanded = false;
  final steps = <int>[];

  @override
  Widget build(BuildContext context) => MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MonthStrip(
              selected: widget.selected ?? DateTime(2026, 12, 26),
              expanded: expanded,
              items: widget.items,
              holidays: widget.holidays,
              onSelect: (_, _) {},
              onExpanded: (v) => setState(() => expanded = v),
              onStep: steps.add,
            ),
          ),
        ),
      );
}

ScheduleItem on(int d, ScheduleKind k, int h) => ScheduleItem.create(k, title: 'x', startsAt: DateTime(2026, 12, d, h), endsAt: DateTime(2026, 12, d, h + 1));

void main() {
  HarnessState state(WidgetTester t) => t.state<HarnessState>(find.byType(Harness));

  testWidgets('mặc định một hàng tuần; chạm tay cầm mở cả tháng, chạm lại thu về', (t) async {
    await t.pumpWidget(const Harness(items: []));
    expect(find.byKey(const Key('weekRow')), findsOneWidget);
    expect(find.text('21'), findsOneWidget); // tuần 21–27/12/2026 (T2 → CN)
    expect(find.text('27'), findsOneWidget);
    expect(find.text('3'), findsNothing); // ngày đầu tháng chưa hiện
    await t.tap(find.byKey(const Key('monthHandle')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('monthGrid')), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    expect(find.text('15'), findsOneWidget);
    await t.tap(find.byKey(const Key('monthHandle')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('weekRow')), findsOneWidget);
    expect(find.text('15'), findsNothing);
  });

  testWidgets('vuốt xuống mở cả tháng, vuốt lên thu lại', (t) async {
    await t.pumpWidget(const Harness(items: []));
    await t.fling(find.text('23'), const Offset(0, 120), 1000);
    await t.pumpAndSettle();
    expect(state(t).expanded, true);
    expect(find.byKey(const Key('monthGrid')), findsOneWidget);
    await t.fling(find.text('15'), const Offset(0, -120), 1000);
    await t.pumpAndSettle();
    expect(state(t).expanded, false);
  });

  testWidgets('vuốt ngang: trái là kỳ sau (+1), phải là kỳ trước (-1)', (t) async {
    await t.pumpWidget(const Harness(items: []));
    await t.fling(find.text('23'), const Offset(-200, 0), 1500);
    await t.fling(find.text('23'), const Offset(200, 0), 1500);
    await t.pumpAndSettle();
    expect(state(t).steps, [1, -1]);
  });

  testWidgets('giảm chuyển động: mở tháng ngay trong một khung hình', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const NoMotion();
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await t.pumpWidget(const Harness(items: []));
    await t.tap(find.byKey(const Key('monthHandle')));
    await t.pump();
    expect(find.byKey(const Key('monthGrid')), findsOneWidget);
    expect(find.byType(AnimatedSize), findsNothing); // bình thường có AnimatedSize, giảm chuyển động thì bỏ hẳn
  });

  testWidgets('bình thường: mở tháng có hiệu ứng AnimatedSize', (t) async {
    await t.pumpWidget(const Harness(items: []));
    expect(find.byType(AnimatedSize), findsOneWidget);
  });

  Finder dots(Color c) => find.byWidgetPredicate((w) => w is Container && w.constraints?.maxWidth == 6 && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).color == c);

  testWidgets('dưới số ngày có tối đa 3 chấm, mỗi loại lịch một màu riêng', (t) async {
    final items = [
      on(22, ScheduleKind.study, 8), // T3 22/12: một loại
      on(23, ScheduleKind.study, 8), on(23, ScheduleKind.study, 10), // T4 23/12: hai lịch cùng loại thành một chấm
      on(24, ScheduleKind.exam, 8), on(24, ScheduleKind.shift, 10), on(24, ScheduleKind.personal, 12), on(24, ScheduleKind.study, 14), // T5 24/12: 4 loại, chỉ 3 chấm đầu
    ];
    expect(dotKinds(items, DateTime(2026, 12, 24)), [ScheduleKind.exam, ScheduleKind.shift, ScheduleKind.personal]);
    expect(dotKinds(items, DateTime(2026, 12, 23)), [ScheduleKind.study]);
    expect(dotKinds(items, DateTime(2026, 12, 25)), isEmpty);
    await t.pumpWidget(Harness(items: items));
    Color c(ScheduleKind k) => KindStyle.of(Brightness.light, k).accent;
    expect(dots(c(ScheduleKind.study)), findsNWidgets(2)); // 22 và 23
    expect(dots(c(ScheduleKind.exam)), findsOneWidget);
    expect(dots(c(ScheduleKind.shift)), findsOneWidget);
    expect(dots(c(ScheduleKind.personal)), findsOneWidget);
  });

  testWidgets('ngày lễ số đỏ, Chủ nhật số nhạt hơn, ngày thường màu chữ thường', (t) async {
    await t.pumpWidget(Harness(items: const [], holidays: [Holiday(date: '2026-12-25', localName: 'Giáng sinh', name: 'Christmas')]));
    final scheme = Theme.of(t.element(find.byType(MonthStrip))).colorScheme;
    Color? colorOf(String s) => t.widget<Text>(find.text(s)).style?.color;
    expect(colorOf('25'), scheme.error); // ngày lễ
    expect(colorOf('27')!.a, lessThan(colorOf('23')!.a)); // Chủ nhật nhạt hơn
    expect(colorOf('23'), scheme.onSurface);
  });
}
