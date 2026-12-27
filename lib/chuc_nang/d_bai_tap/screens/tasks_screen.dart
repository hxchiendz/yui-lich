// Tab Bài tập: "Chưa xong" (hạn gần trước, quá hạn chữ đỏ) và "Đã xong" (thu gọn). Vuốt hoặc bấm ô tròn để đánh dấu.
// Kiến thức: Lesson 5 (StatelessWidget, callback, Navigator.push), Lesson 4 (Card, Icon, Text), Lesson 6 (chạm, vuốt).
import 'package:material_ui/material_ui.dart';

import '../../../chung/theme.dart';
import '../../../chung/ui.dart';
import '../../../du_lieu/app_store.dart';
import '../../../du_lieu/supabase_store.dart';
import '../models/task_item.dart';
import 'task_form.dart';

/// "còn 2 ngày" hoặc "quá hạn 3 giờ".
String dueText(TaskItem t, DateTime now) =>
    t.dueAt.isAfter(now) ? 'còn ${fmtDuration(t.dueAt.difference(now))}' : 'quá hạn ${fmtDuration(now.difference(t.dueAt))}';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key, required this.store, required this.tasks, required this.onChanged, this.subjects = const [], this.loading = false});

  final AppStore store;
  final List<TaskItem> tasks;
  final List<String> subjects;
  final VoidCallback onChanged;
  final bool loading;

  Future<void> open(BuildContext context, [TaskItem? task]) async {
    final saved = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => TaskFormScreen(store: store, task: task, subjects: subjects)));
    if (saved == true) onChanged();
  }

  Future<void> toggle(BuildContext context, TaskItem t) async {
    try {
      await store.setTaskDone(t.id, !t.done);
      onChanged();
    } catch (e) {
      if (context.mounted) showRetrySnack(context, describeError(e), () => toggle(context, t));
    }
  }

  Widget tile(BuildContext context, TaskItem t) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final late = !t.done && !t.dueAt.isAfter(now);
    final action = t.done ? 'Đánh dấu chưa xong' : 'Đánh dấu xong';
    return Dismissible(
      key: ValueKey('task${t.id}'),
      // Vuốt chỉ để đánh dấu; danh sách tự xếp lại nên không cho widget biến mất ở đây.
      confirmDismiss: (_) async {
        await toggle(context, t);
        return false;
      },
      background: Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg),
        alignment: Alignment.centerLeft,
        child: Row(children: [const Icon(Icons.check), const SizedBox(width: Space.sm), Expanded(child: Text(action))]),
      ),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.only(left: Space.xs, right: Space.md),
          leading: IconButton(tooltip: action, onPressed: () => toggle(context, t), icon: Icon(t.done ? Icons.check_circle : Icons.radio_button_unchecked, color: t.done ? scheme.primary : null)),
          title: Text(t.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, decoration: t.done ? TextDecoration.lineThrough : null)),
          subtitle: Text(
            [if (t.subject.isNotEmpty) t.subject, '${weekdayShort(t.dueAt)} ${fmtDateTime(t.dueAt)}${t.done ? '' : ' · ${dueText(t, now)}'}'].join('\n'),
            style: TextStyle(color: late ? scheme.error : scheme.onSurfaceVariant),
          ),
          onTap: () => open(context, t),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pending = pendingTasks(tasks);
    final done = [for (final t in tasks) if (t.done) t]..sort((a, b) => b.dueAt.compareTo(a.dueAt));
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(backgroundColor: Colors.transparent, title: const Text('Bài tập')),
      floatingActionButton: FloatingActionButton(heroTag: 'taskFab', tooltip: 'Thêm bài tập', onPressed: () => open(context), child: const Icon(Icons.add)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, 120),
        children: [
          if (loading) const LinearProgressIndicator(),
          Text('Chưa xong (${pending.length})', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Space.sm),
          if (pending.isEmpty) const Padding(padding: EdgeInsets.all(Space.lg), child: Text('Không còn bài nào phải nộp. Bấm + để thêm.', textAlign: TextAlign.center)),
          for (final t in pending) tile(context, t),
          if (done.isNotEmpty)
            ExpansionTile(
              key: const Key('doneTasks'),
              tilePadding: EdgeInsets.zero,
              shape: const Border(),
              collapsedShape: const Border(),
              title: Text('Đã xong (${done.length})'),
              children: [for (final t in done) tile(context, t)],
            ),
        ],
      ),
    );
  }
}
