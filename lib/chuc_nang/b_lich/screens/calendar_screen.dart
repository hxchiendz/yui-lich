// Tab Lịch: lịch tháng thu gọn được, thẻ Bây giờ/Tiếp theo có Yui, trục thời gian trong ngày, nút "+" (Thêm lịch / Nhờ Yui), tìm kiếm.
// Kiến thức: Lesson 4 (Row, Column, Stack, Container, Icon), Lesson 5 (StatefulWidget, setState, dispose, Navigator.push/pop), Lesson 6 (chạm). Thêm ngoài lesson: AnimatedSwitcher, Timer.
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../du_lieu/app_store.dart';
import '../models/holiday.dart';
import '../models/schedule_item.dart';
import '../../c_nho_yui/assistant.dart';
import '../../d_bai_tap/models/task_item.dart';
import '../../e_diem_danh/models/attendance.dart';
import '../../f_thong_ke/screens/stats_screen.dart';
import '../../d_bai_tap/screens/task_form.dart';
import '../yui_says.dart';
import '../../c_nho_yui/screens/assistant_screen.dart';
import 'schedule_form.dart';
import 'day_timeline.dart';
import 'month_strip.dart';
import 'now_card.dart';
import 'search_screen.dart';
import '../../../chung/theme.dart';
import '../../../chung/ui.dart';
import '../../../chung/yui_lottie.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.store, required this.assistant, required this.items, required this.onChanged, this.loading = false, this.holidays = const [], this.greetingName = '', this.tasks = const [], this.subjects = const [], this.marks = const {}, this.attendance = const []});

  final Map<String, AttendanceStatus> marks; // id buổi học → điểm danh
  final List<SubjectAttendance> attendance; // để Yui nhắc môn vắng nhiều

  final List<TaskItem> tasks;
  final List<String> subjects; // tên môn để gợi ý khi thêm bài tập

  final AppStore store;
  final Assistant assistant;
  final List<ScheduleItem> items;
  final VoidCallback onChanged; // báo cho màn chính tải lại
  final bool loading;
  final List<Holiday> holidays;
  final String greetingName; // trống thì không hiện lời chào

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime selected = dayOnly(DateTime.now());
  bool expanded = false; // lịch tháng đang mở cả tháng (true) hay thu về một tuần (false)
  bool forward = true; // lần đổi ngày gần nhất đi tới (true) hay lùi (false): quyết định hướng trượt
  Offset look = Offset.zero; // Yui đang nhìn về đâu
  bool blinking = false;
  Timer? lookTimer, blinkTimer, clockTimer;

  @override
  void initState() {
    super.initState();
    clockTimer = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {})); // câu của Yui tự cập nhật theo phút
    scheduleBlink();
  }

  @override
  void dispose() {
    lookTimer?.cancel();
    blinkTimer?.cancel();
    clockTimer?.cancel();
    super.dispose();
  }

  /// Chớp mắt thỉnh thoảng: hẹn một lần rồi mới hẹn lần tiếp theo (không dùng Timer lặp).
  void scheduleBlink() {
    blinkTimer = Timer(Duration(seconds: 3 + math.Random().nextInt(4)), () {
      setState(() => blinking = true);
      blinkTimer = Timer(const Duration(milliseconds: 250), () {
        setState(() => blinking = false);
        scheduleBlink();
      });
    });
  }

  /// Yui liếc về hướng [gaze], khoảng 1,5 giây sau nhìn thẳng lại.
  void glance(Offset gaze) {
    lookTimer?.cancel();
    setState(() => look = gaze);
    lookTimer = Timer(const Duration(milliseconds: 1500), () => setState(() => look = Offset.zero));
  }

  void select(DateTime day, {Offset? gaze}) {
    final d = dayOnly(day);
    if (!sameDay(d, selected)) {
      setState(() {
        forward = d.isAfter(selected);
        selected = d;
      });
    }
    if (gaze != null) glance(gaze);
  }

  void step(int direction) => select(expanded ? addMonths(selected, direction) : DateTime(selected.year, selected.month, selected.day + 7 * direction));

  Future<void> pickDay() async {
    final picked = await showDatePicker(context: context, initialDate: selected, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (picked != null) select(picked);
  }

  Future<void> openForm([ScheduleItem? item]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ScheduleFormScreen(store: widget.store, existing: widget.items, item: item, initialDay: selected)),
    );
    // Điểm danh lưu ngay trong form, nên mở lịch học rồi bấm Back cũng phải tải lại.
    if (saved == true || item?.kind == ScheduleKind.study) widget.onChanged();
  }

  Future<void> openTask([TaskItem? task]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TaskFormScreen(store: widget.store, task: task, subjects: widget.subjects, initialDay: selected)),
    );
    if (saved == true) widget.onChanged();
  }

  Future<void> openSearch() => Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => SearchScreen(store: widget.store, items: widget.items, onChanged: widget.onChanged)),
      );

  Future<void> openAssistant() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AssistantScreen(store: widget.store, assistant: widget.assistant, existing: widget.items)),
    );
    if (saved == true) {
      widget.onChanged();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Row(children: [const YuiLottie('lap_lanh', width: 32, height: 32, repeat: false), const SizedBox(width: 8), const Expanded(child: Text('Đã lưu lịch Yui soạn.'))])));
      }
    }
  }

  List<ScheduleItem> itemsOn(DateTime day) => [for (final i in widget.items) if (sameDay(i.startsAt, day)) i];

  bool get reduceMotion => MediaQuery.disableAnimationsOf(context);
  Duration get slide => reduceMotion ? Duration.zero : const Duration(milliseconds: 250);

  Widget header() {
    // Wrap: chữ hệ thống lớn thì nhóm nút tự xuống dòng thay vì tràn khung.
    return Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
      InkWell(
        borderRadius: BorderRadius.circular(Radii.button),
        onTap: pickDay,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.sm),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(child: Text('Tháng ${selected.month}, ${selected.year}', maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge)),
            const Icon(Icons.arrow_drop_down),
          ]),
        ),
      ),
      Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: expanded ? 'Tháng trước' : 'Tuần trước', onPressed: () => step(-1), icon: const Icon(Icons.chevron_left)),
        IconButton(tooltip: expanded ? 'Tháng sau' : 'Tuần sau', onPressed: () => step(1), icon: const Icon(Icons.chevron_right)),
        TextButton(onPressed: () => select(DateTime.now()), child: const Text('Hôm nay')),
      ]),
    ]);
  }

  /// Một lựa chọn lớn trong bảng "+".
  Widget addChoice(BuildContext sheet, IconData icon, String title, String subtitle, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.surfaceContainerHigh,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.pop(sheet, value),
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Row(children: [
            CircleAvatar(radius: 24, backgroundColor: scheme.primaryContainer, child: Icon(icon, color: scheme.onPrimaryContainer)),
            const SizedBox(width: Space.lg),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                Text(subtitle, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: Sizes.body)),
              ]),
            ),
            Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
          ]),
        ),
      ),
    );
  }

  /// Nút "+" mở bảng nhỏ từ dưới lên: Thêm lịch (form) hoặc Nhờ Yui (màn AI).
  Future<void> openAddSheet() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true, // không giới hạn 9/16 chiều cao: chữ lớn vẫn thấy đủ 2 lựa chọn
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            addChoice(sheet, Icons.edit_calendar, 'Thêm lịch', 'Điền tên, giờ, nhắc trước và lặp hằng tuần', 'form'),
            addChoice(sheet, Icons.assignment_add, 'Thêm bài tập', 'Ghi hạn nộp để Yui nhắc', 'task'),
            addChoice(sheet, Icons.auto_awesome, 'Nhờ Yui', 'Chọn nhanh hoặc kể cho Yui, Yui soạn lịch giúp bạn', 'assistant'),
          ]),
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'form') openForm();
    if (choice == 'task') openTask();
    if (choice == 'assistant') openAssistant();
  }

  /// Trượt ngang kèm mờ dần: sang ngày sau thì vào từ phải, về ngày trước thì vào từ trái.
  Widget slideTransition(Widget child, Animation<double> animation) {
    final incoming = child.key == ValueKey(selected);
    final dir = forward ? 1.0 : -1.0;
    // Tween chạy theo animation: bản mới đi từ biên về 0; bản cũ (animation chạy ngược 1 → 0) đi từ 0 ra biên đối diện.
    final offset = Tween<Offset>(begin: Offset((incoming ? dir : -dir) * .25, 0), end: Offset.zero).animate(animation);
    return FadeTransition(opacity: animation, child: SlideTransition(position: offset, child: child));
  }

  void swipe(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (v < -250) {
      select(DateTime(selected.year, selected.month, selected.day + 1), gaze: const Offset(1, 0)); // sang ngày sau: Yui liếc phải
    } else if (v > 250) {
      select(DateTime(selected.year, selected.month, selected.day - 1), gaze: const Offset(-1, 0));
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday = sameDay(selected, now);
    final dayItems = itemsOn(selected)..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Yui Lịch'),
        actions: [
          IconButton(tooltip: 'Thống kê', onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StatsScreen(store: widget.store))), icon: const Icon(Icons.bar_chart)),
          IconButton(tooltip: 'Tìm kiếm', onPressed: openSearch, icon: const Icon(Icons.search)),
        ],
      ),
      floatingActionButton: FloatingActionButton(heroTag: 'addFab', tooltip: 'Thêm', onPressed: openAddSheet, child: const Icon(Icons.add)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, 120), // đệm dưới: cuộn hết thì lịch cuối nằm hẳn trên nút "+"
        children: [
          if (widget.loading) const LinearProgressIndicator(),
          if (widget.greetingName.isNotEmpty) Text('Chào ${widget.greetingName}', key: const Key('greeting'), maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
          header(),
          MonthStrip(
            selected: selected,
            expanded: expanded,
            items: widget.items,
            holidays: widget.holidays,
            dueDays: {for (final t in pendingTasks(widget.tasks)) dayOnly(t.dueAt)},
            onSelect: (day, column) => select(day, gaze: Offset((column - 3) / 3, -.8)), // ô nằm phía trên Yui, nên Yui liếc lên về phía ngày đó
            onExpanded: (v) => setState(() => expanded = v),
            onStep: step,
          ),
          NowCard(items: widget.items, now: now, showInfo: isToday, says: yuiSays(widget.items, selected, now, holidays: widget.holidays, tasks: widget.tasks, attendance: widget.attendance), look: look, blinking: blinking, onOpen: openForm),
          const SizedBox(height: Space.lg),
          Text('${weekdayName(selected)}, ${fmtDate(selected)}', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Space.sm),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: swipe,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 240),
              child: AnimatedSwitcher(
                duration: slide,
                transitionBuilder: slideTransition,
                layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                child: DayTimeline(key: ValueKey(dayOnly(selected)), day: selected, items: dayItems, now: now, holiday: holidayOn(widget.holidays, selected), onOpen: openForm, due: [for (final t in pendingTasks(widget.tasks)) if (sameDay(t.dueAt, selected)) t], onOpenTask: openTask, marks: widget.marks),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
