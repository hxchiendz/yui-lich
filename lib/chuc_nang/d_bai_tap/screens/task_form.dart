// Thêm / sửa / xóa bài tập: tên, môn (gợi ý từ lịch học), hạn nộp, nhắc trước, ghi chú.
// Kiến thức: Lesson 5 (StatefulWidget, setState, dispose, Navigator.pop), Lesson 3 (async/await), Lesson 4 (Column, Wrap).
import 'package:material_ui/material_ui.dart';

import '../../../chung/theme.dart';
import '../../../chung/ui.dart';
import '../../../du_lieu/app_store.dart';
import '../../../du_lieu/supabase_store.dart';
import '../models/task_item.dart';

String taskRemindLabel(int? m) => switch (m) { null => 'Không', 0 => 'Đúng hạn', 1440 => 'Trước 1 ngày', _ => 'Trước $m phút' };

class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({super.key, required this.store, this.task, this.subjects = const [], this.initialDay});

  final AppStore store;
  final TaskItem? task; // null = thêm mới
  final List<String> subjects; // tên các lịch học đã có
  final DateTime? initialDay;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  late final title = TextEditingController(text: widget.task?.title ?? '');
  late final subject = TextEditingController(text: widget.task?.subject ?? '');
  late final note = TextEditingController(text: widget.task?.note ?? '');
  late DateTime day = dayOnly(widget.task?.dueAt ?? widget.initialDay ?? DateTime.now());
  late TimeOfDay time = widget.task == null ? const TimeOfDay(hour: 23, minute: 59) : TimeOfDay.fromDateTime(widget.task!.dueAt);
  late int? remind = widget.task == null ? 1440 : widget.task!.remindMinutes;
  bool saving = false;
  String titleError = '', error = '';

  @override
  void dispose() {
    title.dispose();
    subject.dispose();
    note.dispose();
    super.dispose();
  }

  /// Lỗi thì giữ nguyên nội dung đang nhập và báo kèm nút Thử lại.
  Future<void> run(Future<void> Function() job) async {
    setState(() {
      saving = true;
      error = '';
    });
    try {
      await job();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        saving = false;
        error = describeError(e);
      });
      showRetrySnack(context, error, () => run(job));
    }
  }

  Future<void> save() async {
    final name = title.text.trim();
    if (name.isEmpty) return setState(() => titleError = 'Hãy nhập tên');
    final task = TaskItem(
      id: widget.task?.id ?? '',
      title: name,
      subject: subject.text.trim(),
      note: note.text.trim(),
      dueAt: DateTime(day.year, day.month, day.day, time.hour, time.minute),
      remindMinutes: remind,
      doneAt: widget.task?.doneAt,
    );
    await run(() => widget.task == null ? widget.store.addTask(task) : widget.store.updateTask(task));
  }

  Future<void> remove() async {
    final ok = await confirm(context, 'Xóa bài tập', 'Xóa "${widget.task!.title}"? Không hoàn tác được.', yes: 'Xóa');
    if (ok && mounted) await run(() => widget.store.deleteTask(widget.task!.id));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.task == null ? 'Thêm bài tập' : 'Sửa bài tập')),
      body: ListView(
        padding: const EdgeInsets.all(Space.lg),
        children: [
          TextField(
            key: const Key('taskTitle'),
            controller: title,
            maxLength: 200,
            decoration: InputDecoration(labelText: 'Tên bài', errorText: titleError.isEmpty ? null : titleError),
            onChanged: (_) => titleError.isEmpty ? null : setState(() => titleError = ''),
          ),
          TextField(key: const Key('taskSubject'), controller: subject, maxLength: 120, decoration: const InputDecoration(labelText: 'Môn', counterText: '')),
          if (widget.subjects.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Space.sm),
              child: Wrap(spacing: Space.sm, runSpacing: Space.xs, children: [
                for (final s in widget.subjects) ActionChip(label: Text(s, overflow: TextOverflow.ellipsis), onPressed: () => setState(() => subject.text = s)),
              ]),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: const Text('Ngày nộp'),
            trailing: Text(fmtDate(day), style: const TextStyle(fontWeight: FontWeight.w700)),
            onTap: () async {
              final d = await showDatePicker(context: context, initialDate: day, firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (d != null) setState(() => day = dayOnly(d));
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.schedule),
            title: const Text('Giờ nộp'),
            trailing: Text(fmtMinutes(time.hour * 60 + time.minute), style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabularFigures)),
            onTap: () async {
              final t = await showTimePicker(
                context: context,
                initialTime: time,
                builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
              );
              if (t != null) setState(() => time = t);
            },
          ),
          const SizedBox(height: Space.sm),
          DropdownButtonFormField<int?>(
            initialValue: remind,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Nhắc trước'),
            items: [for (final m in {...taskRemindChoices, remind}) DropdownMenuItem<int?>(value: m, child: Text(taskRemindLabel(m)))],
            onChanged: (v) => setState(() => remind = v),
          ),
          const SizedBox(height: Space.md),
          TextField(key: const Key('taskNote'), controller: note, maxLines: 3, maxLength: 1000, decoration: const InputDecoration(labelText: 'Ghi chú')),
          if (error.isNotEmpty) Text(error, style: TextStyle(color: scheme.error)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.sm),
          child: Row(children: [
            if (widget.task != null) ...[
              OutlinedButton.icon(
                key: const Key('taskDelete'),
                onPressed: saving ? null : remove,
                icon: Icon(Icons.delete_outline, color: scheme.error),
                label: Text('Xóa', style: TextStyle(color: scheme.error)),
              ),
              const SizedBox(width: Space.md),
            ],
            Expanded(
              child: FilledButton(
                key: const Key('taskSave'),
                onPressed: saving ? null : save,
                child: saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Lưu'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
