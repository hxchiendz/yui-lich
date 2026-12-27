// Lịch tháng thu gọn được: mặc định một hàng tuần, kéo tay cầm hoặc vuốt xuống để mở cả tháng, vuốt lên để thu lại, vuốt ngang để đổi tuần/tháng.
// Kiến thức: Lesson 4 (Row, Column, Container), Lesson 5 (StatelessWidget, callback, chạm). Thêm ngoài lesson: AnimatedSize, GestureDetector kéo.
import 'package:material_ui/material_ui.dart';

import '../models/holiday.dart';
import '../models/schedule_item.dart';
import '../../../chung/theme.dart';
import '../../../chung/ui.dart';

/// Tối đa 3 loại lịch khác nhau của một ngày (theo thứ tự giờ), mỗi loại một chấm màu.
List<ScheduleKind> dotKinds(List<ScheduleItem> items, DateTime day) {
  final onDay = [for (final i in items) if (sameDay(i.startsAt, day)) i]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  return {for (final i in onDay) i.kind}.take(3).toList();
}

class MonthStrip extends StatelessWidget {
  const MonthStrip({
    super.key,
    required this.selected,
    required this.expanded,
    required this.items,
    required this.holidays,
    required this.onSelect,
    required this.onExpanded,
    required this.onStep,
    this.dueDays = const {},
  });

  final Set<DateTime> dueDays; // ngày có bài chưa nộp: thêm một chấm tím

  final DateTime selected;
  final bool expanded; // false: một hàng tuần, true: cả tháng
  final List<ScheduleItem> items;
  final List<Holiday> holidays;
  final void Function(DateTime day, int column) onSelect;
  final ValueChanged<bool> onExpanded;
  final ValueChanged<int> onStep; // -1 / +1: tuần (hoặc tháng khi đang mở) trước / sau

  /// Ô ngày: hôm nay có viền màu chủ đạo, ngày chọn nền đặc, ngày lễ số đỏ, Chủ nhật số nhạt hơn, dưới số là tối đa 3 chấm màu.
  Widget _cell(BuildContext context, DateTime day, int column, bool inMonth) {
    final scheme = Theme.of(context).colorScheme;
    final isSelected = sameDay(day, selected);
    final holiday = holidayOn(holidays, day) != null;
    final base = holiday ? scheme.error : (day.weekday == DateTime.sunday ? scheme.onSurface.withValues(alpha: .6) : scheme.onSurface);
    final textColor = isSelected ? scheme.onPrimary : (inMonth ? base : base.withValues(alpha: .38));
    final motion = !MediaQuery.disableAnimationsOf(context);
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.card),
      onTap: () => onSelect(day, column),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.xs),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedContainer(
            duration: motion ? const Duration(milliseconds: 200) : Duration.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? scheme.primary : Colors.transparent,
              border: !isSelected && sameDay(day, DateTime.now()) ? Border.all(color: scheme.primary, width: 1.5) : null,
            ),
            child: Text('${day.day}', style: TextStyle(fontWeight: FontWeight.w500, color: textColor, fontFeatures: tabularFigures)),
          ),
          const SizedBox(height: Space.xs),
          SizedBox(
            height: 6,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final k in dotKinds(items, day))
                Container(width: 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 1), decoration: BoxDecoration(shape: BoxShape.circle, color: KindStyle.of(Theme.of(context).brightness, k).accent)),
              if (dueDays.contains(day))
                Container(key: Key('dueDot${day.day}'), width: 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 1), decoration: BoxDecoration(shape: BoxShape.circle, color: dueDotColor(Theme.of(context).brightness))),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _row(BuildContext context, DateTime start, DateTime month) => Row(children: [
        for (var c = 0; c < 7; c++)
          Expanded(child: Builder(builder: (context) {
            final day = DateTime(start.year, start.month, start.day + c);
            return _cell(context, day, c, day.month == month.month);
          })),
      ]);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final monday = DateTime(selected.year, selected.month, selected.day - (selected.weekday - 1));
    final first = DateTime(selected.year, selected.month, 1);
    final daysInMonth = DateTime(selected.year, selected.month + 1, 0).day;
    final rows = ((first.weekday - 1) + daysInMonth + 6) ~/ 7;
    final grid = expanded
        ? Column(key: const Key('monthGrid'), children: [
            for (var r = 0; r < rows; r++) _row(context, DateTime(first.year, first.month, 1 - (first.weekday - 1) + r * 7), selected),
          ])
        : Column(key: const Key('weekRow'), children: [_row(context, monday, selected)]);
    final still = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -250) onStep(1);
        if (v > 250) onStep(-1);
      },
      onVerticalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v > 200) onExpanded(true);
        if (v < -200) onExpanded(false);
      },
      child: Column(children: [
        Row(children: [for (final name in weekdayNames) Expanded(child: Center(child: Text(name, style: TextStyle(fontSize: Sizes.caption, color: scheme.onSurfaceVariant))))]),
        still ? grid : AnimatedSize(duration: const Duration(milliseconds: 250), curve: Curves.easeOut, alignment: Alignment.topCenter, child: grid),
        // Tay cầm: chạm hoặc kéo để mở/thu. Vùng chạm cao 48.
        Semantics(
          button: true,
          label: expanded ? 'Thu gọn lịch về một tuần' : 'Mở cả tháng',
          child: InkWell(
            key: const Key('monthHandle'),
            borderRadius: BorderRadius.circular(Radii.chip),
            onTap: () => onExpanded(!expanded),
            child: SizedBox(height: 48, width: double.infinity, child: Align(alignment: const Alignment(0, -.2), child: Container(width: 32, height: 4, decoration: BoxDecoration(color: scheme.outlineVariant, borderRadius: BorderRadius.circular(2))))),
          ),
        ),
      ]),
    );
  }
}
