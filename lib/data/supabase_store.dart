// Đọc/ghi dữ liệu thật trên Supabase + hàm đổi lỗi sang tiếng Việt dễ hiểu.
// Kiến thức: Lesson 3 (async/await, Future, kế thừa abstract class, null safety).
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import '../models/schedule_item.dart';
import '../models/work_case.dart';
import 'app_store.dart';

/// Đổi mọi lỗi thành câu tiếng Việt cho người dùng.
String describeError(Object e) {
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return 'Email hoặc mật khẩu không đúng.';
    if (m.contains('not confirmed')) return 'Email chưa được xác nhận. Hãy mở email xác nhận rồi đăng nhập lại.';
    if (m.contains('already registered')) return 'Email này đã được đăng ký. Hãy đăng nhập.';
    if (m.contains('at least')) return 'Mật khẩu cần ít nhất 6 ký tự.';
    if (m.contains('valid email') || m.contains('invalid email')) return 'Email không hợp lệ.';
    if (e.statusCode == 'otp_expired' || m.contains('expired') || m.contains('token not found') || m.contains('flow state') || m.contains('code challenge')) return 'Liên kết đã dùng hoặc hết hạn, hãy bấm Gửi lại thư.';
    if (m.contains('code verifier')) return 'Địa chỉ này chỉ dùng được trên máy đã bấm "Gửi email". Hãy gửi lại thư từ máy này.';
    if (m.contains('email rate limit')) return 'Đã hết lượt gửi thư (khoảng 2 thư mỗi giờ). Hãy đợi rồi thử lại.';
    if (m.contains('different from the old')) return 'Mật khẩu mới phải khác mật khẩu cũ.';
    if (m.contains('rate limit') || m.contains('only request this after')) return 'Bạn thử quá nhiều lần. Hãy đợi một lúc rồi thử lại.';
  }
  final text = e.toString();
  if (text.contains('SocketException') || text.contains('ClientException') || text.contains('TimeoutException') || text.contains('Failed host lookup')) {
    return 'Không kết nối được mạng. Hãy kiểm tra internet rồi thử lại.';
  }
  debugPrint('Lỗi chưa có câu riêng: $text'); // chi tiết chỉ ghi log, người dùng không thấy
  if (e is PostgrestException) return 'Máy chủ không nhận thao tác này. Hãy thử lại sau.';
  if (e is AuthException) return 'Đăng nhập chưa thành công. Hãy thử lại.';
  return 'Có lỗi xảy ra. Hãy thử lại.';
}

class SupabaseStore implements AppStore {
  SupabaseStore(this.db);
  final SupabaseClient db;

  /// Supabase chỉ trả tối đa 1000 dòng mỗi lần và không báo gì nếu bị cắt, nên tải từng trang 1000 dòng.
  Future<List<Map<String, dynamic>>> _all(String table, String orderBy, {bool ascending = true}) async {
    final rows = <Map<String, dynamic>>[];
    while (true) {
      final page = await db.from(table).select().order(orderBy, ascending: ascending).order('id').range(rows.length, rows.length + 999);
      rows.addAll(page);
      if (page.length < 1000) return rows;
    }
  }

  @override
  Future<List<ScheduleItem>> loadSchedules() async {
    final rows = await _all('schedules', 'starts_at');
    return [for (final r in rows) ScheduleItem.fromMap(r)];
  }

  @override
  Future<void> addSchedules(List<ScheduleItem> items) async {
    await db.from('schedules').insert([for (final i in items) i.toMap()]);
  }

  @override
  Future<void> updateSchedule(ScheduleItem item) async {
    await db.from('schedules').update(item.toMap()).eq('id', item.id);
  }

  @override
  Future<void> deleteSchedule(String id) async {
    await db.from('schedules').delete().eq('id', id);
  }

  @override
  Future<void> deleteSeries(String seriesId, {DateTime? from}) async {
    final query = db.from('schedules').delete().eq('series_id', seriesId);
    await (from == null ? query : query.gte('starts_at', from.toUtc().toIso8601String())); // một lệnh duy nhất
  }

  @override
  Future<List<WorkCase>> loadCases() async {
    final caseRows = await _all('cases', 'created_at', ascending: false);
    final messageRows = await _all('case_messages', 'received_at');
    final messages = [for (final r in messageRows) CaseMessage.fromMap(r)];
    return [
      for (final r in caseRows) WorkCase.fromMap(r, [for (final m in messages) if (m.caseId == r['id']) m]),
    ];
  }

  @override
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

  @override
  Future<CaseMessage> addMessage(String caseId, String source, String body) async {
    final row = await db.from('case_messages').insert({'case_id': caseId, 'source': source, 'body': body}).select().single();
    return CaseMessage.fromMap(row);
  }

  @override
  Future<void> updateCase(WorkCase c) async {
    await db.from('cases').update(c.toMap()).eq('id', c.id);
  }

  @override
  Future<void> deleteCase(String id) async {
    await db.from('cases').delete().eq('id', id);
  }

  @override
  Future<UserSettings> loadSettings() async {
    final row = await db.from('user_settings').select().maybeSingle();
    return row == null ? const UserSettings() : UserSettings.fromMap(row);
  }

  @override
  Future<void> saveSettings(UserSettings settings) async {
    // upsert cần user_id trong dữ liệu để biết dòng nào trùng khóa chính; RLS vẫn ép user_id = người đăng nhập.
    await db.from('user_settings').upsert({'user_id': db.auth.currentUser!.id, ...settings.toMap()});
  }

  @override
  Future<Profile> loadProfile() async {
    final row = await db.from('profiles').select().maybeSingle(); // RLS: chỉ thấy dòng của mình
    return row == null ? const Profile() : Profile.fromMap(row);
  }

  @override
  Future<void> saveProfile(Profile profile) async {
    // Không insert: hồ sơ do trigger tạo lúc đăng ký. Chỉ update dòng có id = người đang đăng nhập.
    await db.from('profiles').update({...profile.toMap(), 'updated_at': DateTime.now().toUtc().toIso8601String()}).eq('id', db.auth.currentUser!.id);
  }
}
