// Điểm danh trong bộ nhớ (DEMO và test): tính tổng hợp giống hàm SQL, xóa buổi học thì điểm danh không còn được tính.
// Kiến thức: Lesson 3 (mixin, async/await, Future).
import '../../../du_lieu/memory_base.dart';
import '../../b_lich/models/schedule_item.dart';
import '../models/attendance.dart';

mixin AttendanceMemory on MemoryBase {
  final _marks = <String, AttendanceStatus>{};

  Future<List<ScheduleItem>> loadSchedules(); // SchedulesMemory cung cấp

  /// Điểm danh mẫu cho các buổi đã qua: môn có [absentTitle] vắng 1 buổi.
  Future<void> addSampleAttendance(String absentTitle) async {
    var skipped = false;
    for (final i in await loadSchedules()) {
      if (i.kind != ScheduleKind.study || !i.endsAt.isBefore(DateTime.now())) continue;
      if (i.title == absentTitle && !skipped) {
        _marks[i.id] = AttendanceStatus.absent;
        skipped = true;
      } else {
        _marks[i.id] = AttendanceStatus.present;
      }
    }
  }

  Future<Map<String, AttendanceStatus>> loadAttendance() async => Map.of(_marks);

  Future<void> markAttendance(String scheduleId, AttendanceStatus? status) async {
    check();
    status == null ? _marks.remove(scheduleId) : _marks[scheduleId] = status;
  }

  Future<List<SubjectAttendance>> attendanceSummary() async => summarizeAttendance(await loadSchedules(), _marks, DateTime.now());
}
