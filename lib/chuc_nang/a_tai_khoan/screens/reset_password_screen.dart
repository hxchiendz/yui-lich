// Quên mật khẩu: gửi email đặt lại, dán liên kết/địa chỉ/mã rồi nhập mật khẩu mới. Mở bằng deep link thì chỉ còn 2 ô mật khẩu.
// Kiến thức: Lesson 5 (StatefulWidget, setState, Navigator.pop), Lesson 3 (async/await).
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../du_lieu/supabase_store.dart';
import '../recovery_link.dart';
import 'auth_background.dart';
import 'password_field.dart';
import '../../../chung/yui_face.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, this.initialEmail = '', this.recovered = false, this.auth});
  final String initialEmail;
  final bool recovered; // true: đã có phiên nhờ deep link, chỉ cần đặt mật khẩu mới
  final GoTrueClient? auth; // test truyền bản giả

  /// Đang xác thực bằng thứ người dùng dán: main.dart không mở thêm màn mật khẩu nữa.
  static bool pasting = false;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  late final email = TextEditingController(text: widget.initialEmail);
  final code = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  late bool sent = widget.recovered, verified = widget.recovered;
  int wait = 0; // số giây còn khóa nút gửi thư
  Timer? timer;
  GoTrueClient get auth => widget.auth ?? Supabase.instance.client.auth;
  bool busy = false, hidden = true;
  final look = ValueNotifier(Offset.zero);
  final faceKey = GlobalKey();
  String error = '';

  @override
  void dispose() {
    email.dispose();
    code.dispose();
    password.dispose();
    confirm.dispose();
    look.dispose();
    timer?.cancel();
    ResetPasswordScreen.pasting = false;
    super.dispose();
  }

  Future<void> run(Future<void> Function() job) async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await job();
    } catch (e) {
      if (mounted) setState(() => error = describeError(e));
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> sendCode() async {
    final mail = email.text.trim();
    if (mail.isEmpty) return setState(() => error = 'Hãy nhập email.');
    await run(() async {
      await auth.resetPasswordForEmail(mail, redirectTo: recoveryRedirect);
      if (!mounted) return;
      setState(() {
        sent = true;
        wait = 60;
      });
      timer?.cancel();
      timer = Timer.periodic(const Duration(seconds: 1), (t) {
        setState(() => wait--);
        if (wait == 0) t.cancel();
      });
    });
  }

  /// Đổi thứ người dùng dán thành phiên đăng nhập, mỗi dạng gọi một hàm của Supabase.
  Future<void> verify(Recovery r) async {
    ResetPasswordScreen.pasting = true;
    try {
      switch (r.kind) {
        case RecoveryKind.tokenHash:
          await auth.verifyOTP(type: OtpType.recovery, tokenHash: r.value);
        case RecoveryKind.code:
          await auth.exchangeCodeForSession(r.value);
        case RecoveryKind.refreshToken:
          await auth.setSession(r.value);
        case RecoveryKind.otp:
          await auth.verifyOTP(type: OtpType.recovery, email: email.text.trim(), token: r.value);
        case RecoveryKind.expired || RecoveryKind.invalid:
          throw StateError('đã chặn ở savePassword');
      }
    } catch (_) {
      ResetPasswordScreen.pasting = false;
      rethrow;
    }
  }

  Future<void> savePassword() async {
    final pasted = parseRecovery(code.text);
    if (!verified) {
      if (code.text.trim().isEmpty) return setState(() => error = 'Hãy dán liên kết trong email.');
      if (pasted.kind == RecoveryKind.expired) return setState(() => error = 'Liên kết đã dùng hoặc hết hạn, hãy bấm Gửi lại thư.');
      if (pasted.kind == RecoveryKind.invalid) return setState(() => error = 'Chưa nhận ra liên kết. Hãy sao chép toàn bộ địa chỉ rồi dán lại.');
    }
    if (password.text.length < 6) return setState(() => error = 'Mật khẩu cần ít nhất 6 ký tự.');
    if (widget.recovered && password.text != confirm.text) return setState(() => error = 'Hai mật khẩu chưa giống nhau.');
    await run(() async {
      // Liên kết chỉ dùng được một lần: nếu bước sau lỗi thì lần bấm lại không kiểm tra nữa.
      if (!verified) {
        await verify(pasted);
        verified = true;
      }
      await auth.updateUser(UserAttributes(password: password.text));
      // Đã đăng nhập sẵn, nên về màn đầu là vào thẳng màn chính.
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.recovered ? 'Đặt mật khẩu mới' : 'Quên mật khẩu')),
      body: AuthBackground(
        look: look,
        faceKey: faceKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: YuiFace(key: faceKey, size: 90, lookListenable: look, alive: true),
            ),
            const SizedBox(height: 16),
            if (!widget.recovered) ...[
              Text(
                sent
                    ? 'Mở thư và bấm liên kết. Trình duyệt báo lỗi localhost cũng không sao: sao chép toàn bộ địa chỉ trên thanh địa chỉ rồi dán vào đây. Hoặc nhấn giữ liên kết trong thư → Sao chép địa chỉ liên kết.'
                    : 'Nhập email đã đăng ký, app sẽ gửi thư đặt lại mật khẩu.',
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('resetEmail'),
                controller: email,
                enabled: !sent,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
            ],
            if (sent) ...[
              if (!widget.recovered) ...[
                TextField(
                  key: const Key('code'),
                  controller: code,
                  enabled: !verified,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Địa chỉ hoặc mã trong email', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
              ],
              PasswordField(controller: password, label: 'Mật khẩu mới', hidden: hidden, onToggle: () => setState(() => hidden = !hidden)),
              if (widget.recovered) ...[
                const SizedBox(height: 12),
                PasswordField(controller: confirm, label: 'Nhập lại mật khẩu mới', hidden: hidden, onToggle: () => setState(() => hidden = !hidden)),
              ],
            ],
            if (error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(error, style: TextStyle(color: scheme.error)),
              ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('resetNext'),
              onPressed: busy || (!sent && wait > 0) ? null : (sent ? savePassword : sendCode),
              child: busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(sent ? 'Đổi mật khẩu' : (wait > 0 ? 'Gửi email (${wait}s)' : 'Gửi email')),
            ),
            if (sent && !verified) ...[
              TextButton(key: const Key('resend'), onPressed: busy || wait > 0 ? null : sendCode, child: Text(wait > 0 ? 'Gửi lại thư (${wait}s)' : 'Gửi lại thư')),
              TextButton(onPressed: busy ? null : () => setState(() => sent = false), child: const Text('Đổi email')),
            ],
          ],
        ),
      ),
    );
  }
}
