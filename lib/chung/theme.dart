// Bộ thiết kế chung: khoảng cách, bo góc, cỡ chữ, màu + icon cố định theo loại lịch, và ThemeData của app.
// Kiến thức: Lesson 2 (class, const, switch), Lesson 4 (Container, Icon, Text), Lesson 5 (StatelessWidget). Thêm ngoài lesson: ThemeData, FontFeature.
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

import '../chuc_nang/b_lich/models/schedule_item.dart';
import 'ui.dart';

/// Khoảng cách: bội số của 4 và 8.
class Space {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 24.0;
}

/// Bo góc: thẻ 16, nút 12, chip 20.
class Radii {
  static const card = 16.0, button = 12.0, chip = 20.0;
}

/// Cỡ chữ: tiêu đề màn 22, tiêu đề thẻ 16 đậm, nội dung 14, phụ 12.
class Sizes {
  static const screenTitle = 22.0, cardTitle = 16.0, body = 14.0, caption = 12.0;
}

/// Số giờ dùng chữ số đều nhau để cột giờ thẳng hàng.
const tabularFigures = [FontFeature.tabularFigures()];

/// Màu của một loại lịch: [accent] là màu vòng tròn, [onAccent] là màu icon nằm trong vòng tròn (tương phản ≥ 4.5:1).
/// Cố định theo loại, không đổi theo màu chủ đạo người dùng chọn. Sáng: màu đậm + icon trắng. Tối: màu nhạt + icon tối.
class KindStyle {
  const KindStyle(this.accent, this.onAccent);
  final Color accent, onAccent;

  factory KindStyle.of(Brightness b, ScheduleKind k) {
    final dark = b == Brightness.dark;
    final on = dark ? const Color(0xff1b1b1f) : const Color(0xffffffff);
    switch (k) {
      case ScheduleKind.study: // xanh dương
        return KindStyle(dark ? const Color(0xff90caf9) : const Color(0xff1565c0), on);
      case ScheduleKind.exam: // đỏ san hô
        return KindStyle(dark ? const Color(0xffff9e8f) : const Color(0xffc73e2a), on);
      case ScheduleKind.shift: // cam hổ phách
        return KindStyle(dark ? const Color(0xffffc266) : const Color(0xffb45309), on);
      case ScheduleKind.personal: // xanh lá
        return KindStyle(dark ? const Color(0xff8fd694) : const Color(0xff2e7d32), on);
    }
  }

  /// Nền thẻ: màu loại pha rất nhạt vào nền màn hình; chữ trong thẻ vẫn dùng màu chữ của theme.
  Color tint(ColorScheme s) => Color.alphaBlend(accent.withValues(alpha: s.brightness == Brightness.dark ? .16 : .08), s.surface);
}

KindStyle kindStyle(BuildContext context, ScheduleKind k) => KindStyle.of(Theme.of(context).brightness, k);

/// Vòng tròn màu có icon riêng của loại lịch.
class KindBadge extends StatelessWidget {
  const KindBadge(this.kind, {super.key, this.size = 36});
  final ScheduleKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = kindStyle(context, kind);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: s.accent),
      child: Icon(kindIcon(kind), size: size * .55, color: s.onAccent),
    );
  }
}

/// ThemeData của app: màu chủ đạo do người dùng chọn, còn khoảng cách/bo góc/chữ theo bộ thiết kế ở trên.
ThemeData buildTheme(Color seed, Brightness b) {
  final base = ThemeData(useMaterial3: true, fontFamily: 'Roboto', colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: b));
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.button));
  return base.copyWith(
    cardTheme: CardThemeData(elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(0, 48), shape: buttonShape)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), shape: buttonShape)),
    inputDecorationTheme: InputDecorationTheme(border: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.button))),
    chipTheme: ChipThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.chip))),
    textTheme: base.textTheme.copyWith(
      titleLarge: base.textTheme.titleLarge?.copyWith(fontSize: Sizes.screenTitle),
      titleMedium: base.textTheme.titleMedium?.copyWith(fontSize: Sizes.cardTitle, fontWeight: FontWeight.w700),
    ),
    // AppBar trong suốt: nếu không đặt, giờ/pin trên thanh trạng thái bị trắng trên nền sáng.
    appBarTheme: AppBarTheme(systemOverlayStyle: b == Brightness.light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light),
  );
}

/// Chấm tím trên lịch: ngày có hạn nộp bài.
Color dueDotColor(Brightness b) => b == Brightness.dark ? const Color(0xffd7a8f0) : const Color(0xff8e24aa);

/// Màu vạch "bây giờ" trên trục thời gian: đỏ, đủ sáng để thấy rõ ở cả nền sáng và tối.
Color nowLineColor(Brightness b) => b == Brightness.dark ? const Color(0xffff6b6b) : const Color(0xffd32f2f);
