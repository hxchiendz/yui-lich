// Câu Yui nói trong bong bóng thoại: hàm thuần (không đụng giao diện) để test được, lấy câu đầu tiên đúng.
// Kiến thức: Lesson 2 (List, hàm, if), Lesson 3 (null safety).
import '../d_bai_tap/models/task_item.dart';
import '../e_diem_danh/models/attendance.dart';
import 'models/holiday.dart';
import 'models/schedule_item.dart';
import '../../chung/ui.dart' show fmtTime, sameDay, weekdayName;

/// Số ngày trên lịch từ [from] tới [to] (không tính theo 24 giờ: thi 7h sáng mai, đang 23h tối nay là 1 ngày).
int calendarDaysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

String yuiSays(List<ScheduleItem> items, DateTime selectedDay, DateTime now, {List<Holiday> holidays = const [], List<TaskItem> tasks = const [], List<SubjectAttendance> attendance = const []}) {
  final sorted = [...items]..sort((a, b) => a.startsAt.compareTo(b.startsAt));

  // 1. Đang diễn ra.
  for (final i in sorted) {
    if (!i.startsAt.isAfter(now) && i.endsAt.isAfter(now)) return 'Bạn đang có ${i.title} tới ${fmtTime(i.endsAt)} nè.';
  }

  // 2. Có lịch bắt đầu trong 60 phút.
  for (final i in sorted) {
    final wait = i.startsAt.difference(now);
    if (wait > Duration.zero && wait <= const Duration(minutes: 60)) return 'Còn ${(wait.inSeconds / 60).ceil()} phút nữa là tới ${i.title} đó!';
  }

  // 3. Mai là ngày lễ.
  final tomorrow = holidayOn(holidays, DateTime(now.year, now.month, now.day + 1));
  if (tomorrow != null) return 'Mai là ${tomorrow.localName} nè!';

  // 4. Đang xem một ngày lễ khác hôm nay.
  final viewing = holidayOn(holidays, selectedDay);
  if (viewing != null && !sameDay(selectedDay, now)) {
    final day = [for (final i in sorted) if (sameDay(i.startsAt, selectedDay)) i];
    final base = '${weekdayName(selectedDay)} là ${viewing.localName}, nghỉ ngơi nha!';
    if (day.isEmpty) return base;
    return '$base Bạn có ${day.length == 1 ? '1 lịch lúc' : '${day.length} lịch, sớm nhất lúc'} ${fmtTime(day.first.startsAt)}.';
  }

  // 5. Đang xem ngày khác hôm nay.
  if (!sameDay(selectedDay, now)) {
    final day = [for (final i in sorted) if (sameDay(i.startsAt, selectedDay)) i];
    final name = weekdayName(selectedDay);
    final exams = [for (final i in day) if (i.kind == ScheduleKind.exam) i];
    if (exams.length == 1) return '$name bạn có thi ${exams.first.title} lúc ${fmtTime(exams.first.startsAt)}, ôn bài nha!';
    if (exams.length > 1) return '$name bạn có ${exams.length} bài thi, sớm nhất là ${exams.first.title} lúc ${fmtTime(exams.first.startsAt)}.';
    if (day.isEmpty) return '$name bạn rảnh.';
    return '$name bạn có ${day.length} lịch, sớm nhất lúc ${fmtTime(day.first.startsAt)}.';
  }

  // 6. Có lịch thi trong 14 ngày tới.
  for (final i in sorted) {
    if (i.kind != ScheduleKind.exam || !i.startsAt.isAfter(now)) continue;
    final days = calendarDaysBetween(now, i.startsAt);
    if (days > 14) break; // đã sắp theo giờ nên các bài sau còn xa hơn
    if (days == 0) return 'Hôm nay thi ${i.title} lúc ${fmtTime(i.startsAt)}, cố lên nha!';
    if (days == 1) return 'Ngày mai thi ${i.title}, ôn bài nha!';
    return 'Còn $days ngày nữa là thi ${i.title}, ôn bài nha!';
  }

  // 6b. Có bài hạn trong 3 ngày tới.
  final due = [for (final t in pendingTasks(tasks)) if (t.dueAt.isAfter(now)) t];
  if (due.isNotEmpty && calendarDaysBetween(now, due.first.dueAt) <= 3) {
    return 'Còn ${due.length} bài chưa nộp, gần nhất là ${due.first.title} hạn ${weekdayName(due.first.dueAt).toLowerCase()} nè!';
  }

  // 6c. Môn vắng nhiều.
  for (final s in attendance) {
    if (s.absentRate >= warnRate) return 'Môn ${s.title} vắng ${s.absentRate.toString().replaceAll('.0', '').replaceAll('.', ',')}% rồi, coi chừng cấm thi nha!';
  }

  // 7. Hôm nay còn lịch.
  final left = [for (final i in sorted) if (sameDay(i.startsAt, now) && i.startsAt.isAfter(now)) i];
  if (left.isNotEmpty) return 'Hôm nay còn ${left.length} lịch, kế tiếp là ${left.first.title} lúc ${fmtTime(left.first.startsAt)}.';

  // 8. Còn lại.
  return 'Hôm nay bạn rảnh, nghỉ ngơi chút nha.';
}
