// Quên mật khẩu: gửi email đặt lại, rồi dán liên kết (hoặc mã) trong email và nhập mật khẩu mới.
// Kiến thức: Lesson 5 (StatefulWidget, setState, Navigator.pop), Lesson 3 (async/await).
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_store.dart';
import 'auth_background.dart';
import 'password_field.dart';
import 'yui_face.dart';

/// Lấy mã từ liên kết trong email (…/verify?token=abc&type=recovery). null = người dùng nhập mã số.
String? tokenFromLink(String text) => RegExp(r'[?&]token=([^&\s]+)').firstMatch(Uri.decodeFull(text))?.group(1);

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, this.initialEmail = ''});
  final String initialEmail;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  late final email = TextEditingController(text: widget.initialEmail);
  final code = TextEditingController();
  final password = TextEditingController();
  bool sent = false, verified = false, busy = false, hidden = true;
  final look = ValueNotifier(Offset.zero);
  final faceKey = GlobalKey();
  String error = '';

  @override
  void dispose() {
    email.dispose();
    code.dispose();
    password.dispose();
    look.dispose();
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
      await Supabase.instance.client.auth.resetPasswordForEmail(mail);
      if (mounted) setState(() => sent = true);
    });
  }

  Future<void> savePassword() async {
    if (code.text.trim().isEmpty) return setState(() => error = 'Hãy dán liên kết trong email.');
    if (password.text.length < 6) return setState(() => error = 'Mật khẩu cần ít nhất 6 ký tự.');
    await run(() async {
      final auth = Supabase.instance.client.auth;
      // Liên kết chỉ dùng được một lần: nếu bước sau lỗi thì lần bấm lại không kiểm tra nữa.
      if (!verified) {
        final input = code.text.trim();
        final linkToken = tokenFromLink(input);
        if (linkToken != null) {
          await auth.verifyOTP(type: OtpType.recovery, tokenHash: linkToken);
        } else {
          await auth.verifyOTP(type: OtpType.recovery, email: email.text.trim(), token: input);
        }
        verified = true;
      }
      await auth.updateUser(UserAttributes(password: password.text));
      // verifyOTP đã đăng nhập sẵn, nên quay lại là vào thẳng màn chính.
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Quên mật khẩu')),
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
            Text(
              sent
                  ? 'Nếu email này đã có tài khoản, thư đặt lại đã được gửi. Trong thư, đừng bấm vào liên kết mà hãy sao chép địa chỉ liên kết rồi dán vào đây.'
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
            if (sent) ...[
              const SizedBox(height: 12),
              TextField(
                key: const Key('code'),
                controller: code,
                enabled: !verified,
                decoration: const InputDecoration(labelText: 'Liên kết hoặc mã trong email', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              PasswordField(controller: password, label: 'Mật khẩu mới', hidden: hidden, onToggle: () => setState(() => hidden = !hidden)),
            ],
            if (error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(error, style: TextStyle(color: scheme.error)),
              ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('resetNext'),
              onPressed: busy ? null : (sent ? savePassword : sendCode),
              child: busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(sent ? 'Đổi mật khẩu' : 'Gửi email'),
            ),
            if (sent && !verified) TextButton(onPressed: busy ? null : () => setState(() => sent = false), child: const Text('Đổi email hoặc gửi lại')),
          ],
        ),
      ),
    );
  }
}
