// Bảng user_settings: cài đặt giao diện trên Supabase.
// Kiến thức: Lesson 3 (mixin, async/await, Future).
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_settings.dart';

mixin SettingsData {
  SupabaseClient get db;

  // SQL: select * from user_settings;  -- RLS: tối đa 1 dòng của mình
  Future<UserSettings> loadSettings() async {
    final row = await db.from('user_settings').select().maybeSingle();
    return row == null ? const UserSettings() : UserSettings.fromMap(row);
  }

  // SQL: insert into user_settings (...) values (...) on conflict (user_id) do update set ...;
  Future<void> saveSettings(UserSettings settings) async {
    // upsert cần user_id trong dữ liệu để biết dòng nào trùng khóa chính; RLS vẫn ép user_id = người đăng nhập.
    await db.from('user_settings').upsert({'user_id': db.auth.currentUser!.id, ...settings.toMap()});
  }
}
