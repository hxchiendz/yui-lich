// Nền chung của các màn đăng nhập/đăng ký/quên mật khẩu: vòng tròn mờ trôi chậm, form hiện dần, lắc khi lỗi, đo hướng con trỏ cho Yui.
// Kiến thức: Lesson 4 (Stack, Container), Lesson 5 (StatefulWidget, vòng đời, dispose). Thêm ngoài lesson: AnimationController, CustomPaint, ValueNotifier.
import 'dart:math';

import 'package:material_ui/material_ui.dart';

class AuthBackground extends StatefulWidget {
  const AuthBackground({super.key, required this.look, required this.faceKey, required this.child, this.shakes = 0});

  /// Hướng nhìn của Yui. Con trỏ nhích chỉ đổi giá trị này, không làm dựng lại màn hình.
  final ValueNotifier<Offset> look;

  /// Khóa của YuiFace để biết Yui đang ở đâu trên màn hình.
  final GlobalKey faceKey;
  final Widget child;

  /// Tăng lên 1 mỗi lần có lỗi thì form lắc một lần.
  final int shakes;

  @override
  State<AuthBackground> createState() => _AuthBackgroundState();
}

class _AuthBackgroundState extends State<AuthBackground> with TickerProviderStateMixin {
  late final drift = AnimationController(vsync: this, duration: const Duration(seconds: 10));
  late final enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  late final shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
  bool started = false, still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    still = MediaQuery.disableAnimationsOf(context); // "giảm chuyển động": mọi thứ đứng yên
    if (still) {
      drift.stop();
      enter.value = 1;
    } else {
      if (!drift.isAnimating) drift.repeat();
      if (!started) enter.forward();
    }
    started = true;
  }

  @override
  void didUpdateWidget(AuthBackground old) {
    super.didUpdateWidget(old);
    if (widget.shakes != old.shakes && !still) shake.forward(from: 0);
  }

  @override
  void dispose() {
    drift.dispose();
    enter.dispose();
    shake.dispose();
    super.dispose();
  }

  void lookAt(Offset pointer) {
    final box = widget.faceKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final away = (pointer - box.localToGlobal(box.size.center(Offset.zero))) / 160;
    widget.look.value = away.distance > 1 ? away / away.distance : away;
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(painter: _CirclesPainter(drift, color))),
        ),
        Listener(
          behavior: HitTestBehavior.translucent,
          onPointerHover: (e) => lookAt(e.position),
          onPointerDown: (e) => lookAt(e.position),
          onPointerMove: (e) => lookAt(e.position),
          child: SafeArea(
            child: FadeTransition(
              opacity: enter,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, .06), end: Offset.zero).animate(CurvedAnimation(parent: enter, curve: Curves.easeOut)),
                child: AnimatedBuilder(
                  animation: shake,
                  builder: (context, child) => Transform.translate(offset: Offset(sin(shake.value * pi * 4) * 10 * (1 - shake.value), 0), child: child),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 3 vòng tròn mờ (RadialGradient, không blur) chạy theo vòng tròn nhỏ; sau đúng 1 chu kỳ (10 giây) trở về chỗ cũ.
class _CirclesPainter extends CustomPainter {
  _CirclesPainter(this.t, this.color) : super(repaint: t);
  final Animation<double> t;
  final Color color;

  static const _alphas = [.12, .095, .06, .03, .012, 0.0]; // độ đậm từ tâm ra rìa
  // (tâm x, tâm y theo tỉ lệ màn hình, bán kính theo bề rộng, pha)
  static const circles = [(.2, .18, .55, 0.0), (.85, .5, .5, 2.1), (.3, .88, .6, 4.2)];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, y, r, phase) in circles) {
      final angle = t.value * 2 * pi + phase;
      final center = Offset(size.width * x + cos(angle) * 30, size.height * y + sin(angle) * 30);
      final radius = size.width * r;
      // Nhiều điểm dừng theo đường cong mềm (không tuyến tính) và độ đậm thấp hơn: tránh các vòng tròn đồng tâm lộ ra do màn hình chỉ có 256 mức mỗi màu.
      final shader = RadialGradient(
        colors: [for (final a in _alphas) color.withValues(alpha: a)],
        stops: [for (var i = 0; i < _alphas.length; i++) i / (_alphas.length - 1)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, Paint()..shader = shader);
    }
  }

  @override
  bool shouldRepaint(_CirclesPainter old) => old.color != color;
}
