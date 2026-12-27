// Chi tiết vụ: danh sách tin, thêm tin, sửa tóm tắt/người phụ trách, nộp report, đóng/mở lại/xóa, duyệt ETA.
// Kiến thức: Lesson 5 (StatefulWidget, setState, initState/dispose, Navigator.pop), Lesson 3 (async/await, null safety), Lesson 4 (Column, Wrap).
import 'package:material_ui/material_ui.dart';

import '../../../du_lieu/app_store.dart';
import '../../../du_lieu/supabase_store.dart';
import '../models/work_case.dart';
import '../eta.dart';
import '../../../chung/ui.dart';

class CaseDetailScreen extends StatefulWidget {
  const CaseDetailScreen({super.key, required this.store, required this.initial, required this.onChanged});

  final AppStore store;
  final WorkCase initial;
  final VoidCallback onChanged;

  @override
  State<CaseDetailScreen> createState() => _CaseDetailScreenState();
}

class _CaseDetailScreenState extends State<CaseDetailScreen> {
  late WorkCase c = widget.initial;
  late final summary = TextEditingController(text: c.summary);
  late final owner = TextEditingController(text: c.owner);
  final newMessage = TextEditingController();
  String messageSource = caseSources.first;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    if (!c.seen) markSeen();
  }

  @override
  void dispose() {
    summary.dispose();
    owner.dispose();
    newMessage.dispose();
    super.dispose();
  }

  /// Mở vụ lần đầu thì đổi chấm đỏ thành vàng. Lỗi thì bỏ qua, lần mở sau thử lại.
  Future<void> markSeen() async {
    try {
      final next = c.copyWith(seen: true);
      await widget.store.updateCase(next);
      if (!mounted) return;
      setState(() => c = next);
      widget.onChanged(); // để chấm ở danh sách đổi màu theo
    } catch (_) {}
  }

  /// Chạy một thao tác ghi: có trạng thái đang tải, lỗi thì báo tiếng Việt kèm Thử lại.
  Future<void> act(Future<void> Function() job) async {
    setState(() => busy = true);
    try {
      await job();
      if (!mounted) return;
      widget.onChanged();
    } catch (e) {
      if (!mounted) return;
      showRetrySnack(context, describeError(e), () => act(job));
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> update(WorkCase next) => act(() async {
        await widget.store.updateCase(next);
        if (mounted) setState(() => c = next);
      });

  Future<void> saveInfo() => update(c.copyWith(summary: summary.text.trim(), owner: owner.text.trim()));

  /// Ghi giờ nộp lần đầu; bấm lại không ghi đè.
  Future<void> submitReport() async {
    if (c.submittedAt != null) return;
    await update(c.copyWith(submittedAt: DateTime.now()));
  }

  Future<void> close() => update(c.copyWith(closedAt: DateTime.now(), clearEta: true)); // đóng vụ thì xóa ETA
  Future<void> reopen() => update(c.copyWith(clearClosed: true));

  Future<void> addMessage() async {
    final text = newMessage.text.trim();
    if (text.isEmpty) return;
    await act(() async {
      final m = await widget.store.addMessage(c.id, messageSource, text);
      if (!mounted) return;
      setState(() {
        c = c.copyWith(messages: [...c.messages, m]);
        newMessage.clear();
      });
    });
  }

  Future<void> remove() async {
    final ok = await confirm(context, 'Xóa vụ', 'Xóa vụ của ${c.driver} cùng mọi tin nhắn? Không hoàn tác được.', yes: 'Xóa');
    if (!ok || !mounted) return;
    await act(() async {
      await widget.store.deleteCase(c.id);
      if (mounted) Navigator.pop(context);
    });
  }

  /// Người dùng duyệt giờ ETA trước khi đặt nhắc.
  Future<void> chooseEta(EtaOption option) async {
    DateTime? at = option.at;
    if (at != null) {
      final ok = await confirm(context, 'Đặt nhắc ETA', 'Nhắc lúc ${fmtDateTime(at)}?', yes: 'Đặt nhắc');
      if (!ok) return;
    } else {
      // Tin ghi múi giờ khác: không tự đoán, để người dùng chọn giờ theo máy mình.
      final t = await showTimePicker(
        context: context,
        helpText: 'Tin ghi ${option.clock} ${option.zone}. Chọn giờ theo máy bạn',
        initialTime: TimeOfDay.now(),
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
      );
      if (t == null) return;
      final now = DateTime.now();
      at = DateTime(now.year, now.month, now.day, t.hour, t.minute);
      if (!at.isAfter(now)) at = DateTime(now.year, now.month, now.day + 1, t.hour, t.minute);
    }
    if (!mounted) return;
    await update(c.copyWith(etaAt: at));
  }

  Widget messageTile(CaseMessage m) {
    final scheme = Theme.of(context).colorScheme;
    // Chỉ đề xuất giờ còn ở tương lai (tin cũ thì giờ ETA đã qua, nhắc sẽ không bao giờ kêu).
    final now = DateTime.now();
    final options = c.isOpen ? [for (final o in etaOptions(m.body, m.receivedAt)) if (o.at == null || o.at!.isAfter(now)) o] : <EtaOption>[];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${m.source} · ${fmtDateTime(m.receivedAt)}', style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          SelectableText(m.body),
          if (options.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(spacing: 8, runSpacing: 4, children: [
                for (final o in options) ActionChip(avatar: const Icon(Icons.alarm_add, size: 18), label: Text('${o.label} · đặt nhắc'), onPressed: busy ? null : () => chooseEta(o)),
              ]),
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(c.driver, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [IconButton(tooltip: 'Xóa vụ', onPressed: busy ? null : remove, icon: const Icon(Icons.delete_outline))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (busy) const LinearProgressIndicator(),
          Wrap(spacing: 8, runSpacing: 4, children: [
            Chip(label: Text(c.isOpen ? 'Đang mở' : 'Đã đóng')),
            if (c.isPriority) Chip(label: Text('Ưu tiên', style: TextStyle(color: scheme.onErrorContainer)), backgroundColor: scheme.errorContainer),
            if (c.submittedAt != null) Chip(avatar: const Icon(Icons.check, size: 18), label: Text('Đã nộp report ${fmtDateTime(c.submittedAt!)}')),
          ]),
          const SizedBox(height: 12),
          TextField(key: const Key('summary'), controller: summary, maxLines: 2, decoration: const InputDecoration(labelText: 'Tóm tắt', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          TextField(key: const Key('owner'), controller: owner, decoration: const InputDecoration(labelText: 'Người phụ trách', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerRight, child: FilledButton.tonal(key: const Key('saveInfo'), onPressed: busy ? null : saveInfo, child: const Text('Lưu thông tin'))),
          if (c.etaAt != null && c.isOpen)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.alarm),
              title: Text('Nhắc ETA lúc ${fmtDateTime(c.etaAt!)}'),
              trailing: IconButton(tooltip: 'Xóa ETA', onPressed: busy ? null : () => update(c.copyWith(clearEta: true)), icon: const Icon(Icons.close)),
            ),
          const SizedBox(height: 8),
          // Nộp report và đóng vụ là hai việc độc lập.
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(
              key: const Key('report'),
              onPressed: busy || c.submittedAt != null ? null : submitReport,
              icon: const Icon(Icons.assignment_turned_in_outlined),
              label: Text(c.submittedAt == null ? 'Nộp report' : 'Đã nộp report'),
            ),
            if (c.isOpen)
              FilledButton.icon(key: const Key('close'), onPressed: busy ? null : close, icon: const Icon(Icons.check_circle_outline), label: const Text('Đóng vụ'))
            else
              FilledButton.icon(key: const Key('reopen'), onPressed: busy ? null : reopen, icon: const Icon(Icons.replay), label: const Text('Mở lại')),
          ]),
          const SizedBox(height: 16),
          Text('Tin nhắn (${c.messages.length})', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          for (final m in c.messages) messageTile(m),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: [for (final s in caseSources) ButtonSegment(value: s, label: Text(s))],
            selected: {messageSource},
            onSelectionChanged: (s) => setState(() => messageSource = s.first),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('newMessage'),
            controller: newMessage,
            maxLines: 3,
            maxLength: maxMessageLength,
            decoration: const InputDecoration(labelText: 'Thêm tin (dán vào)', alignLabelWithHint: true, border: OutlineInputBorder()),
          ),
          Align(alignment: Alignment.centerRight, child: FilledButton(key: const Key('addMessage'), onPressed: busy ? null : addMessage, child: const Text('Thêm tin'))),
        ],
      ),
    );
  }
}
