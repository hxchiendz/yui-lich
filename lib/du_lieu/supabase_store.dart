// Đọc/ghi dữ liệu thật trên Supabase + hàm đổi lỗi sang tiếng Việt dễ hiểu.
// Kiến thức: Lesson 3 (async/await, Future, kế thừa abstract class, null safety).
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../chuc_nang/a_tai_khoan/data/profile_data.dart';
import '../chuc_nang/b_lich/data/schedules_data.dart';
import '../chuc_nang/d_bai_tap/data/tasks_data.dart';
import '../chuc_nang/e_diem_danh/data/attendance_data.dart';
import '../chuc_nang/f_thong_ke/data/stats_data.dart';
import '../chuc_nang/g_cong_viec/data/cases_data.dart';
import '../chuc_nang/h_cai_dat/data/settings_data.dart';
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

/// Lệnh đọc/ghi của từng bảng nằm trong thư mục data/ của chức năng; ở đây chỉ gom lại.
class SupabaseStore with SchedulesData, TasksData, AttendanceData, StatsData, CasesData, SettingsData, ProfileData implements AppStore {
  SupabaseStore(this.db);
  @override
  final SupabaseClient db;
}
