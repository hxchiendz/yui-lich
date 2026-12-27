// Thẻ gộp "Đang diễn ra / Tiếp theo" và Yui: hàng trên là Yui nhỏ + lịch hiện tại (thanh tiến độ) hoặc lịch kế (còn bao lâu), bong bóng câu nói nằm dưới.
// Kiến thức: Lesson 4 (Row, Column, Container, Text), Lesson 5 (StatelessWidget, callback). Thêm ngoài lesson: LinearProgressIndicator.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/schedule_item.dart';
import '../../../chung/yui_face.dart';
import '../../../chung/theme.dart';
import '../../../chung/ui.dart';

/// Lịch đang diễn ra tại [now], không có thì null.
ScheduleItem? currentItem(List<ScheduleItem> items, DateTime now) {
  final list = [for (final i in items) if (!i.startsAt.isAfter(now) && i.endsAt.isAfter(now)) i]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  return list.isEmpty ? null : list.first;
}

/// Lịch sắp tới gần nhất (bắt đầu sau [now]), không có thì null.
ScheduleItem? nextItem(List<ScheduleItem> items, DateTime now) {
  final list = [for (final i in items) if (i.startsAt.isAfter(now)) i]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  return list.isEmpty ? null : list.first;
}

class NowCard extends StatelessWidget {
  const NowCard({super.key, required this.items, required this.now, required this.showInfo, required this.says, required this.look, required this.blinking, required this.onOpen});

  final List<ScheduleItem> items;
  final DateTime now;
  final bool showInfo; // chỉ xem hôm nay mới có phần "Đang diễn ra / Tiếp theo"
  final String says; // câu Yui nói
  final Offset look;
  final bool blinking;
  final ValueChanged<ScheduleItem> onOpen;

  Widget _bubble(BuildContext context, {required bool tailUp}) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(clipBehavior: Clip.none, children: [
      Container(
        width: double.infinity,
        margin: EdgeInsets.only(top: tailUp ? Space.sm : 0, left: tailUp ? 0 : Space.sm),
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(Radii.card)),
        child: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 250),
          child: Text(says, key: ValueKey(says), style: TextStyle(color: scheme.onSurface, fontSize: Sizes.body)),
        ),
      ),
      // Cái đuôi chỉ về phía Yui.
      Positioned(left: tailUp ? 20 : 2, top: tailUp ? 2 : 20, child: Transform.rotate(angle: math.pi / 4, child: Container(width: 12, height: 12, color: scheme.surface))),
    ]);
  }

  Widget _info(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final on = scheme.onSecondaryContainer;
    final current = currentItem(items, now);
    final next = current == null ? nextItem(items, now) : null;
    final item = current ?? next;
    if (item == null) return Text('Chưa có lịch sắp tới', style: TextStyle(color: on, fontSize: Sizes.body));
    final style = kindStyle(context, item.kind);
    final progress = current == null ? 0.0 : (now.difference(item.startsAt).inSeconds / item.endsAt.difference(item.startsAt).inSeconds).clamp(0.0, 1.0);
    final sameToday = sameDay(item.startsAt, now);
    final time = current != null ? '${fmtTime(item.startsAt)}–${fmtTime(item.endsAt)}' : '${fmtTime(item.startsAt)}${sameToday ? '' : ' · ${fmtDayMonth(item.startsAt)}'}';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        KindBadge(item.kind, size: 20),
        const SizedBox(width: Space.sm),
        Flexible(child: Text(current != null ? 'Đang diễn ra' : 'Tiếp theo', style: TextStyle(color: on, fontSize: Sizes.caption, fontWeight: FontWeight.w500))),
      ]),
      const SizedBox(height: Space.xs),
      Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: on, fontSize: Sizes.cardTitle, fontWeight: FontWeight.w700)),
      Text('$time${item.place.isEmpty ? '' : ' · ${item.place}'}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: on, fontSize: Sizes.body, fontFeatures: tabularFigures)),
      const SizedBox(height: Space.sm),
      if (current != null) ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(key: const Key('progress'), value: progress, minHeight: 6, color: style.accent, backgroundColor: on.withValues(alpha: .15)),
        ),
        const SizedBox(height: Space.xs),
        Text('Còn ${fmtDuration(item.endsAt.difference(now))}', style: TextStyle(color: on, fontSize: Sizes.caption)),
      ] else if (sameToday)
        Text('Còn ${fmtDuration(item.startsAt.difference(now))}', key: const Key('untilNext'), style: TextStyle(color: on, fontSize: Sizes.caption, fontWeight: FontWeight.w500)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final target = currentItem(items, now) ?? nextItem(items, now);
    final yui = YuiFace(size: 56, look: look, closed: blinking);
    return Card(
      color: scheme.secondaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: !showInfo || target == null ? null : () => onOpen(target),
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: showInfo
              // Bong bóng nằm dưới hàng Yui + lịch, để tên môn dài có cả bề ngang.
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [yui, const SizedBox(width: Space.md), Expanded(child: _info(context))]),
                  _bubble(context, tailUp: true),
                ])
              : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [yui, Expanded(child: _bubble(context, tailUp: false))]),
        ),
      ),
    );
  }
}
