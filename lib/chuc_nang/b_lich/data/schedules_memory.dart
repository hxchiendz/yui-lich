// Bảng schedules trong bộ nhớ (DEMO và test).
// Kiến thức: Lesson 3 (mixin, async/await, Future).
import '../../../du_lieu/memory_base.dart';
import '../models/schedule_item.dart';

mixin SchedulesMemory on MemoryBase {
  final _schedules = <ScheduleItem>[];

  void addSampleSchedules() {
    final now = DateTime.now();
    DateTime at(int dayOffset, int h, int m) => DateTime(now.year, now.month, now.day + dayOffset, h, m);
    _schedules.addAll([
      StudyEvent(id: newId(), title: 'Lập trình trên thiết bị di động', place: 'Phòng A2-301', startsAt: at(0, 12, 30), endsAt: at(0, 14, 45), remindMinutes: 15),
      PersonalEvent(id: newId(), title: 'Họp nhóm đồ án', place: 'Thư viện', startsAt: at(0, 16, 0), endsAt: at(0, 17, 0), remindMinutes: 30),
      WorkShift(id: newId(), title: 'Ca tối cửa hàng', place: 'Quận 1', startsAt: at(1, 21, 0), endsAt: at(2, 6, 0), remindMinutes: 60),
      ExamEvent(id: newId(), title: 'Cơ sở dữ liệu', place: 'Phòng B1-205', startsAt: at(3, 9, 20), endsAt: at(3, 11, 35), remindMinutes: 60),
    ]);
    // 5 buổi học đã qua (để điểm danh và thống kê chuyên cần).
    final past = newUuid();
    for (var week = 1; week <= 5; week++) {
      _schedules.add(StudyEvent(id: newId(), title: 'Cơ sở dữ liệu', place: 'Phòng B1-205', startsAt: at(-7 * week, 9, 20), endsAt: at(-7 * week, 11, 35), seriesId: past));
    }
    // Một chuỗi lặp 4 tuần (cách nhau 7 ngày, tuần đầu là hôm qua) để thử xóa chuỗi.
    final sid = newUuid();
    for (var week = 0; week < 4; week++) {
      _schedules.add(StudyEvent(id: newId(), title: 'Mạng máy tính', place: 'Phòng A1-102', startsAt: at(-1 + 7 * week, 6, 45), endsAt: at(-1 + 7 * week, 9, 0), seriesId: sid));
    }
  }

  Future<List<ScheduleItem>> loadSchedules() async => List.of(_schedules)..sort((a, b) => a.startsAt.compareTo(b.startsAt));

  Future<void> addSchedules(List<ScheduleItem> items) async {
    check();
    for (final i in items) {
      _schedules.add(i.withId(newId()));
    }
  }

  Future<void> updateSchedule(ScheduleItem item) async {
    check();
    final index = _schedules.indexWhere((s) => s.id == item.id);
    if (index >= 0) _schedules[index] = item;
  }

  Future<void> deleteSchedule(String id) async {
    check();
    _schedules.removeWhere((s) => s.id == id);
  }

  Future<void> deleteSeries(String seriesId, {DateTime? from}) async {
    check();
    _schedules.removeWhere((s) => s.seriesId == seriesId && (from == null || !s.startsAt.isBefore(from)));
  }
}
