// Giao diện chung để đọc/ghi dữ liệu (MemoryStore cho demo/test, SupabaseStore cho bản thật).
// Kiến thức: Lesson 3 (abstract class, Future/async), Lesson 2 (enum, List).
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../models/profile.dart';
import '../models/schedule_item.dart';
import '../models/work_case.dart';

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

abstract class AppStore {
  Future<List<ScheduleItem>> loadSchedules();

  /// Thêm một hoặc nhiều dòng (lặp tuần) trong một lần ghi: hoặc được hết, hoặc không dòng nào.
  Future<void> addSchedules(List<ScheduleItem> items);
  Future<void> updateSchedule(ScheduleItem item);
  Future<void> deleteSchedule(String id);

  /// Xóa cả chuỗi lặp trong một lệnh. Có [from] thì chỉ xóa các lịch bắt đầu từ mốc đó trở đi.
  Future<void> deleteSeries(String seriesId, {DateTime? from});

  Future<List<WorkCase>> loadCases();
  Future<WorkCase> createCase(String driver, String source, String body);
  Future<CaseMessage> addMessage(String caseId, String source, String body);
  Future<void> updateCase(WorkCase c);
  Future<void> deleteCase(String id);

  Future<UserSettings> loadSettings();
  Future<void> saveSettings(UserSettings settings);

  /// Hồ sơ của người đang đăng nhập (database tự tạo khi đăng ký, nên chỉ đọc và sửa).
  Future<Profile> loadProfile();
  Future<void> saveProfile(Profile profile);
}
