// Kho dữ liệu trong bộ nhớ, có dữ liệu mẫu quanh ngày hôm nay. Dùng cho DEMO và test. Chỉ gom phần của từng chức năng.
// Kiến thức: Lesson 3 (kế thừa, mixin, implements abstract class).
import '../chuc_nang/a_tai_khoan/data/profile_memory.dart';
import '../chuc_nang/a_tai_khoan/models/profile.dart';
import '../chuc_nang/b_lich/data/schedules_memory.dart';
import '../chuc_nang/d_bai_tap/data/tasks_memory.dart';
import '../chuc_nang/g_cong_viec/data/cases_memory.dart';
import '../chuc_nang/h_cai_dat/data/settings_memory.dart';
import 'app_store.dart';
import 'memory_base.dart';

class MemoryStore extends MemoryBase with SchedulesMemory, TasksMemory, CasesMemory, SettingsMemory, ProfileMemory implements AppStore {
  MemoryStore({bool withSample = false}) {
    if (withSample) {
      addSampleSchedules();
      addSampleCases();
      addSampleTasks();
      myProfile = const Profile(fullName: 'Trần Văn Minh', studentId: '2380000000');
    }
  }
}
