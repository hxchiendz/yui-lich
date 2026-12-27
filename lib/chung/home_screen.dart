// Màn chính: tải dữ liệu, thanh tab dưới (Lịch / Bài tập / Công việc / Cài đặt), ảnh nền, đặt lại nhắc lịch.
// Kiến thức: Lesson 5 (StatefulWidget, setState, initState, truyền callback), Lesson 4 (Stack, Image), Lesson 3 (async/await).
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../du_lieu/app_store.dart';
import '../du_lieu/supabase_store.dart';
import '../chuc_nang/b_lich/models/holiday.dart';
import '../chuc_nang/a_tai_khoan/models/profile.dart';
import '../chuc_nang/b_lich/models/schedule_item.dart';
import '../chuc_nang/g_cong_viec/models/work_case.dart';
import '../chuc_nang/c_nho_yui/assistant.dart';
import '../chuc_nang/d_bai_tap/models/task_item.dart';
import '../chuc_nang/d_bai_tap/screens/tasks_screen.dart';
import '../chuc_nang/e_diem_danh/models/attendance.dart';
import '../chuc_nang/b_lich/holidays.dart';
import '../chuc_nang/b_lich/reminders.dart';
import '../chuc_nang/b_lich/screens/calendar_screen.dart';
import '../chuc_nang/h_cai_dat/screens/settings_screen.dart';
import 'ui.dart';
import '../chuc_nang/g_cong_viec/screens/work_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store, required this.assistant, required this.settings, required this.onSettings, this.email, this.onSignOut, this.onlineHolidays = false});

  final AppStore store;
  final Assistant assistant;
  final UserSettings settings;
  final ValueChanged<UserSettings> onSettings;
  final bool onlineHolidays; // true: hỏi API ngày lễ; DEMO và test chỉ dùng file dự phòng
  final String? email; // email đang đăng nhập, null khi DEMO
  final Future<void> Function()? onSignOut; // null khi chạy DEMO

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;
  bool loaded = false, loading = true;
  String error = '';
  List<ScheduleItem> schedules = [];
  List<WorkCase> cases = [];
  List<TaskItem> tasks = [];
  Map<String, AttendanceStatus> marks = {};
  List<SubjectAttendance> attendance = [];
  List<Holiday> holidays = []; // tải 1 lần khi mở màn, giữ trong bộ nhớ
  Profile profile = const Profile();

  @override
  void initState() {
    super.initState();
    load();
    loadHolidays(DateTime.now().year, online: widget.onlineHolidays).then((h) {
      if (mounted) setState(() => holidays = h);
    });
  }

  /// Tải lại toàn bộ dữ liệu. Các màn con gọi hàm này sau khi lưu xong.
  Future<void> load() async {
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final s = await widget.store.loadSchedules();
      final c = await widget.store.loadCases();
      final t = await widget.store.loadTasks();
      final marked = await widget.store.loadAttendance();
      final summary = await widget.store.attendanceSummary();
      // Chỉ tải cài đặt lần đầu, để lần tải lại không ghi đè thay đổi người dùng vừa chọn.
      final settings = loaded ? null : await widget.store.loadSettings();
      if (!loaded) profile = await widget.store.loadProfile().catchError((_) => const Profile()); // lỗi hồ sơ không chặn app
      if (!mounted) return;
      setState(() {
        schedules = s;
        cases = c;
        tasks = t;
        marks = marked;
        attendance = summary;
        loaded = true;
      });
      if (settings != null) widget.onSettings(settings);
      unawaited(Reminders.sync(s, c, t)); // đặt lại tối đa 60 mốc gần nhất
    } catch (e) {
      if (!mounted) return;
      error = describeError(e);
      if (loaded) showRetrySnack(context, error, load);
    }
    if (mounted) setState(() => loading = false);
  }

  Widget body() {
    if (!loaded) {
      if (loading) return const Center(child: CircularProgressIndicator());
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(error, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: load, child: const Text('Thử lại')),
          ]),
        ),
      );
    }
    // Tên các môn đã có lịch học, để gợi ý ở form bài tập.
    final subjects = {for (final s in schedules) if (s.kind == ScheduleKind.study) s.title}.toList()..sort();
    return IndexedStack(index: tab, children: [
      CalendarScreen(store: widget.store, assistant: widget.assistant, greetingName: profile.firstName, items: schedules, onChanged: load, loading: loading, holidays: holidays, tasks: tasks, subjects: subjects, marks: marks, attendance: attendance),
      TasksScreen(store: widget.store, tasks: tasks, subjects: subjects, onChanged: load, loading: loading),
      WorkScreen(store: widget.store, cases: cases, onChanged: load, loading: loading),
      SettingsScreen(
        store: widget.store,
        settings: widget.settings,
        onSettings: widget.onSettings,
        items: schedules,
        onChanged: load,
        email: widget.email,
        profile: profile,
        onProfile: (p) => setState(() => profile = p),
        onSignOut: widget.onSignOut == null
            ? null
            : () async {
                await Reminders.cancelAll(); // đăng xuất thì hủy hết nhắc
                await widget.onSignOut!();
              },
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.settings.background;
    final openCount = cases.where((c) => c.isOpen).length;
    return Scaffold(
      body: Stack(children: [
        if (bg != 'none') Positioned.fill(child: Image.asset('assets/$bg.jpg', fit: BoxFit.cover)),
        // Lớp phủ để chữ luôn đọc rõ trên ảnh, cả sáng và tối.
        Positioned.fill(child: ColoredBox(color: Theme.of(context).colorScheme.surface.withValues(alpha: bg == 'none' ? 1 : .84))),
        body(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Lịch'),
          const NavigationDestination(icon: Icon(Icons.assignment_outlined), selectedIcon: Icon(Icons.assignment), label: 'Bài tập'),
          NavigationDestination(
            icon: Badge(label: Text('$openCount'), isLabelVisible: openCount > 0, child: const Icon(Icons.forum_outlined)),
            selectedIcon: Badge(label: Text('$openCount'), isLabelVisible: openCount > 0, child: const Icon(Icons.forum)),
            label: 'Công việc',
          ),
          const NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Cài đặt'),
        ],
      ),
    );
  }
}
