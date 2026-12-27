// Hàng 3 nút "Có mặt / Trễ / Vắng" trong form lịch học đã bắt đầu. Chạm là lưu ngay, chạm nút đang chọn thì bỏ.
// Kiến thức: Lesson 5 (StatefulWidget, setState, initState), Lesson 4 (Wrap, Button), Lesson 3 (async/await).
import 'package:material_ui/material_ui.dart';

import '../../../chung/theme.dart';
import '../../../chung/ui.dart';
import '../../../du_lieu/app_store.dart';
import '../../../du_lieu/supabase_store.dart';
import '../models/attendance.dart';

Color attendanceColor(BuildContext context, AttendanceStatus s) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return switch (s) {
    AttendanceStatus.present => dark ? const Color(0xff8fd694) : const Color(0xff2e7d32),
    AttendanceStatus.late => dark ? const Color(0xffffc266) : const Color(0xffb45309),
    AttendanceStatus.absent => Theme.of(context).colorScheme.error,
  };
}

class AttendanceButtons extends StatefulWidget {
  const AttendanceButtons({super.key, required this.store, required this.scheduleId});
  final AppStore store;
  final String scheduleId;

  @override
  State<AttendanceButtons> createState() => _AttendanceButtonsState();
}

class _AttendanceButtonsState extends State<AttendanceButtons> {
  AttendanceStatus? status;
  bool busy = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final marks = await widget.store.loadAttendance();
      if (mounted) status = marks[widget.scheduleId];
    } catch (e) {
      if (mounted) showRetrySnack(context, describeError(e), load);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> mark(AttendanceStatus? next) async {
    setState(() => busy = true);
    try {
      await widget.store.markAttendance(widget.scheduleId, next);
      if (mounted) status = next;
    } catch (e) {
      if (mounted) showRetrySnack(context, describeError(e), () => mark(next));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
      for (final s in AttendanceStatus.values)
        ChoiceChip(
          key: Key('mark_${s.name}'),
          label: Text(s.label),
          selected: status == s,
          selectedColor: attendanceColor(context, s),
          labelStyle: TextStyle(color: status == s ? scheme.surface : scheme.onSurface, fontWeight: FontWeight.w700),
          checkmarkColor: scheme.surface,
          materialTapTargetSize: MaterialTapTargetSize.padded,
          onSelected: busy ? null : (_) => mark(status == s ? null : s),
        ),
    ]);
  }
}
