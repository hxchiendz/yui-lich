// Ô mật khẩu có nút con mắt để hiện/ẩn, dùng chung cho màn đăng nhập và màn đặt lại mật khẩu.
// Kiến thức: Lesson 5 (StatelessWidget, truyền callback), Lesson 4 (Icon, Button).
import 'package:material_ui/material_ui.dart';

class PasswordField extends StatelessWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.hidden,
    required this.onToggle,
    this.focusNode,
    this.label = 'Mật khẩu',
    this.onSubmitted,
    this.errorText,
  });

  final TextEditingController controller;
  final bool hidden;
  final VoidCallback onToggle;
  final FocusNode? focusNode;
  final String label;
  final VoidCallback? onSubmitted;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      obscureText: hidden,
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
        border: const OutlineInputBorder(),
        suffixIcon: IconButton(
          tooltip: hidden ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
          onPressed: onToggle,
          icon: Icon(hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
        ),
      ),
      onSubmitted: (_) => onSubmitted?.call(),
    );
  }
}
