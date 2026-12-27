// Cài đặt giao diện: màu, ảnh nền, sáng/tối.
// Kiến thức: Lesson 2 (class, Map, const).
import 'package:material_ui/material_ui.dart' show ThemeMode;

/// 4 màu chủ đạo của Yui (tên, giá trị ARGB).
const themeColors = <String, int>{
  'Tím hoa cà': 0xff755788,
  'Xanh ngọc': 0xff186b5a,
  'Hồng đất': 0xffa24a61,
  'Xanh biển': 0xff285fa1,
};

/// Ảnh nền: 'none' là trơn.
const backgrounds = <String, String>{
  'none': 'Trơn',
  'mist': 'Đồi sương',
  'dusk': 'Hoàng hôn',
};

class UserSettings {
  const UserSettings({this.theme = 'system', this.color = 0xff755788, this.background = 'none'});

  final String theme; // system | light | dark
  final int color;
  final String background; // none | mist | dusk

  ThemeMode get themeMode => ThemeMode.values.byName(theme);

  UserSettings copyWith({String? theme, int? color, String? background}) =>
      UserSettings(theme: theme ?? this.theme, color: color ?? this.color, background: background ?? this.background);

  factory UserSettings.fromMap(Map<String, dynamic> m) => UserSettings(
        theme: m['theme'] as String? ?? 'system',
        color: (m['color'] as num?)?.toInt() ?? 0xff755788,
        background: m['background'] as String? ?? 'none',
      );

  Map<String, dynamic> toMap() => {'theme': theme, 'color': color, 'background': background};
}
