// Bảng attendance + hàm attendance_summary trên Supabase. Xóa buổi học thì dòng điểm danh tự xóa (on delete cascade).
// Kiến thức: Lesson 3 (mixin, async/await, Future).
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../du_lieu/fetch_all.dart';
import '../models/attendance.dart';

mixin AttendanceData {
  SupabaseClient get db;

  /// id buổi học → trạng thái.
  // SQL: select * from attendance order by marked_at, id;
  Future<Map<String, AttendanceStatus>> loadAttendance() async => {
        for (final r in await fetchAll(db, 'attendance', 'marked_at')) r['schedule_id'] as String: AttendanceStatus.values.byName(r['status'] as String),
      };

  /// [status] null = bỏ điểm danh.
  // SQL: delete from attendance where schedule_id = $id;
  // SQL: insert into attendance (schedule_id, status, marked_at) values (...) on conflict (schedule_id) do update set ...;
  Future<void> markAttendance(String scheduleId, AttendanceStatus? status) async {
    if (status == null) {
      await db.from('attendance').delete().eq('schedule_id', scheduleId);
    } else {
      await db.from('attendance').upsert({'schedule_id': scheduleId, 'status': status.name, 'marked_at': DateTime.now().toUtc().toIso8601String()}, onConflict: 'schedule_id');
    }
  }

  // SQL: select * from attendance_summary();
  Future<List<SubjectAttendance>> attendanceSummary() async {
    final rows = await db.rpc('attendance_summary') as List;
    return [for (final r in rows) SubjectAttendance.fromMap(Map<String, dynamic>.from(r as Map))];
  }
}
