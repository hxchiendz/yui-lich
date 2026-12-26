/// Khóa công khai (publishable) của Supabase, được phép nằm trong app.
/// Dữ liệu được bảo vệ bằng đăng nhập + Row Level Security.
/// KHÔNG BAO GIỜ đặt khóa bí mật (khóa quản trị) vào đây.
const supabaseUrl = 'https://zvebwqtzwkldjmmhiwkd.supabase.co';
const supabaseKey = 'sb_publishable_qNgLcZ6YODEm9uHoN0HWhQ_B-6KAGIp';

/// true: chạy bằng dữ liệu mẫu trong bộ nhớ, không cần mạng và đăng nhập.
const demoMode = bool.fromEnvironment('DEMO');
