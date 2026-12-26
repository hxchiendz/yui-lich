// Màn thêm / sửa / xóa lịch: loại, giờ (kể cả qua đêm), điền nhanh theo tiết, nhắc trước, lặp tuần, kiểm tra trùng giờ, xóa chuỗi lặp.
// Kiến thức: Lesson 5 (StatefulWidget, setState, vòng đời, Navigator.pop), Lesson 3 (async/await, null safety), Lesson 4 (Column, Row).
import 'package:material_ui/material_ui.dart';

import '../../data/app_store.dart';
import '../../data/supabase_store.dart';
import '../../models/schedule_item.dart';
import '../../services/assistant.dart';
import '../chung/ui.dart';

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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.draft != null ? 'Sửa lịch Yui đề xuất' : (editing ? 'Sửa lịch' : 'Thêm lịch'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(spacing: 8, children: [
            for (final k in ScheduleKind.values)
              ChoiceChip(label: Text(kindLabel(k)), avatar: Icon(kindIcon(k), size: 18), showCheckmark: false, selected: kind == k, onSelected: (_) => setState(() => kind = k)),
          ]),
          const SizedBox(height: 16),
          TextField(
            key: const Key('title'),
            controller: title,
            maxLength: 120,
            decoration: InputDecoration(labelText: 'Tên', border: const OutlineInputBorder(), errorText: titleError.isEmpty ? null : titleError),
            onChanged: (_) => titleError.isEmpty ? null : setState(() => titleError = ''),
          ),
          const SizedBox(height: 4),
          TextField(key: const Key('place'), controller: place, decoration: const InputDecoration(labelText: 'Phòng / địa điểm', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.event), title: const Text('Ngày'), trailing: Text(fmtDate(day)), onTap: pickDate),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.schedule),
            title: const Text('Giờ bắt đầu'),
            trailing: Text(fmtMinutes(startMin)),
            onTap: () async {
              final m = await pickTime(startMin);
              if (m != null) setState(() => startMin = m);
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.schedule_outlined),
            title: const Text('Giờ kết thúc'),
            subtitle: overnight ? Text('Kết thúc hôm sau', style: TextStyle(color: scheme.primary)) : null,
            trailing: Text(fmtMinutes(endMin)),
            onTap: () async {
              final m = await pickTime(endMin);
              if (m != null) setState(() => endMin = m);
            },
          ),
          if (kind == ScheduleKind.study || kind == ScheduleKind.exam) ...[
            Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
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
            Text('Giờ tham khảo, kiểm tra lại với lịch của trường', style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
            const SizedBox(height: 8),
          ],
          TextField(key: const Key('note'), controller: note, maxLines: 3, decoration: const InputDecoration(labelText: 'Ghi chú', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            key: const Key('remind'),
            initialValue: remind,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Nhắc trước', border: OutlineInputBorder()),
            items: [for (final m in remindChoices) DropdownMenuItem<int?>(value: m, child: Text(m == null ? 'Không' : remindLabel(m)))],
            onChanged: (v) => setState(() => remind = v),
          ),
          if (!editing) ...[
            const SizedBox(height: 12),
            Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
              const Text('Lặp hằng tuần'),
              Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(tooltip: 'Bớt một tuần', onPressed: weeks > 1 ? () => setState(() => weeks--) : null, icon: const Icon(Icons.remove_circle_outline)),
                Text(weeks == 1 ? 'Không' : '$weeks tuần', key: const Key('weeks')),
                IconButton(tooltip: 'Thêm một tuần', onPressed: weeks < 52 ? () => setState(() => weeks++) : null, icon: const Icon(Icons.add_circle_outline)),
              ]),
            ]),
          ],
          if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error, style: TextStyle(color: scheme.error))),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('save'),
            onPressed: saving ? null : save,
            child: saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Lưu'),
          ),
          if (editing) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('delete'),
              onPressed: saving ? null : remove,
              icon: Icon(Icons.delete_outline, color: scheme.error),
              label: Text('Xóa lịch', style: TextStyle(color: scheme.error)),
            ),
          ],
        ],
      ),
    );
  }
}
