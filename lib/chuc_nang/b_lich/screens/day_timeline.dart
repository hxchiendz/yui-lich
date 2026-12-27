// Trục thời gian trong ngày (kiểu Structured): cột giờ, icon tròn màu theo loại trên đường dọc, thẻ lịch cao theo thời lượng, dòng "Rảnh …", vạch "bây giờ".
// Kiến thức: Lesson 4 (Row, Column, Stack, Container, Icon), Lesson 5 (StatelessWidget, callback), Lesson 2 (List, vòng lặp). Thêm ngoài lesson: IntrinsicHeight.
import 'package:material_ui/material_ui.dart';

import '../../d_bai_tap/models/task_item.dart';
import '../../e_diem_danh/models/attendance.dart';
import '../models/holiday.dart';
import '../models/schedule_item.dart';
import '../../../chung/theme.dart';
import '../../../chung/ui.dart';
import '../../../chung/yui_lottie.dart';

/// Hai lịch cách nhau từ bao nhiêu phút thì hiện dòng "Rảnh …".
const freeGapMinutes = 30;

/// Chiều cao tối thiểu của thẻ theo thời lượng: dài hơn thì cao hơn, có chặn dưới và chặn trên.
double cardMinHeight(ScheduleItem i) => (56 + i.endsAt.difference(i.startsAt).inMinutes * .4).clamp(72.0, 160.0);

class DayTimeline extends StatelessWidget {
  const DayTimeline({super.key, required this.day, required this.items, required this.now, required this.onOpen, this.holiday, this.due = const [], this.onOpenTask, this.marks = const {}});

  final Map<String, AttendanceStatus> marks;

  final List<TaskItem> due; // bài chưa xong có hạn trong [day]
  final ValueChanged<TaskItem>? onOpenTask;

  final DateTime day;
  final List<ScheduleItem> items; // lịch bắt đầu trong [day], đã xếp theo giờ
  final DateTime now;
  final ValueChanged<ScheduleItem> onOpen;
  final Holiday? holiday;

  static const _track = 32.0;

