// Màn thêm / sửa / xóa lịch: loại, giờ (kể cả qua đêm), điền nhanh theo tiết, nhắc trước, lặp tuần, kiểm tra trùng giờ, xóa chuỗi lặp.
// Kiến thức: Lesson 5 (StatefulWidget, setState, vòng đời, Navigator.pop), Lesson 3 (async/await, null safety), Lesson 4 (Column, Row).
import 'package:material_ui/material_ui.dart';

import '../../../du_lieu/app_store.dart';
import '../../../du_lieu/supabase_store.dart';
import '../models/schedule_item.dart';
import '../../c_nho_yui/assistant.dart';
import '../../e_diem_danh/screens/attendance_buttons.dart';
import '../../../chung/theme.dart';
import '../../../chung/ui.dart';

class ScheduleFormScreen extends StatefulWidget {
  const ScheduleFormScreen({super.key, required this.store, required this.existing, this.item, required this.initialDay, this.draft});

  final AppStore store;
  final List<ScheduleItem> existing; // để kiểm tra trùng giờ
  final ScheduleItem? item; // null = thêm mới
  final DateTime initialDay;

  /// Lịch do AI đề xuất: form điền sẵn, bấm lưu thì trả về [Proposal] đã sửa (không ghi database).
  final Proposal? draft;

  @override
  State<ScheduleFormScreen> createState() => _ScheduleFormScreenState();
}

class _ScheduleFormScreenState extends State<ScheduleFormScreen> {
  late final ScheduleItem? source = widget.item ?? widget.draft?.item; // dữ liệu điền sẵn
  late ScheduleKind kind = source?.kind ?? ScheduleKind.study;
  late final title = TextEditingController(text: source?.title ?? '');
  late final place = TextEditingController(text: source?.place ?? '');
  late final note = TextEditingController(text: source?.note ?? '');
  late DateTime day = dayOnly(source?.startsAt ?? widget.initialDay);
  late int startMin = source == null ? 8 * 60 : source!.startsAt.hour * 60 + source!.startsAt.minute;
  late int endMin = source == null ? 9 * 60 : source!.endsAt.hour * 60 + source!.endsAt.minute;
  late int? remind = source == null ? 15 : source!.remindMinutes;
  late int weeks = widget.draft?.weeks ?? 1;
  bool saving = false;
  String titleError = '', error = '';

  bool get editing => widget.item != null;
  bool get overnight => endMin < startMin;

  @override
  void dispose() {
    title.dispose();
    place.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final d = await showDatePicker(context: context, initialDate: day, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (d != null) setState(() => day = dayOnly(d));
  }

  Future<int?> pickTime(int minutes) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    return t == null ? null : t.hour * 60 + t.minute;
  }

