// Đọc thứ người dùng dán vào màn Quên mật khẩu (liên kết trong thư, địa chỉ sau khi bấm, hoặc mã số). Hàm thuần.
// Kiến thức: Lesson 2 (class, enum, hàm), Lesson 3 (null safety).

/// Địa chỉ mở thẳng app; phải trùng intent-filter trong AndroidManifest và mục Redirect URLs trên Supabase.
const recoveryRedirect = 'vn.hutech.yuilich://reset-password';

enum RecoveryKind {
  tokenHash, // liên kết trong thư, chưa bấm (?token=…)
  code, // đã bấm, dạng PKCE (?code=…)
  refreshToken, // đã bấm, dạng implicit (#access_token=…&refresh_token=…)
  otp, // mã số
  expired, // địa chỉ báo lỗi: liên kết đã dùng hoặc hết hạn
  invalid, // không nhận ra
}

class Recovery {
  const Recovery(this.kind, [this.value = '']);
  final RecoveryKind kind;
  final String value;
}

Recovery parseRecovery(String text) {
  final s = text.replaceAll(RegExp(r'\s'), ''); // liên kết dài hay bị xuống dòng khi sao chép
  String? param(String name) => RegExp('[?&#]$name=([^&#]+)').firstMatch(s)?.group(1);

  if (param('error') != null || param('error_code') != null) return const Recovery(RecoveryKind.expired);
  if (param('token') case final v?) return Recovery(RecoveryKind.tokenHash, v);
  if (param('code') case final v?) return Recovery(RecoveryKind.code, v);
  if (param('refresh_token') case final v?) return Recovery(RecoveryKind.refreshToken, v);
  if (RegExp(r'^\d{6,10}$').hasMatch(s)) return Recovery(RecoveryKind.otp, s);
  return const Recovery(RecoveryKind.invalid);
}
