// Mặt Yui biết nhìn theo con trỏ và nhắm mắt khi gõ mật khẩu: vẽ đôi mắt mới đè lên ảnh yui.png.
// Kiến thức: Lesson 4 (Stack, Image), Lesson 5 (StatelessWidget), Lesson 6 (assets). Thêm ngoài lesson: CustomPaint để vẽ mắt.
import 'package:material_ui/material_ui.dart';

class YuiFace extends StatelessWidget {
  const YuiFace({super.key, this.size = 120, this.look = Offset.zero, this.closed = false});

  final double size;

  /// Hướng nhìn: (-1, -1) là góc trên trái, (0, 0) là nhìn thẳng, (1, 1) là góc dưới phải.
  final Offset look;
  final bool closed;

  @override
  Widget build(BuildContext context) {
    // TweenAnimationBuilder tự chạy mượt từ giá trị cũ sang giá trị mới mỗi khi [look] hoặc [closed] đổi.
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: closed ? 0 : 1),
        duration: const Duration(milliseconds: 180),
        builder: (context, open, _) => TweenAnimationBuilder<Offset>(
          tween: Tween(end: look),
          duration: const Duration(milliseconds: 120),
          builder: (context, gaze, _) => CustomPaint(
            foregroundPainter: _EyesPainter(open, gaze),
            child: Image.asset('assets/yui.png', semanticLabel: closed ? 'Yui đang nhắm mắt' : 'Yui đang mở mắt'),
          ),
        ),
      ),
    );
  }
}

/// Tọa độ tính theo ảnh gốc 256x256.
class _EyesPainter extends CustomPainter {
  _EyesPainter(this.open, this.gaze);
  final double open; // 1 = mở, 0 = nhắm
  final Offset gaze;

  static const eyes = [Offset(96.3, 146), Offset(158.4, 146)];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 256);
    final skin = Paint()..color = const Color(0xffffdfcb);
    final dark = Paint()..color = const Color(0xff44364f);
    final lid = Paint()
      ..color = dark.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    for (final eye in eyes) {
      canvas.drawOval(Rect.fromCenter(center: eye, width: 20, height: 25), skin); // che mắt có sẵn trong ảnh
      if (open < 0.2) {
        // Mắt nhắm: một đường cong.
        canvas.drawArc(Rect.fromCenter(center: eye, width: 20, height: 12), 0.2, 2.74, false, lid);
        continue;
      }
      final center = eye + Offset(gaze.dx * 6, gaze.dy * 4);
      canvas.drawOval(Rect.fromCenter(center: center, width: 17, height: 22 * open), dark);
      canvas.drawCircle(center + Offset(-2 + gaze.dx * 2, (-7 + gaze.dy * 2) * open), 3.5 * open, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_EyesPainter old) => old.open != open || old.gaze != gaze;
}
