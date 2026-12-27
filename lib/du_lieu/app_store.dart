// Giao diện chung để đọc/ghi dữ liệu (MemoryStore cho demo/test, SupabaseStore cho bản thật).
// Kiến thức: Lesson 3 (abstract class, Future/async), Lesson 2 (enum, List).
import '../chuc_nang/a_tai_khoan/models/profile.dart';
import '../chuc_nang/b_lich/models/schedule_item.dart';
import '../chuc_nang/d_bai_tap/models/task_item.dart';
import '../chuc_nang/e_diem_danh/models/attendance.dart';
import '../chuc_nang/f_thong_ke/models/week_stats.dart';
import '../chuc_nang/g_cong_viec/models/work_case.dart';
import '../chuc_nang/h_cai_dat/models/user_settings.dart';

export '../chuc_nang/h_cai_dat/models/user_settings.dart';

abstract class AppStore {
  Future<List<ScheduleItem>> loadSchedules();

  /// Thêm một hoặc nhiều dòng (lặp tuần) trong một lần ghi: hoặc được hết, hoặc không dòng nào.
  Future<void> addSchedules(List<ScheduleItem> items);
  Future<void> updateSchedule(ScheduleItem item);
  Future<void> deleteSchedule(String id);

  /// Xóa cả chuỗi lặp trong một lệnh. Có [from] thì chỉ xóa các lịch bắt đầu từ mốc đó trở đi.
  Future<void> deleteSeries(String seriesId, {DateTime? from});

  Future<List<TaskItem>> loadTasks();
  Future<void> addTask(TaskItem task);
  Future<void> updateTask(TaskItem task);
  Future<void> deleteTask(String id);
  Future<void> setTaskDone(String id, bool done);

  /// id buổi học → trạng thái. [markAttendance] với null là bỏ điểm danh.
  Future<Map<String, AttendanceStatus>> loadAttendance();
  Future<void> markAttendance(String scheduleId, AttendanceStatus? status);
  Future<List<SubjectAttendance>> attendanceSummary();

  /// Số buổi và số phút theo loại của tuần bắt đầu từ thứ 2 [monday].
  Future<List<KindStat>> weeklyStats(DateTime monday);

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
