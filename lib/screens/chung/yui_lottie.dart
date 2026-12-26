// Hoạt hình Lottie (file JSON tự viết trong assets/lottie), tô theo màu chủ đạo; bật "giảm chuyển động" thì đứng yên ở khung đầu.
// Kiến thức: Lesson 8 (thư viện lottie từ pub.dev, asset), Lesson 6 (assets trong pubspec).
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

class YuiLottie extends StatelessWidget {
  const YuiLottie(this.name, {super.key, this.width = 48, this.height = 48, this.repeat = true});

  final String name; // 'dang_nghi' hoặc 'lap_lanh'
  final double width, height;
  final bool repeat; // false: chạy một lần rồi đứng (màn trống, thông báo), để không chạy mãi

  @override
  Widget build(BuildContext context) {
    return ColorFiltered(
      colorFilter: ColorFilter.mode(Theme.of(context).colorScheme.primary, BlendMode.srcATop), // file vẽ màu trắng, đổi sang màu chủ đạo
      child: Lottie.asset('assets/lottie/$name.json', width: width, height: height, repeat: repeat, animate: !MediaQuery.disableAnimationsOf(context), errorBuilder: (_, _, _) => SizedBox(width: width, height: height)),
    );
  }
}
