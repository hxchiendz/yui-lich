// Màn Thống kê tuần: chọn tuần bằng mũi tên, biểu đồ cột ngang theo 4 loại lịch (vẽ bằng Container), tổng giờ, bài tập, chuyên cần.
// Kiến thức: Lesson 5 (StatefulWidget, setState, Navigator.push), Lesson 4 (Row, Column, Container), Lesson 3 (async/await). Thêm ngoài lesson: FractionallySizedBox.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../chung/theme.dart';
import '../../../chung/ui.dart';
import '../../../du_lieu/app_store.dart';
import '../../../du_lieu/supabase_store.dart';
import '../../b_lich/models/schedule_item.dart';
import '../../d_bai_tap/models/task_item.dart';
import '../../e_diem_danh/models/attendance.dart';
import '../../e_diem_danh/screens/attendance_screen.dart';
import '../models/week_stats.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  DateTime monday = mondayOf(DateTime.now());
  List<KindStat> stats = [];
  List<TaskItem> tasks = [];
  List<SubjectAttendance> attendance = [];
  bool loading = true;
  String error = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final week = monday;
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final s = await widget.store.weeklyStats(week);
      final t = await widget.store.loadTasks();
      final a = await widget.store.attendanceSummary();
      if (!mounted || week != monday) return; // đã bấm sang tuần khác thì bỏ kết quả cũ
      setState(() {
        stats = s;
        tasks = t;
        attendance = a;
        loading = false;
      });
    } catch (e) {
      if (!mounted || week != monday) return;
      setState(() {
        error = describeError(e);
        loading = false;
      });
    }
  }

  void step(int weeks) {
    monday = DateTime(monday.year, monday.month, monday.day + 7 * weeks);
    load();
  }

  Widget bar(ScheduleKind kind, int maxMinutes) {
    final stat = stats.where((s) => s.kind == kind).firstOrNull ?? KindStat(kind, 0, 0);
    final color = kindStyle(context, kind).accent;
    return Padding(
      key: Key('bar_${kind.name}'),
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          KindBadge(kind, size: 28),
          const SizedBox(width: Space.sm),
          Expanded(child: Text(kindLabel(kind), style: const TextStyle(fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: Space.xs),
        Container(
          height: 16,
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: maxMinutes == 0 ? 0 : stat.minutes / maxMinutes,
            heightFactor: 1,
            child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8))),
          ),
        ),
        const SizedBox(height: Space.xs),
        Text('${fmtHours(stat.minutes)} · ${stat.sessions} buổi', style: const TextStyle(fontFeatures: tabularFigures)),
      ]),
    );
  }

  Widget body() {
    if (error.isNotEmpty) {
      return Column(children: [
        Text(error, textAlign: TextAlign.center),
        const SizedBox(height: Space.md),
        FilledButton(onPressed: load, child: const Text('Thử lại')),
      ]);
    }
    if (loading) return const Center(child: CircularProgressIndicator());
    final maxMinutes = stats.fold(0, (m, s) => math.max(m, s.minutes));
    final total = stats.fold(0, (sum, s) => sum + s.minutes);
    final weekTasks = [for (final t in tasks) if (inWeek(t.dueAt, monday)) t];
    final missed = attendance.fold(0, (sum, a) => sum + a.absent);
    final past = attendance.fold(0, (sum, a) => sum + a.total);
    final unmarked = attendance.fold(0, (sum, a) => sum + a.unmarked);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Tổng cả tuần: ${fmtHours(total)}', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: Space.sm),
      Card(child: Padding(padding: const EdgeInsets.all(Space.md), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final k in ScheduleKind.values) bar(k, maxMinutes)]))),
      const SizedBox(height: Space.md),
      Card(
        child: ListTile(
          leading: const Icon(Icons.assignment_turned_in_outlined),
          title: const Text('Bài tập hạn trong tuần'),
          subtitle: Text(weekTasks.isEmpty ? 'Không có bài nào' : 'Xong ${weekTasks.where((t) => t.done).length}/${weekTasks.length} bài'),
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.how_to_reg),
          title: const Text('Chuyên cần (cả kỳ)'),
          subtitle: Text('Vắng $missed/$past buổi · chưa điểm danh $unmarked'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AttendanceScreen(store: widget.store))),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final sunday = DateTime(monday.year, monday.month, monday.day + 6);
    return Scaffold(
      appBar: AppBar(title: const Text('Thống kê tuần')),
      body: ListView(
        padding: const EdgeInsets.all(Space.lg),
        children: [
          Row(children: [
            IconButton(tooltip: 'Tuần trước', onPressed: () => step(-1), icon: const Icon(Icons.chevron_left)),
            Expanded(child: Text('${fmtDayMonth(monday)} – ${fmtDate(sunday)}', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium)),
            IconButton(tooltip: 'Tuần sau', onPressed: () => step(1), icon: const Icon(Icons.chevron_right)),
          ]),
          const SizedBox(height: Space.md),
          body(),
        ],
      ),
    );
  }
}