  /// Chạy một thao tác ghi. Lỗi thì giữ nguyên nội dung đang nhập và báo kèm nút Thử lại.
  Future<void> run(Future<void> Function() job) async {
    setState(() {
      saving = true;
      error = '';
    });
    try {
      await job();
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        saving = false;
        error = describeError(e);
      });
      showRetrySnack(context, error, () => run(job));
    }
  }

  String describe(ScheduleItem i) => '${i.title} (${fmtTime(i.startsAt)}–${fmtTime(i.endsAt)} ${fmtDayMonth(i.startsAt)})';

  Future<void> save() async {
    final name = title.text.trim();
    if (name.isEmpty) {
      setState(() => titleError = 'Hãy nhập tên');
      return;
    }
    final start = DateTime(day.year, day.month, day.day, startMin ~/ 60, startMin % 60);
    final end = computeEnd(start, endMin);
    if (end == null) {
      setState(() => error = 'Giờ bắt đầu và giờ kết thúc không được bằng nhau.');
      return;
    }
    final first = ScheduleItem.create(kind,
        id: widget.item?.id ?? '',
        title: name,
        place: place.text.trim(),
        note: note.text.trim(),
        startsAt: start,
        endsAt: end,
        remindMinutes: remind,
        seriesId: widget.item?.seriesId); // sửa một lịch trong chuỗi chỉ đổi đúng lịch đó, vẫn giữ seriesId
    if (widget.draft != null) {
      Navigator.pop(context, Proposal.normalized(first, weeks)); // lịch AI: trả về cho màn trợ lý, chưa ghi gì
      return;
    }
    final series = editing ? [first] : weeklySeries(first, weeks);
    // Kiểm tra mọi tuần; Set để một mục bị trùng nhiều tuần chỉ nêu một lần.
    final clashes = <ScheduleItem>{for (final s in series) ...conflictsOf(widget.existing, s)}.toList();
    if (clashes.isNotEmpty) {
      final shown = clashes.take(5).map(describe).join('\n');
      final more = clashes.length > 5 ? '\n… và ${clashes.length - 5} mục khác' : '';
      final ok = await confirm(context, 'Trùng giờ', 'Trùng với:\n$shown$more\n\nBạn vẫn muốn lưu?', yes: 'Vẫn lưu');
      if (!ok || !mounted) return;
    }
    await run(() => editing ? widget.store.updateSchedule(first) : widget.store.addSchedules(series));
  }

  Future<void> remove() async {
    final item = widget.item!;
    if (item.seriesId == null) {
      final ok = await confirm(context, 'Xóa lịch', 'Xóa "${item.title}"? Không hoàn tác được.', yes: 'Xóa');
      if (!ok || !mounted) return;
      await run(() => widget.store.deleteSchedule(item.id));
      return;
    }
    // Lịch thuộc chuỗi lặp: hỏi xóa một, từ đây trở đi, hay cả chuỗi.
    final choice = await askSeriesDelete(context, item.title);
    if (choice == null || !mounted) return;
    switch (choice) {
      case SeriesDelete.one:
        await run(() => widget.store.deleteSchedule(item.id));
      case SeriesDelete.fromHere:
        await run(() => widget.store.deleteSeries(item.seriesId!, from: item.startsAt));
      case SeriesDelete.all:
        await run(() => widget.store.deleteSeries(item.seriesId!));
    }
  }

  /// Thẻ chọn loại: vòng tròn màu + icon riêng của loại; thẻ đang chọn có viền màu loại.
  Widget kindCard(ScheduleKind k, double width) {
    final scheme = Theme.of(context).colorScheme;
    final style = kindStyle(context, k);
    final selected = kind == k;
    return SizedBox(
      width: width,
      child: Semantics(
        button: true,
        selected: selected,
        label: kindLabel(k),
        child: ExcludeSemantics(
          child: Material(
            color: selected ? style.tint(scheme) : scheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card), side: BorderSide(color: selected ? style.accent : scheme.outlineVariant, width: selected ? 2 : 1)),
            child: InkWell(
              customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card)),
              onTap: () => setState(() => kind = k),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.md, horizontal: Space.xs),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  KindBadge(k, size: 36),
                  const SizedBox(height: Space.sm),
                  Text(kindLabel(k), textAlign: TextAlign.center, style: TextStyle(fontSize: Sizes.body, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: scheme.onSurface)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Khối có tiêu đề nhỏ phía trên.
  Widget section(String title, List<Widget> children) {
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(Space.xs, Space.lg, 0, Space.sm), child: Text(title, style: TextStyle(fontSize: Sizes.caption, fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant))),
      Card(child: Padding(padding: const EdgeInsets.all(Space.md), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children))),
    ]);
  }

  /// Một dòng giờ/ngày: icon trái, tên, giá trị và mũi tên phải. Chạm để chọn.
  Widget valueRow(IconData icon, String label, String value, VoidCallback onTap, {String? subtitle}) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: subtitle == null ? null : Text(subtitle, style: TextStyle(color: scheme.primary)),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabularFigures)),
        Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
      ]),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bigText = MediaQuery.textScalerOf(context).scale(1) > 1.2;
    return Scaffold(
      appBar: AppBar(title: Text(widget.draft != null ? 'Sửa lịch Yui đề xuất' : (editing ? 'Sửa lịch' : 'Thêm lịch'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(Space.xs, Space.sm, 0, Space.sm), child: Text('Loại', style: TextStyle(fontSize: Sizes.caption, fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant))),
          LayoutBuilder(builder: (context, box) {
            final perRow = bigText ? 2 : 4;
            final width = (box.maxWidth - Space.sm * (perRow - 1)) / perRow;
            return Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [for (final k in ScheduleKind.values) kindCard(k, width)]);
          }),
          // Chỉ lịch học đã lưu và đã bắt đầu mới điểm danh được.
          if (editing && widget.item!.kind == ScheduleKind.study && !widget.item!.startsAt.isAfter(DateTime.now()))
            section('Điểm danh', [AttendanceButtons(store: widget.store, scheduleId: widget.item!.id)]),
          section('Thông tin', [
            TextField(
              key: const Key('title'),
              controller: title,
              maxLength: 120,
              decoration: InputDecoration(labelText: 'Tên', errorText: titleError.isEmpty ? null : titleError),
              onChanged: (_) => titleError.isEmpty ? null : setState(() => titleError = ''),
            ),
            const SizedBox(height: Space.xs),
            TextField(key: const Key('place'), controller: place, decoration: const InputDecoration(labelText: 'Phòng / địa điểm')),
            const SizedBox(height: Space.md),
            TextField(key: const Key('note'), controller: note, maxLines: 3, decoration: const InputDecoration(labelText: 'Ghi chú')),
          ]),
          section('Thời gian', [
            valueRow(Icons.event, 'Ngày', fmtDate(day), pickDate),
            valueRow(Icons.schedule, 'Giờ bắt đầu', fmtMinutes(startMin), () async {
              final m = await pickTime(startMin);
              if (m != null) setState(() => startMin = m);
            }),
            valueRow(Icons.schedule_outlined, 'Giờ kết thúc', fmtMinutes(endMin), () async {
              final m = await pickTime(endMin);
              if (m != null) setState(() => endMin = m);
            }, subtitle: overnight ? 'Kết thúc hôm sau' : null),
            if (kind == ScheduleKind.study || kind == ScheduleKind.exam) ...[
              const SizedBox(height: Space.sm),
              Wrap(spacing: Space.sm, runSpacing: Space.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
                const Text('Điền nhanh:'),
                for (final e in periodTimes.entries)
                  ActionChip(
                    label: Text('Tiết ${e.key}'),
                    onPressed: () => setState(() {
                      startMin = e.value[0];
                      endMin = e.value[1];
                    }),
                  ),
              ]),
              Text('Giờ tham khảo, kiểm tra lại với lịch của trường', style: TextStyle(fontSize: Sizes.caption, color: scheme.onSurfaceVariant)),
            ],
          ]),
          section('Nhắc & lặp', [
            DropdownButtonFormField<int?>(
              key: const Key('remind'),
              initialValue: remind,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Nhắc trước'),
              items: [for (final m in remindChoices) DropdownMenuItem<int?>(value: m, child: Text(m == null ? 'Không' : remindLabel(m)))],
              onChanged: (v) => setState(() => remind = v),
            ),
            if (!editing) ...[
              const SizedBox(height: Space.md),
              Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
                const Text('Lặp hằng tuần'),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(tooltip: 'Bớt một tuần', onPressed: weeks > 1 ? () => setState(() => weeks--) : null, icon: const Icon(Icons.remove_circle_outline)),
                  Text(weeks == 1 ? 'Không' : '$weeks tuần', key: const Key('weeks'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  IconButton(tooltip: 'Thêm một tuần', onPressed: weeks < 52 ? () => setState(() => weeks++) : null, icon: const Icon(Icons.add_circle_outline)),
                ]),
              ]),
            ],
          ]),
          if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: Space.sm), child: Text(error, style: TextStyle(color: scheme.error))),
        ],
      ),
      // Nút Lưu cố định ở đáy màn, luôn thấy dù form dài.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.sm),
          child: Row(children: [
            if (editing) ...[
              OutlinedButton.icon(
                key: const Key('delete'),
                onPressed: saving ? null : remove,
                icon: Icon(Icons.delete_outline, color: scheme.error),
                label: Text('Xóa', style: TextStyle(color: scheme.error)),
              ),
              const SizedBox(width: Space.md),
            ],
            Expanded(
              child: FilledButton(
                key: const Key('save'),
                onPressed: saving ? null : save,
                child: saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Lưu'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
