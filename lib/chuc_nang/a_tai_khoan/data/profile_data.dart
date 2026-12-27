// Bảng profiles: đọc/sửa hồ sơ trên Supabase.
// Kiến thức: Lesson 3 (mixin, async/await, Future).
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';

mixin ProfileData {
  SupabaseClient get db;

  // SQL: select * from profiles;  -- RLS: chỉ dòng của mình
  Future<Profile> loadProfile() async {
    final row = await db.from('profiles').select().maybeSingle(); // RLS: chỉ thấy dòng của mình
    return row == null ? const Profile() : Profile.fromMap(row);
  }

  // SQL: update profiles set full_name = $1, student_id = $2, updated_at = now() where id = auth.uid();
  Future<void> saveProfile(Profile profile) async {
    // Không insert: hồ sơ do trigger tạo lúc đăng ký. Chỉ update dòng có id = người đang đăng nhập.
    await db.from('profiles').update({...profile.toMap(), 'updated_at': DateTime.now().toUtc().toIso8601String()}).eq('id', db.auth.currentUser!.id);
  }
}
