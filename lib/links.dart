// Danh sách liên kết hiển thị ở màn "Liên kết & thông tin". Muốn thêm link chỉ cần thêm 1 dòng AppLink.
// Kiến thức: Lesson 2 (class, const, List), Lesson 8 (liên kết ngoài, pub.dev).
import 'config.dart';

class AppLink {
  const AppLink(this.name, this.description, this.url);
  final String name, description, url;
}

const _project = 'https://supabase.com/dashboard/project/zvebwqtzwkldjmmhiwkd';

const appLinks = [
  AppLink('Supabase – Tổng quan project', 'Trang chính của project', _project),
  AppLink('Supabase – Bảng dữ liệu', 'Xem và sửa các bảng lịch, vụ việc', '$_project/editor'),
  AppLink('Supabase – Người dùng (Auth)', 'Danh sách tài khoản đăng nhập', '$_project/auth/users'),
  AppLink('Supabase – Edge Functions (AI)', 'Hàm ai-schedule cho màn Nhờ Yui', '$_project/functions'),
  AppLink('Supabase – Secrets (khóa Gemini)', 'Nơi cất khóa Gemini phía máy chủ', '$_project/functions/secrets'),
  AppLink('API URL của app', 'Địa chỉ máy chủ Supabase mà app gọi', supabaseUrl),
  AppLink('Địa chỉ hàm AI', 'Edge Function nhận câu của bạn', '$supabaseUrl/functions/v1/ai-schedule'),
  AppLink('Google AI Studio (khóa Gemini)', 'Nơi tạo khóa Gemini', 'https://aistudio.google.com/apikey'),
  AppLink('API ngày lễ (Nager.Date)', 'Nguồn ngày lễ Việt Nam trên lịch', 'https://date.nager.at'),
  AppLink('pub.dev', 'Kho thư viện Dart và Flutter', 'https://pub.dev'),
  AppLink('Mã nguồn trên GitHub', 'Toàn bộ code và lịch sử commit của đồ án', 'https://github.com/hxchiendz/yui-lich'),
];
