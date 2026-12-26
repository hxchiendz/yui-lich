// Màn đăng nhập / đăng ký bằng email + mật khẩu qua Supabase Auth. Yui nhìn theo con trỏ, nhắm mắt khi gõ mật khẩu.
// Kiến thức: Lesson 5 (StatefulWidget, setState, vòng đời dispose, Navigator), Lesson 3 (async/await), Lesson 4 (Column), Lesson 6 (chạm, di chuyển).
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_store.dart';
import 'password_field.dart';
import 'reset_password_screen.dart';
import 'yui_face.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final passwordFocus = FocusNode();
  final faceKey = GlobalKey(); // để biết Yui đang ở đâu trên màn hình
  bool busy = false, hidden = true;
  Offset look = Offset.zero;
  String error = '', info = '';

  @override
  void initState() {
    super.initState();
    passwordFocus.addListener(() => setState(() {})); // vào/ra ô mật khẩu thì nhắm/mở mắt
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    passwordFocus.dispose();
    super.dispose();
  }

  /// Yui nhìn về phía con trỏ chuột hoặc ngón tay.
  void lookAt(Offset pointer) {
    final box = faceKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final away = (pointer - box.localToGlobal(box.size.center(Offset.zero))) / 160;
    setState(() => look = away.distance > 1 ? away / away.distance : away);
  }

  /// Đang gõ email: Yui nhìn xuống và liếc dần từ trái sang phải theo chữ.
  void lookAtTyping(String text) => setState(() => look = Offset((text.length / 14 - 1).clamp(-1.0, 1.0), 0.8));

  Future<void> submit({required bool signUp}) async {
    final mail = email.text.trim();
    if (mail.isEmpty || password.text.isEmpty) {
      setState(() {
        error = 'Hãy nhập email và mật khẩu.';
        info = '';
      });
      return;
    }
    setState(() {
      busy = true;
      error = '';
      info = '';
    });
    try {
      final auth = Supabase.instance.client.auth;
      if (signUp) {
        final res = await auth.signUp(email: mail, password: password.text);
        if (!mounted) return;
        if (res.session == null) {
          setState(() => info = 'Hãy mở email xác nhận và bấm vào liên kết. Trang mở ra có báo lỗi cũng không sao, quay lại đây bấm Đăng nhập.');
        }
      } else {
        await auth.signInWithPassword(email: mail, password: password.text);
        // Đăng nhập xong, main.dart tự chuyển sang màn chính (lắng nghe onAuthStateChange).
      }
    } catch (e) {
      if (mounted) setState(() => error = describeError(e));
    }
    if (mounted) setState(() => busy = false);
  }

  void forgotPassword() {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ResetPasswordScreen(initialEmail: email.text.trim())));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerHover: (e) => lookAt(e.position), // di chuột (máy tính, chuột cắm ngoài)
        onPointerDown: (e) => lookAt(e.position), // chạm
        onPointerMove: (e) => lookAt(e.position), // kéo
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: YuiFace(key: faceKey, size: 140, look: look, closed: hidden && passwordFocus.hasFocus)),
                    const SizedBox(height: 12),
                    Text('Yui Lịch', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 4),
                    Text('Đăng nhập để xem lịch và công việc của bạn', textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 24),
                    TextField(
                      key: const Key('email'),
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                      onChanged: lookAtTyping,
                    ),
                    const SizedBox(height: 12),
                    PasswordField(
                      controller: password,
                      focusNode: passwordFocus,
                      hidden: hidden,
                      onToggle: () => setState(() => hidden = !hidden),
                      onSubmitted: () => busy ? null : submit(signUp: false),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(key: const Key('forgot'), onPressed: busy ? null : forgotPassword, child: const Text('Quên mật khẩu?')),
                    ),
                    if (error.isNotEmpty) Text(error, style: TextStyle(color: scheme.error)),
                    if (info.isNotEmpty) Text(info, style: TextStyle(color: scheme.primary)),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: busy ? null : () => submit(signUp: false),
                      child: busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Đăng nhập'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(onPressed: busy ? null : () => submit(signUp: true), child: const Text('Đăng ký')),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
