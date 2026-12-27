// Bảng tasks trong bộ nhớ (DEMO và test).
// Kiến thức: Lesson 3 (mixin, async/await, Future).
import '../../../du_lieu/memory_base.dart';
import '../models/task_item.dart';

mixin TasksMemory on MemoryBase {
  final _tasks = <TaskItem>[];

  void addSampleTasks() {
    final now = DateTime.now();
    DateTime at(int day, int h, int m) => DateTime(now.year, now.month, now.day + day, h, m);
    _tasks.addAll([
      TaskItem(id: newId(), title: 'Nộp đồ án Yui Lịch', subject: 'Lập trình trên thiết bị di động', note: 'Kèm báo cáo và slide', dueAt: at(2, 23, 59), remindMinutes: 1440),
      TaskItem(id: newId(), title: 'Bài tập chuẩn hóa 3NF', subject: 'Cơ sở dữ liệu', dueAt: at(1, 17, 0), remindMinutes: 60),
      TaskItem(id: newId(), title: 'Báo cáo lab socket', subject: 'Mạng máy tính', dueAt: at(-1, 23, 0)),
      TaskItem(id: newId(), title: 'Đọc chương 4', subject: 'Mạng máy tính', dueAt: at(-3, 8, 0), doneAt: at(-4, 20, 0)),
    ]);
  }

  Future<List<TaskItem>> loadTasks() async => List.of(_tasks)..sort((a, b) => a.dueAt.compareTo(b.dueAt));

  Future<void> addTask(TaskItem task) async {
    check();
    _tasks.add(task.copyWith(id: newId(), doneAt: task.doneAt));
  }

  Future<void> updateTask(TaskItem task) async {
    check();
    final i = _tasks.indexWhere((t) => t.id == task.id);
    if (i >= 0) _tasks[i] = task;
  }

  Future<void> deleteTask(String id) async {
    check();
    _tasks.removeWhere((t) => t.id == id);
  }

  Future<void> setTaskDone(String id, bool done) async {
    check();
    final i = _tasks.indexWhere((t) => t.id == id);
    if (i >= 0) _tasks[i] = _tasks[i].copyWith(doneAt: done ? DateTime.now() : null);
  }
}
