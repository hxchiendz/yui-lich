// Thống kê tuần: số buổi và số phút theo loại lịch. Hàm tính giống hàm SQL weekly_stats (cho DEMO/test).
// Kiến thức: Lesson 2 (class, List, vòng lặp), Lesson 3 (null safety).
import '../../b_lich/models/schedule_item.dart';

class KindStat {
  const KindStat(this.kind, this.sessions, this.minutes);
  final ScheduleKind kind;
  final int sessions, minutes;

  factory KindStat.fromMap(Map<String, dynamic> m) =>
      KindStat(ScheduleKind.values.byName(m['kind'] as String), (m['sessions'] as num).toInt(), (m['minutes'] as num).toInt());
}

/// Thứ 2 (0 giờ) của tuần chứa [day].
DateTime mondayOf(DateTime day) => DateTime(day.year, day.month, day.day - (day.weekday - 1));

/// Ngày [day] có nằm trong tuần bắt đầu từ [monday] không (thứ 2 → hết Chủ nhật).
bool inWeek(DateTime day, DateTime monday) => !day.isBefore(monday) && day.isBefore(DateTime(monday.year, monday.month, monday.day + 7));

/// Lịch tính theo ngày bắt đầu, nên ca qua đêm Chủ nhật vẫn thuộc tuần đó.
List<KindStat> statsOfWeek(List<ScheduleItem> items, DateTime monday) {
  final result = <KindStat>[];
  for (final kind in ScheduleKind.values) {
    final of = [for (final i in items) if (i.kind == kind && inWeek(i.startsAt, monday)) i];
    if (of.isNotEmpty) result.add(KindStat(kind, of.length, of.fold(0, (sum, i) => sum + i.endsAt.difference(i.startsAt).inMinutes)));
  }
  return result;
}

/// "0 phút", "45 phút", "12 giờ 30 phút". Không đổi sang ngày như fmtDuration.
String fmtHours(int minutes) {
  if (minutes < 60) return '$minutes phút';
  return minutes % 60 == 0 ? '${minutes ~/ 60} giờ' : '${minutes ~/ 60} giờ ${minutes % 60} phút';
}
