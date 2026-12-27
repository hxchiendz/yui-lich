// Thống kê tuần trong bộ nhớ (DEMO và test).
// Kiến thức: Lesson 3 (mixin, async/await, Future).
import '../../../du_lieu/memory_base.dart';
import '../../b_lich/models/schedule_item.dart';
import '../models/week_stats.dart';

mixin StatsMemory on MemoryBase {
  Future<List<ScheduleItem>> loadSchedules(); // SchedulesMemory cung cấp

  Future<List<KindStat>> weeklyStats(DateTime monday) async => statsOfWeek(await loadSchedules(), monday);
}
