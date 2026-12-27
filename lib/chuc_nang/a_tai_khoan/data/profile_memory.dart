// Bảng profiles trong bộ nhớ (DEMO và test).
// Kiến thức: Lesson 3 (mixin, async/await, Future).
import '../../../du_lieu/memory_base.dart';
import '../models/profile.dart';

mixin ProfileMemory on MemoryBase {
  var myProfile = const Profile(); // MemoryStore đặt sẵn khi có dữ liệu mẫu

  Future<Profile> loadProfile() async => myProfile;

  Future<void> saveProfile(Profile profile) async {
    check();
    myProfile = profile;
  }
}
