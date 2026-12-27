// Bảng cases, case_messages: đọc/ghi vụ việc và tin nhắn trên Supabase.
// Kiến thức: Lesson 3 (mixin, async/await, Future).
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../du_lieu/fetch_all.dart';
import '../models/work_case.dart';

mixin CasesData {
  SupabaseClient get db;

  // SQL: select * from cases order by created_at desc;
  // SQL: select * from case_messages order by received_at;
  Future<List<WorkCase>> loadCases() async {
    final caseRows = await fetchAll(db, 'cases', 'created_at', ascending: false);
    final messageRows = await fetchAll(db, 'case_messages', 'received_at');
    final messages = [for (final r in messageRows) CaseMessage.fromMap(r)];
    return [
      for (final r in caseRows) WorkCase.fromMap(r, [for (final m in messages) if (m.caseId == r['id']) m]),
    ];
  }

  // SQL: insert into cases (driver) values ($driver) returning *;
  Future<WorkCase> createCase(String driver, String source, String body) async {
    final row = await db.from('cases').insert({'driver': driver}).select().single();
    final created = WorkCase.fromMap(row);
    try {
      final m = await addMessage(created.id, source, body);
      return created.copyWith(messages: [m]);
    } catch (e) {
      await db.from('cases').delete().eq('id', created.id); // không để lại vụ rỗng
      rethrow;
    }
  }

  // SQL: insert into case_messages (case_id, source, body) values (...) returning *;
  Future<CaseMessage> addMessage(String caseId, String source, String body) async {
    final row = await db.from('case_messages').insert({'case_id': caseId, 'source': source, 'body': body}).select().single();
    return CaseMessage.fromMap(row);
  }

  // SQL: update cases set ... where id = $id;
  Future<void> updateCase(WorkCase c) async {
    await db.from('cases').update(c.toMap()).eq('id', c.id);
  }

  // SQL: delete from cases where id = $id;
  Future<void> deleteCase(String id) async {
    await db.from('cases').delete().eq('id', id);
  }
}
