// Tải hết một bảng: Supabase chỉ trả tối đa 1000 dòng mỗi lần và không báo gì nếu bị cắt, nên tải từng trang.
// Kiến thức: Lesson 3 (async/await, Future), Lesson 2 (List, vòng lặp).
import 'package:supabase_flutter/supabase_flutter.dart';

Future<List<Map<String, dynamic>>> fetchAll(SupabaseClient db, String table, String orderBy, {bool ascending = true}) async {
  final rows = <Map<String, dynamic>>[];
  while (true) {
    final page = await db.from(table).select().order(orderBy, ascending: ascending).order('id').range(rows.length, rows.length + 999);
    rows.addAll(page);
    if (page.length < 1000) return rows;
  }
}
