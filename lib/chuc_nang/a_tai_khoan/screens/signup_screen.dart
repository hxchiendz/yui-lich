// Màn đăng ký: họ tên, MSSV, email, mật khẩu (nhập hai lần), kiểm tra từng ô rồi gọi Supabase Auth signUp kèm họ tên/MSSV.
// Kiến thức: Lesson 5 (StatefulWidget, setState, vòng đời dispose, Navigator.pop), Lesson 3 (async/await, Map), Lesson 4 (Column, TextField).
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../du_lieu/supabase_store.dart';
import 'auth_background.dart';
import 'password_field.dart';
import '../../../chung/yui_face.dart';

/// Kiểm tra form đăng ký. Trả về Map: tên ô → câu lỗi tiếng Việt. Rỗng là hợp lệ. Hàm thuần nên test được.
Map<String, String> validateSignUp({
  required String fullName,
  required String studentId,
  required String email,
  required String password,
  required String confirm,
}) {
  final name = fullName.trim();
  return {
    if (name.isEmpty) 'fullName': 'Hãy nhập họ tên.' else if (name.length > 80) 'fullName': 'Họ tên tối đa 80 ký tự.',
    if (studentId.trim().length > 20) 'studentId': 'MSSV tối đa 20 ký tự.',
    if (!email.trim().contains('@')) 'email': 'Email phải có dấu @.',
    if (password.length < 6) 'password': 'Mật khẩu cần ít nhất 6 ký tự.',
    if (confirm != password) 'confirm': 'Hai mật khẩu chưa khớp.',
  };
}

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final fullName = TextEditingController();
  final studentId = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  final passwordFocus = FocusNode();
  final confirmFocus = FocusNode();
  final faceKey = GlobalKey();
  bool busy = false, hidden = true;
  final look = ValueNotifier(Offset.zero);
  int shakes = 0;
  Map<String, String> errors = {};
  String error = '';

  @override
  void initState() {
    super.initState();
    passwordFocus.addListener(() => setState(() {}));
    confirmFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in [fullName, studentId, email, password, confirm]) {
      c.dispose();
    }
    passwordFocus.dispose();
    confirmFocus.dispose();
    look.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final found = validateSignUp(fullName: fullName.text, studentId: studentId.text, email: email.text, password: password.text, confirm: confirm.text);
    setState(() {
      errors = found;
      error = '';
      if (found.isNotEmpty) shakes++;
    });
    if (found.isNotEmpty) return;
    setState(() => busy = true);
    try {
      final mail = email.text.trim();
      final res = await Supabase.instance.client.auth.signUp(
        email: mail,
        password: password.text,
        data: {'full_name': fullName.text.trim(), 'student_id': studentId.text.trim()}, // trigger trong database tạo hồ sơ từ đây
      );
      if (!mounted) return;
      // Có phiên: main.dart tự chuyển sang màn chính. Chưa có phiên: về màn đăng nhập kèm email để người dùng xác nhận email.
      Navigator.pop(context, res.session == null ? mail : null);
      return;
    } catch (e) {
      if (mounted) {
        setState(() {
          error = describeError(e);
          shakes++;
        });
      }
    }
    if (mounted) setState(() => busy = false);
  }

  Widget field(String key, TextEditingController c, String label, {TextInputType? type}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      key: Key(key),
      controller: c,
      keyboardType: type,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), errorText: errors[key]),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng ký')),
      body: AuthBackground(
        look: look,
        faceKey: faceKey,
        shakes: shakes,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: YuiFace(
                      key: faceKey,
                      size: 100,
                      lookListenable: look,
                      alive: true,
                      closed: hidden && (passwordFocus.hasFocus || confirmFocus.hasFocus),
                    ),
                  ),
                  const SizedBox(height: 16),
                  field('fullName', fullName, 'Họ tên'),
                  field('studentId', studentId, 'MSSV (không bắt buộc)'),
                  field('email', email, 'Email', type: TextInputType.emailAddress),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PasswordField(
                      controller: password,
                      focusNode: passwordFocus,
                      hidden: hidden,
                      errorText: errors['password'],
                      onToggle: () => setState(() => hidden = !hidden),
                    ),
                  ),
                  PasswordField(
                    controller: confirm,
                    focusNode: confirmFocus,
                    label: 'Nhập lại mật khẩu',
                    hidden: hidden,
                    errorText: errors['confirm'],
                    onToggle: () => setState(() => hidden = !hidden),
                    onSubmitted: () => busy ? null : submit(),
                  ),
                  if (error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(error, style: TextStyle(color: scheme.error)),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    key: const Key('signUp'),
                    onPressed: busy ? null : submit,
                    child: busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Đăng ký'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
