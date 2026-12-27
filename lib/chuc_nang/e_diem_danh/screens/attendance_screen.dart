// Màn "Chuyên cần": mỗi môn một dòng "Vắng 1/6 (16,7%)", thanh xanh → vàng (≥15%) → đỏ (≥20%), số buổi chưa điểm danh.
// Kiến thức: Lesson 5 (StatefulWidget, initState, setState), Lesson 4 (Card, Column, Text), Lesson 3 (async/await).
import 'package:material_ui/material_ui.dart';

import '../../../chung/theme.dart';
import '../../../du_lieu/app_store.dart';
import '../../../du_lieu/supabase_store.dart';
import '../models/attendance.dart';
import 'attendance_buttons.dart';

/// "16,7%" hoặc "20%".
String fmtRate(double r) => '${r == r.roundToDouble() ? r.round().toString() : r.toStringAsFixed(1).replaceAll('.', ',')}%';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  List<SubjectAttendance>? rows; // null = đang tải
  String error = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => error = '');
    try {
      final r = await widget.store.attendanceSummary();
      if (mounted) setState(() => rows = r);
    } catch (e) {
      if (mounted) setState(() => error = describeError(e));
    }
  }

  Widget subject(SubjectAttendance s) {
    final color = attendanceColor(context, s.absentRate >= dangerRate ? AttendanceStatus.absent : (s.absentRate >= warnRate ? AttendanceStatus.late : AttendanceStatus.present));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Space.xs),
          Text('Vắng ${s.absent}/${s.total} (${fmtRate(s.absentRate)})', style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabularFigures)),
          const SizedBox(height: Space.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: s.absentRate / 100, minHeight: 8, color: color, semanticsLabel: 'Tỉ lệ vắng', semanticsValue: fmtRate(s.absentRate)),
          ),
          const SizedBox(height: Space.sm),
          Text('Trễ ${s.late} · Chưa điểm danh ${s.unmarked} buổi', style: TextStyle(fontSize: Sizes.caption, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chuyên cần')),
      body: error.isNotEmpty
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Padding(padding: const EdgeInsets.all(Space.lg), child: Text(error, textAlign: TextAlign.center)),
                FilledButton(onPressed: load, child: const Text('Thử lại')),
              ]),
            )
          : rows == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.all(Space.lg), children: [
                  if (rows!.isEmpty) const Text('Chưa có buổi học nào đã qua.', textAlign: TextAlign.center),
                  for (final s in rows!) subject(s),
                ]),
    );
  }
}
