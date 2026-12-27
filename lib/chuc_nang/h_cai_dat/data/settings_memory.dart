// Bảng user_settings trong bộ nhớ (DEMO và test).
// Kiến thức: Lesson 3 (mixin, async/await, Future).
import '../../../du_lieu/memory_base.dart';
import '../models/user_settings.dart';

mixin SettingsMemory on MemoryBase {
  var _settings = const UserSettings();

  Future<UserSettings> loadSettings() async => _settings;

  Future<void> saveSettings(UserSettings settings) async {
    check();
    _settings = settings;
  }
}
