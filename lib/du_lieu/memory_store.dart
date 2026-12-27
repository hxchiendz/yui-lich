// Kho dữ liệu trong bộ nhớ, có dữ liệu mẫu quanh ngày hôm nay. Dùng cho DEMO và test. Chỉ gom phần của từng chức năng.
// Kiến thức: Lesson 3 (kế thừa, mixin, implements abstract class).
import '../chuc_nang/a_tai_khoan/data/profile_memory.dart';
import '../chuc_nang/a_tai_khoan/models/profile.dart';
import '../chuc_nang/b_lich/data/schedules_memory.dart';
import '../chuc_nang/d_bai_tap/data/tasks_memory.dart';
import '../chuc_nang/e_diem_danh/data/attendance_memory.dart';
import '../chuc_nang/f_thong_ke/data/stats_memory.dart';
import '../chuc_nang/g_cong_viec/data/cases_memory.dart';
import '../chuc_nang/h_cai_dat/data/settings_memory.dart';
import 'app_store.dart';
import 'memory_base.dart';

class MemoryStore extends MemoryBase with SchedulesMemory, TasksMemory, AttendanceMemory, StatsMemory, CasesMemory, SettingsMemory, ProfileMemory implements AppStore {
  MemoryStore({bool withSample = false}) {
    if (withSample) {
      addSampleSchedules();
      addSampleCases();
      addSampleTasks();
      addSampleAttendance('Cơ sở dữ liệu'); // chỉ đọc _schedules nên xong ngay
      myProfile = const Profile(fullName: 'Trần Văn Minh', studentId: '2380000000');
    }
  }
}
