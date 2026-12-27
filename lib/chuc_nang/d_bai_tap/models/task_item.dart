// Bài tập / deadline: model, fromMap/toMap. Bảng tasks.
// Kiến thức: Lesson 2 (class, const, Map), Lesson 3 (null safety).

/// Các mốc "nhắc trước" hạn nộp (phút). null = không nhắc, 0 = đúng hạn.
const taskRemindChoices = <int?>[null, 0, 15, 30, 60, 1440];

class TaskItem {
  const TaskItem({this.id = '', required this.title, this.subject = '', this.note = '', required this.dueAt, this.remindMinutes, this.doneAt});

  final String id; // rỗng = chưa lưu
  final String title, subject, note;
  final DateTime dueAt;
  final int? remindMinutes;
  final DateTime? doneAt; // null = chưa xong

  bool get done => doneAt != null;
  DateTime? get remindAt => remindMinutes == null ? null : dueAt.subtract(Duration(minutes: remindMinutes!));

  /// Bản sao đổi id hoặc trạng thái xong.
  TaskItem copyWith({String? id, required DateTime? doneAt}) =>
      TaskItem(id: id ?? this.id, title: title, subject: subject, note: note, dueAt: dueAt, remindMinutes: remindMinutes, doneAt: doneAt);

  factory TaskItem.fromMap(Map<String, dynamic> m) => TaskItem(
        id: m['id'] as String? ?? '',
        title: m['title'] as String,
        subject: m['subject'] as String? ?? '',
        note: m['note'] as String? ?? '',
        dueAt: DateTime.parse(m['due_at'] as String).toLocal(),
        remindMinutes: m['remind_minutes'] as int?,
        doneAt: m['done_at'] == null ? null : DateTime.parse(m['done_at'] as String).toLocal(),
      );

  /// Không có id và user_id (database tự điền).
  Map<String, dynamic> toMap() => {
        'title': title,
        'subject': subject,
        'note': note,
        'due_at': dueAt.toUtc().toIso8601String(),
        'remind_minutes': remindMinutes,
        'done_at': doneAt?.toUtc().toIso8601String(),
      };
}

/// Bài chưa xong, hạn gần nhất trước.
List<TaskItem> pendingTasks(List<TaskItem> tasks) => [for (final t in tasks) if (!t.done) t]..sort((a, b) => a.dueAt.compareTo(b.dueAt));
