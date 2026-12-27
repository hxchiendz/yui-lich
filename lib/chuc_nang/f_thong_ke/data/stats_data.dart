// Hàm weekly_stats trên Supabase (security invoker: RLS vẫn áp dụng, chỉ tính lịch của mình).
// Kiến thức: Lesson 3 (mixin, async/await, Future).
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/week_stats.dart';

mixin StatsData {
  SupabaseClient get db;

  // SQL: select * from weekly_stats('2026-12-28');
  Future<List<KindStat>> weeklyStats(DateTime monday) async {
    final day = '${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';
    final rows = await db.rpc('weekly_stats', params: {'week_start': day}) as List;
    return [for (final r in rows) KindStat.fromMap(Map<String, dynamic>.from(r as Map))];
  }
}
