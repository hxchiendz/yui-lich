// Bảng schedules: đọc/ghi lịch trên Supabase. RLS chỉ cho thấy dòng của mình.
// Kiến thức: Lesson 3 (mixin, async/await, Future).
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../du_lieu/fetch_all.dart';
import '../models/schedule_item.dart';

mixin SchedulesData {
  SupabaseClient get db;

  // SQL: select * from schedules order by starts_at, id;
  Future<List<ScheduleItem>> loadSchedules() async {
    final rows = await fetchAll(db, 'schedules', 'starts_at');
    return [for (final r in rows) ScheduleItem.fromMap(r)];
  }

  // SQL: insert into schedules (kind, title, ...) values (...), (...);
  Future<void> addSchedules(List<ScheduleItem> items) async {
    await db.from('schedules').insert([for (final i in items) i.toMap()]);
  }

  // SQL: update schedules set ... where id = $id;
  Future<void> updateSchedule(ScheduleItem item) async {
    await db.from('schedules').update(item.toMap()).eq('id', item.id);
  }

  // SQL: delete from schedules where id = $id;
  Future<void> deleteSchedule(String id) async {
    await db.from('schedules').delete().eq('id', id);
  }

  // SQL: delete from schedules where series_id = $seriesId [and starts_at >= $from];
  Future<void> deleteSeries(String seriesId, {DateTime? from}) async {
    final query = db.from('schedules').delete().eq('series_id', seriesId);
    await (from == null ? query : query.gte('starts_at', from.toUtc().toIso8601String())); // một lệnh duy nhất
  }
}
