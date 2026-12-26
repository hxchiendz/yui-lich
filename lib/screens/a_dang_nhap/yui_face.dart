// Mặt Yui biết nhìn theo con trỏ, nhắm mắt khi gõ mật khẩu, và (khi alive) tự chớp mắt, thở nhẹ: vẽ đôi mắt mới đè lên ảnh yui.png.
// Kiến thức: Lesson 4 (Stack, Image), Lesson 5 (StatefulWidget, vòng đời, dispose), Lesson 6 (assets). Thêm ngoài lesson: CustomPaint, AnimationController, ValueNotifier.
import 'dart:async';
import 'dart:math' show Random;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

class YuiFace extends StatefulWidget {
  const YuiFace({super.key, this.size = 120, this.look = Offset.zero, this.lookListenable, this.closed = false, this.alive = false});

  final double size;

  /// Hướng nhìn: (-1, -1) là góc trên trái, (0, 0) là nhìn thẳng, (1, 1) là góc dưới phải.
  final Offset look;

  /// Nếu có thì dùng thay [look]. Chỉ phần mắt dựng lại khi giá trị đổi, màn hình cha không phải setState mỗi lần con trỏ nhích.
  final ValueListenable<Offset>? lookListenable;
  final bool closed;

  /// true: tự chớp mắt mỗi 3–6 giây và thở nhẹ lên xuống (tắt khi người dùng bật "giảm chuyển động").
  final bool alive;

  Offset get gaze => lookListenable?.value ?? look;

  @override
  State<YuiFace> createState() => _YuiFaceState();
}

class _YuiFaceState extends State<YuiFace> with SingleTickerProviderStateMixin {
  late final breath = AnimationController(vsync: this, duration: const Duration(seconds: 3));
  final random = Random();
  Timer? blinkTimer;
  bool blinking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (widget.alive && !still) {
      if (!breath.isAnimating) breath.repeat(reverse: true);
      if (blinkTimer == null) scheduleBlink();
    } else {
      breath.stop();
      blinkTimer?.cancel();
      blinkTimer = null;
    }
  }

  void scheduleBlink() {
    blinkTimer = Timer(Duration(milliseconds: 3000 + random.nextInt(3000)), () {
      if (!mounted) return;
      setState(() => blinking = true);
      blinkTimer = Timer(const Duration(milliseconds: 150), () {
        if (!mounted) return;
        setState(() => blinking = false);
        scheduleBlink();
      });
    });
  }

  @override
  void dispose() {
    blinkTimer?.cancel();
    breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final closed = widget.closed || blinking;
    // TweenAnimationBuilder tự chạy mượt từ giá trị cũ sang giá trị mới mỗi khi hướng nhìn hoặc [closed] đổi.
    Widget eyes(Offset look) => TweenAnimationBuilder<Offset>(
      tween: Tween(end: look),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      builder: (context, gaze, _) => TweenAnimationBuilder<double>(
        tween: Tween(end: closed ? 0 : 1),
        duration: Duration(milliseconds: blinking ? 60 : 180),
        builder: (context, open, _) => CustomPaint(
          foregroundPainter: _EyesPainter(open, gaze),
          child: Image.asset('assets/yui.png', semanticLabel: closed ? 'Yui đang nhắm mắt' : 'Yui đang mở mắt'),
        ),
      ),
    );
    final face = widget.lookListenable == null
        ? eyes(widget.look)
        : ValueListenableBuilder<Offset>(valueListenable: widget.lookListenable!, builder: (context, look, _) => eyes(look));
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: breath,
        builder: (context, child) => Transform.translate(offset: Offset(0, Curves.easeInOut.transform(breath.value) * -widget.size * .025), child: child),
        child: SizedBox.square(dimension: widget.size, child: face),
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
