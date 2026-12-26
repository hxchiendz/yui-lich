// Tab Lịch: xem tuần/tháng, đổi ngày có animation, thẻ "Tiếp theo" có Yui nói và nhìn theo, tìm kiếm, nhờ Yui tạo lịch.
// Kiến thức: Lesson 4 (Row, Column, Stack, Container, Icon), Lesson 5 (StatefulWidget, setState, dispose, Navigator.push/pop), Lesson 6 (chạm). Thêm ngoài lesson: AnimatedSwitcher, Timer.
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/app_store.dart';
import '../../models/holiday.dart';
import '../../models/schedule_item.dart';
import '../../services/assistant.dart';
import '../../services/yui_says.dart';
import '../c_nho_yui/assistant_screen.dart';
import 'schedule_form.dart';
import 'search_screen.dart';
import '../chung/theme.dart';
import '../chung/ui.dart';
import '../a_dang_nhap/yui_face.dart';
import '../chung/yui_lottie.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.store, required this.assistant, required this.items, required this.onChanged, this.loading = false, this.holidays = const [], this.greetingName = ''});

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
  bool monthMode = false;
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

  void step(int direction) => select(monthMode ? addMonths(selected, direction) : DateTime(selected.year, selected.month, selected.day + 7 * direction));

  Future<void> pickDay() async {
    final picked = await showDatePicker(context: context, initialDate: selected, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (picked != null) select(picked);
  }

  Future<void> openForm([ScheduleItem? item]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ScheduleFormScreen(store: widget.store, existing: widget.items, item: item, initialDay: selected)),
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

  /// AnimatedSize không chạy được với thời lượng 0, nên khi giảm chuyển động thì bỏ hẳn.
  Widget animatedSize(Widget child, {Alignment alignment = Alignment.topCenter}) =>
      reduceMotion ? child : AnimatedSize(duration: slide, alignment: alignment, child: child);

  Widget header() {
    // Wrap: chữ hệ thống lớn thì nhóm nút tự xuống dòng thay vì tràn khung.
    return Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
      InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: pickDay,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(child: Text('Tháng ${selected.month}, ${selected.year}', maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge)),
            const Icon(Icons.arrow_drop_down),
          ]),
        ),
      ),
      Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: monthMode ? 'Tháng trước' : 'Tuần trước', onPressed: () => step(-1), icon: const Icon(Icons.chevron_left)),
        IconButton(tooltip: monthMode ? 'Tháng sau' : 'Tuần sau', onPressed: () => step(1), icon: const Icon(Icons.chevron_right)),
        TextButton(onPressed: () => select(DateTime.now()), child: const Text('Hôm nay')),
      ]),
    ]);
  }

  /// Một ô ngày: vòng tròn (chuyển mượt khi chọn) và chấm báo có lịch (đỏ nếu có lịch thi).
  Widget dayCell(DateTime day, int column, {required bool inMonth, bool showWeekday = false}) {
    final scheme = Theme.of(context).colorScheme;
    final isSelected = sameDay(day, selected);
    final dayItems = itemsOn(day);
    final dot = dayItems.isEmpty ? Colors.transparent : (dayItems.any((i) => i.kind == ScheduleKind.exam) ? scheme.error : scheme.tertiary);
    final holiday = holidayOn(widget.holidays, day) != null;
    final base = holiday ? scheme.error : scheme.onSurface; // ngày lễ: chữ số đỏ
    final textColor = isSelected ? scheme.onPrimary : (inMonth ? base : base.withValues(alpha: .38));
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => select(day, gaze: Offset((column - 3) / 3, -.8)), // ô nằm phía trên Yui, nên Yui liếc lên về phía ngày đó
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (showWeekday) ...[Text(weekdayShort(day), style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)), const SizedBox(height: 4)],
          AnimatedContainer(
            duration: slide,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? scheme.primary : Colors.transparent,
              border: !isSelected && sameDay(day, DateTime.now()) ? Border.all(color: scheme.primary, width: 1.5) : null,
            ),
            child: Text('${day.day}', style: TextStyle(fontWeight: FontWeight.w500, color: textColor)),
          ),
          const SizedBox(height: 4),
          Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: dot)),
        ]),
      ),
    );
  }

  Widget weekStrip() {
    final monday = DateTime(selected.year, selected.month, selected.day - (selected.weekday - 1));
    return Row(children: [
      for (var i = 0; i < 7; i++) Expanded(child: dayCell(DateTime(monday.year, monday.month, monday.day + i), i, inMonth: true, showWeekday: true)),
    ]);
  }

  Widget monthGrid() {
    final scheme = Theme.of(context).colorScheme;
    final first = DateTime(selected.year, selected.month, 1);
    final daysInMonth = DateTime(selected.year, selected.month + 1, 0).day;
    final rows = ((first.weekday - 1) + daysInMonth + 6) ~/ 7;
    return Column(children: [
      Row(children: [for (final name in weekdayNames) Expanded(child: Center(child: Text(name, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant))))]),
      for (var r = 0; r < rows; r++)
        Row(children: [
          for (var c = 0; c < 7; c++)
            Expanded(
              child: Builder(builder: (context) {
                final day = DateTime(first.year, first.month, 1 - (first.weekday - 1) + r * 7 + c);
                return dayCell(day, c, inMonth: day.month == selected.month);
              }),
            ),
        ]),
    ]);
  }

  Widget speechBubble(String text) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(clipBehavior: Clip.none, children: [
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(14)),
        child: animatedSize(
          alignment: Alignment.topLeft,
          AnimatedSwitcher(
            duration: slide,
            child: Text(text, key: ValueKey(text), style: TextStyle(color: scheme.onSurface)),
          ),
        ),
      ),
      Positioned(right: 36, top: 2, child: Transform.rotate(angle: math.pi / 4, child: Container(width: 12, height: 12, color: scheme.surface))), // cái đuôi chỉ lên Yui
    ]);
  }

  Widget yuiCard() {
    final now = DateTime.now();
    final upcoming = widget.items.where((i) => i.endsAt.isAfter(now)).toList()..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final next = upcoming.isEmpty ? null : upcoming.first;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: next == null ? null : () => openForm(next),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Tiếp theo', style: TextStyle(color: scheme.onSecondaryContainer, fontSize: 12)),
                  const SizedBox(height: 4),
                  if (next == null)
                    Text('Chưa có lịch sắp tới', style: TextStyle(color: scheme.onSecondaryContainer, fontSize: 16))
                  else ...[
                    Text(next.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSecondaryContainer, fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('${fmtTime(next.startsAt)} · ${fmtDayMonth(next.startsAt)}${next.place.isEmpty ? '' : ' · ${next.place}'}',
                        maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSecondaryContainer)),
                  ],
                ]),
              ),
              const SizedBox(width: 12),
              YuiFace(size: 72, look: look, closed: blinking),
            ]),
            speechBubble(yuiSays(widget.items, selected, now, holidays: widget.holidays)),
          ]),
        ),
      ),
    );
  }

  Widget timelineRow(ScheduleItem item) {
    final scheme = Theme.of(context).colorScheme;
    final bg = kindStyle(context, item.kind).tint(scheme);
    final fg = scheme.onSurface;
    final nextDay = !sameDay(item.startsAt, item.endsAt);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 48,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(fmtTime(item.startsAt), style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(fmtTime(item.endsAt), style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
            ]),
          ),
        ),
        Column(children: [
          const SizedBox(height: 16),
          Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.primary)),
          Expanded(child: Container(width: 2, color: scheme.outlineVariant)),
        ]),
        const SizedBox(width: 10),
        Expanded(
          child: Card(
            color: bg,
            margin: const EdgeInsets.only(bottom: 8),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => openForm(item),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(kindIcon(item.kind), size: 18, color: fg),
                    const SizedBox(width: 6),
                    Expanded(child: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w700))),
                    if (item.seriesId != null) Icon(Icons.repeat, size: 16, color: fg),
                    if (item.remindMinutes != null) Icon(Icons.notifications_active_outlined, size: 16, color: fg),
                  ]),
                  if (item.place.isNotEmpty) Text(item.place, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg)),
                  Text('${kindLabel(item.kind)}${nextDay ? ' · kết thúc hôm sau' : ''}', style: TextStyle(color: fg, fontSize: 12)),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  /// Danh sách của một ngày. Mỗi ngày có một key riêng để AnimatedSwitcher biết khi nào phải chuyển cảnh.
  Widget dayList(DateTime day) {
    final dayItems = itemsOn(day)..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final holiday = holidayOn(widget.holidays, day);
    return Column(key: ValueKey(dayOnly(day)), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (holiday != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('🎉 ${holiday.localName}', style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w700)),
        ),
      if (dayItems.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(children: [
            const YuiLottie('lap_lanh', width: 56, height: 56, repeat: false),
            const SizedBox(height: 8),
            Text('Không có lịch trong ngày này', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            Text('Chạm + để thêm lịch, hoặc nhờ Yui soạn giúp.', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ]),
        ),
      for (final item in dayItems) timelineRow(item),
    ]);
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
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Yui Lịch'),
          if (widget.greetingName.isNotEmpty) Text('Chào ${widget.greetingName}', key: const Key('greeting'), maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
        ]),
        actions: [IconButton(tooltip: 'Tìm kiếm', onPressed: openSearch, icon: const Icon(Icons.search))],
      ),
      floatingActionButton: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
        FloatingActionButton.extended(heroTag: 'assistantFab', tooltip: 'Nhờ Yui soạn lịch', onPressed: openAssistant, icon: const Icon(Icons.auto_awesome), label: const Text('Nhờ Yui')),
        const SizedBox(height: 12),
        FloatingActionButton(heroTag: 'calendarFab', tooltip: 'Thêm lịch', onPressed: () => openForm(), child: const Icon(Icons.add)),
      ]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 152),
        children: [
          if (widget.loading) const LinearProgressIndicator(),
          header(),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              segments: const [ButtonSegment(value: false, label: Text('Tuần')), ButtonSegment(value: true, label: Text('Tháng'))],
              selected: {monthMode},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => monthMode = s.first),
            ),
          ),
          const SizedBox(height: 4),
          animatedSize(monthMode ? monthGrid() : weekStrip()),
          const SizedBox(height: 8),
          yuiCard(),
          const SizedBox(height: 16),
          Text('${weekdayName(selected)}, ${fmtDate(selected)}', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: swipe,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 240),
              child: AnimatedSwitcher(
                duration: slide,
                transitionBuilder: slideTransition,
                layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                child: dayList(selected),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
