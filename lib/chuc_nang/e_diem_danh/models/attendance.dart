// Điểm danh: trạng thái, dòng tổng hợp theo môn, hàm tính giống hàm SQL attendance_summary (cho DEMO/test).
// Kiến thức: Lesson 2 (enum, class, switch, List, Map), Lesson 3 (null safety).
import '../../b_lich/models/schedule_item.dart';

/// Tên trùng với cột status trong database.
enum AttendanceStatus {
  present('Có mặt', '✓ Có mặt'),
  late('Trễ', 'Trễ'),
  absent('Vắng', 'Vắng');

  const AttendanceStatus(this.label, this.badge);
  final String label, badge;
}

/// Ngưỡng tỉ lệ vắng (%): từ [warnRate] thì Yui nhắc và thanh màu vàng, từ [dangerRate] thì đỏ.
const warnRate = 15.0, dangerRate = 20.0;

class SubjectAttendance {
  const SubjectAttendance({required this.title, required this.total, this.present = 0, this.late = 0, this.absent = 0});

  final String title;
  final int total, present, late, absent; // total: số buổi học đã qua

  int get unmarked => total - present - late - absent;

  /// Phần trăm vắng, làm tròn 1 chữ số như round(..., 1) trong SQL.
  double get absentRate => total == 0 ? 0 : (1000 * absent / total).round() / 10;

  factory SubjectAttendance.fromMap(Map<String, dynamic> m) => SubjectAttendance(
        title: m['title'] as String,
        total: (m['total'] as num).toInt(),
        present: (m['present'] as num).toInt(),
        late: (m['late'] as num).toInt(),
        absent: (m['absent'] as num).toInt(),
      );
}

/// Gom các buổi học đã bắt đầu trước [now] theo tên môn.
List<SubjectAttendance> summarizeAttendance(List<ScheduleItem> items, Map<String, AttendanceStatus> marks, DateTime now) {
  final bySubject = <String, List<ScheduleItem>>{};
  for (final i in items) {
    if (i.kind == ScheduleKind.study && i.startsAt.isBefore(now)) (bySubject[i.title] ??= []).add(i);
  }
  int count(List<ScheduleItem> list, AttendanceStatus s) => list.where((i) => marks[i.id] == s).length;
  return [
    for (final title in bySubject.keys.toList()..sort())
      SubjectAttendance(
        title: title,
        total: bySubject[title]!.length,
        present: count(bySubject[title]!, AttendanceStatus.present),
        late: count(bySubject[title]!, AttendanceStatus.late),
        absent: count(bySubject[title]!, AttendanceStatus.absent),
      ),
  ];
}
