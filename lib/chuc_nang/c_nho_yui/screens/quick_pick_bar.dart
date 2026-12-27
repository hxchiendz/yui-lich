// Thanh "chọn nhanh" trên ô nhập của màn Nhờ Yui: hiện nút của bước hiện tại, câu tóm tắt, Quay lại / Làm lại / Gửi cho Yui.
// Kiến thức: Lesson 4 (Column, Wrap, Text, Button), Lesson 5 (StatelessWidget, callback, showDatePicker/showTimePicker).
import 'package:material_ui/material_ui.dart';

import '../../b_lich/models/schedule_item.dart';
import '../quick_pick.dart';
import '../../../chung/theme.dart';
import '../../../chung/ui.dart';

class QuickPickBar extends StatelessWidget {
  const QuickPickBar({
    super.key,
    required this.pick,
    required this.step,
    required this.existing,
    required this.today,
    required this.enabled,
    required this.typingName,
    required this.onChanged,
    required this.onOtherName,
    required this.onSend,
  });

  final QuickPick pick;
  final PickStep? step; // null = đã chọn đủ
  final List<ScheduleItem> existing; // lấy tên và địa điểm gần đây
  final DateTime today;
  final bool enabled;
  final bool typingName;
  final ValueChanged<QuickPick> onChanged;
  final VoidCallback onOtherName;
  final VoidCallback onSend;

  static const _titles = {
    PickStep.kind: 'Việc gì',
    PickStep.name: 'Tên gì',
    PickStep.day: 'Ngày nào',
    PickStep.start: 'Bắt đầu lúc',
    PickStep.length: 'Kéo dài bao lâu',
    PickStep.place: 'Ở đâu',
    PickStep.remind: 'Nhắc trước',
    PickStep.repeat: 'Lặp lại',
  };

  Future<int?> _pickTime(BuildContext context) async {
    final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 7, minute: 0));
    return t == null ? null : t.hour * 60 + t.minute;
  }

  List<(String, VoidCallback)> _options(BuildContext context) {
    void set(QuickPick p) => onChanged(p);
    switch (step) {
      case null:
        return [];
      case PickStep.kind:
        return [for (final k in ScheduleKind.values) (kindLabel(k), () => set(pick.withKind(k)))];
      case PickStep.name:
        return [
          for (final n in recentValues(existing, (i) => i.title, kind: pick.kind)) (n, () => set(pick.withName(n))),
          ('Tên khác', onOtherName),
        ];
      case PickStep.day:
        return [
          for (final (label, d) in dayPicks(today)) (label, () => set(pick.withDay(d))),
          ('Chọn ngày', () async {
            final d = await showDatePicker(context: context, initialDate: today, firstDate: today.subtract(const Duration(days: 365)), lastDate: today.add(const Duration(days: 365 * 3)));
            if (d != null) set(pick.withDay(d));
          }),
        ];
      case PickStep.start:
        return [
          if (pick.kind == ScheduleKind.study || pick.kind == ScheduleKind.exam)
            for (final key in periodTimes.keys) ('Tiết $key', () => set(pick.withPeriod(key))),
          for (final (label, m) in startPicks) (label, () => set(pick.withStart(m))),
          ('Chọn giờ', () async {
            final m = await _pickTime(context);
            if (m != null) set(pick.withStart(m));
          }),
        ];
      case PickStep.length:
        return [
          for (final (label, m) in lengthPicks) (label, () => set(pick.withLength(m))),
          ('Tới giờ…', () async {
            final m = await _pickTime(context);
            if (m != null) set(pick.withUntil(m));
          }),
        ];
      case PickStep.place:
        return [
          for (final p in recentValues(existing, (i) => i.place)) (p, () => set(pick.withPlace(p))),
          ('Bỏ qua', () => set(pick.withPlace(''))),
        ];
      case PickStep.remind:
        return [for (final (label, m) in remindPicks) (label, () => set(pick.withRemind(m)))];
      case PickStep.repeat:
        return [for (final (label, w) in repeatPicks) (label, () => set(pick.withRepeat(w)))];
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final options = _options(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (!pick.isEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(pick.summary, key: const Key('quickSummary'), style: TextStyle(fontWeight: FontWeight.w500, color: scheme.primary))),
      if (step != null) ...[
        Text('Bước ${stepNumber(step!)}/7 · ${_titles[step]}', key: const Key('quickTitle'), style: TextStyle(fontSize: Sizes.body, fontWeight: FontWeight.w700, color: scheme.onSurface)),
        const SizedBox(height: Space.xs),
        ClipRRect(borderRadius: BorderRadius.circular(2), child: LinearProgressIndicator(key: const Key('quickProgress'), value: stepNumber(step!) / 7, minHeight: 3)),
      ],
      if (typingName && step == PickStep.name) Text('Gõ tên vào ô bên dưới rồi bấm nút gửi.', style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
      const SizedBox(height: 4),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final (label, onTap) in options)
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), shape: const StadiumBorder()),
            onPressed: enabled ? onTap : null,
            child: Text(label),
          ),
      ]),
      Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        if (!pick.isEmpty) TextButton(key: const Key('quickBack'), onPressed: enabled ? () => onChanged(pick.back()) : null, child: const Text('Quay lại')),
        if (!pick.isEmpty) TextButton(key: const Key('quickReset'), onPressed: enabled ? () => onChanged(const QuickPick()) : null, child: const Text('Làm lại')),
        if (pick.message != null)
          FilledButton(key: const Key('quickSend'), onPressed: enabled ? onSend : null, child: const Text('Gửi cho Yui')),
      ]),
      const SizedBox(height: 8),
    ]);
  }
}