  double _timeWidth(BuildContext context) => 52 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);

  Widget _nowLine(BuildContext context, {Key? key}) {
    final color = nowLineColor(Theme.of(context).brightness);
    return SizedBox(
      key: key,
      height: 20,
      child: Row(children: [
        SizedBox(width: _timeWidth(context), child: Text(fmtTime(now), maxLines: 1, style: TextStyle(color: color, fontSize: Sizes.caption, fontWeight: FontWeight.w700, fontFeatures: tabularFigures))),
        SizedBox(width: _track, child: Center(child: Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: color)))),
        Expanded(child: Container(height: 2, color: color)),
      ]),
    );
  }

  Widget _gap(BuildContext context, Duration d) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Row(children: [
        SizedBox(width: _timeWidth(context)),
        SizedBox(width: _track, child: Center(child: Container(width: 2, height: 24, color: scheme.outlineVariant))),
        const SizedBox(width: Space.md),
        Expanded(child: Text('Rảnh ${fmtDuration(d)}', style: TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: .8), fontSize: Sizes.caption, fontStyle: FontStyle.italic))),
      ]),
    );
  }

  Widget _row(BuildContext context, ScheduleItem item) {
    final scheme = Theme.of(context).colorScheme;
    final style = kindStyle(context, item.kind);
    final overnight = !sameDay(item.startsAt, item.endsAt);
    final past = !item.endsAt.isAfter(now);
    final inProgress = !item.startsAt.isAfter(now) && item.endsAt.isAfter(now);
    final fraction = inProgress ? now.difference(item.startsAt).inSeconds / item.endsAt.difference(item.startsAt).inSeconds : null;
    final mark = item.kind == ScheduleKind.study ? marks[item.id] : null;
    final label = [kindLabel(item.kind), if (overnight) '→ ${fmtTime(item.endsAt)} hôm sau', ?mark?.badge].join(' · ');
    final row = IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: _timeWidth(context),
          child: Padding(
            padding: const EdgeInsets.only(top: Space.md),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(fmtTime(item.startsAt), maxLines: 1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: Sizes.body, fontFeatures: tabularFigures)),
              if (!overnight) Text(fmtTime(item.endsAt), maxLines: 1, style: TextStyle(fontSize: Sizes.caption, color: scheme.onSurfaceVariant, fontFeatures: tabularFigures)),
            ]),
          ),
        ),
        SizedBox(
          width: _track,
          child: Stack(alignment: Alignment.topCenter, children: [
            Positioned(top: _track / 2, bottom: 0, child: Container(width: 2, color: scheme.outlineVariant)),
            Padding(padding: const EdgeInsets.only(top: Space.sm), child: KindBadge(item.kind, size: _track)),
          ]),
        ),
        const SizedBox(width: Space.md),
        Expanded(
          child: Card(
            color: style.tint(scheme),
            margin: const EdgeInsets.only(bottom: Space.sm),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onOpen(item),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: cardMinHeight(item)),
                child: Padding(
                  padding: const EdgeInsets.all(Space.md),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurface, fontWeight: FontWeight.w700, fontSize: Sizes.cardTitle))),
                      if (item.seriesId != null) Padding(padding: const EdgeInsets.only(left: Space.xs), child: Icon(Icons.repeat, size: 16, color: scheme.onSurfaceVariant, semanticLabel: 'Lịch lặp')),
                      if (item.remindMinutes != null) Padding(padding: const EdgeInsets.only(left: Space.xs), child: Icon(Icons.notifications_active_outlined, size: 16, color: scheme.onSurfaceVariant, semanticLabel: 'Có nhắc')),
                    ]),
                    if (item.place.isNotEmpty) Text(item.place, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurface, fontSize: Sizes.body)),
                    Text(label, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: Sizes.caption)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
    // Đang diễn ra: vạch chỉ chạy ở cột giờ + đường dọc (dừng trước thẻ), và nằm dưới phần ghi giờ của hàng.
    final child = fraction == null
        ? row
        : Stack(children: [
            row,
            Positioned(
              left: 0,
              top: Space.md + MediaQuery.textScalerOf(context).scale(40),
              bottom: Space.sm,
              width: _timeWidth(context) + _track + Space.md,
              child: IgnorePointer(child: Align(alignment: Alignment(0, -1 + 2 * fraction), child: _nowLine(context, key: const Key('nowLine')))),
            ),
          ]);
    return Opacity(opacity: past ? .55 : 1, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final today = sameDay(day, now);
    final rows = <Widget>[];
    var nowPlaced = !today;
    DateTime? coveredUntil;
    for (final item in items) {
      if (coveredUntil != null && item.startsAt.difference(coveredUntil).inMinutes >= freeGapMinutes) rows.add(_gap(context, item.startsAt.difference(coveredUntil)));
      final inProgress = !item.startsAt.isAfter(now) && item.endsAt.isAfter(now);
      if (!nowPlaced && now.isBefore(item.startsAt)) {
        rows.add(_nowLine(context, key: const Key('nowLine')));
        nowPlaced = true;
      }
      if (inProgress) nowPlaced = true; // vạch nằm ngay trong thẻ đang diễn ra
      rows.add(_row(context, item));
      if (coveredUntil == null || item.endsAt.isAfter(coveredUntil)) coveredUntil = item.endsAt;
    }
    if (!nowPlaced && items.isNotEmpty) rows.add(_nowLine(context, key: const Key('nowLine'))); // mọi lịch trong ngày đã qua
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (holiday != null)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.sm),
          child: Text('🎉 ${holiday!.localName}', style: TextStyle(color: scheme.error, fontWeight: FontWeight.w700)),
        ),
      for (final t in due)
        InkWell(
          onTap: () => onOpenTask?.call(t),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.md),
            child: Text('📌 Hạn nộp: ${t.title} lúc ${fmtTime(t.dueAt)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: Sizes.body)),
          ),
        ),
      if (items.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.xl),
          child: Column(children: [
            const YuiLottie('lap_lanh', width: 56, height: 56, repeat: false),
            const SizedBox(height: Space.sm),
            Text('Ngày này trống. Bấm + để thêm, hoặc Nhờ Yui xếp lịch.', textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant)),
          ]),
        ),
      ...rows,
    ]);
  }
}
