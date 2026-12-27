// Bảng tasks: đọc/ghi bài tập trên Supabase. RLS chỉ cho thấy dòng của mình.
// Kiến thức: Lesson 3 (mixin, async/await, Future).
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../du_lieu/fetch_all.dart';
import '../models/task_item.dart';

mixin TasksData {
  SupabaseClient get db;

  // SQL: select * from tasks order by due_at, id;
  Future<List<TaskItem>> loadTasks() async => [for (final r in await fetchAll(db, 'tasks', 'due_at')) TaskItem.fromMap(r)];

  // SQL: insert into tasks (title, subject, note, due_at, remind_minutes, done_at) values (...);
  Future<void> addTask(TaskItem task) async {
    await db.from('tasks').insert(task.toMap());
  }

  // SQL: update tasks set ... where id = $id;
  Future<void> updateTask(TaskItem task) async {
    await db.from('tasks').update(task.toMap()).eq('id', task.id);
  }

  // SQL: delete from tasks where id = $id;
  Future<void> deleteTask(String id) async {
    await db.from('tasks').delete().eq('id', id);
  }

  // SQL: update tasks set done_at = now() (hoặc null) where id = $id;
  Future<void> setTaskDone(String id, bool done) async {
    await db.from('tasks').update({'done_at': done ? DateTime.now().toUtc().toIso8601String() : null}).eq('id', id);
  }
}
