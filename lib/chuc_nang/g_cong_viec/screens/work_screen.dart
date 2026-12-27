// Tab Công việc: danh sách vụ (lọc Đang mở / Đã đóng), chấm trạng thái, nhãn Ưu tiên, tạo vụ mới.
// Kiến thức: Lesson 4 (Row, Column, Container, Text, Icon), Lesson 5 (StatefulWidget, setState, Navigator.push), Lesson 3 (async/await).
import 'package:material_ui/material_ui.dart';

import '../../../du_lieu/app_store.dart';
import '../../../du_lieu/supabase_store.dart';
import '../models/work_case.dart';
import 'case_detail_screen.dart';
import '../../../chung/theme.dart';
import '../../../chung/ui.dart';

class WorkScreen extends StatefulWidget {
  const WorkScreen({super.key, required this.store, required this.cases, required this.onChanged, this.loading = false});

  final AppStore store;
  final List<WorkCase> cases;
  final VoidCallback onChanged;
  final bool loading;

  @override
  State<WorkScreen> createState() => _WorkScreenState();
}

class _WorkScreenState extends State<WorkScreen> {
  bool showOpen = true;

  Future<void> newCase() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => NewCaseSheet(store: widget.store),
    );
    if (created == true) widget.onChanged();
  }

  Future<void> openCase(WorkCase c) async {
    // Màn chi tiết tự báo onChanged sau mỗi thay đổi.
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => CaseDetailScreen(store: widget.store, initial: c, onChanged: widget.onChanged)));
  }

  /// Đỏ: chưa xem. Vàng: đang xử lý. Xanh: đã đóng.
  Color dotColor(WorkCase c) => !c.isOpen ? Colors.green : (!c.seen ? Colors.red : Colors.amber);

  Widget caseCard(WorkCase c) {
    final scheme = Theme.of(context).colorScheme;
    final last = c.messages.isEmpty ? null : c.messages.last;
    final text = c.summary.isNotEmpty ? c.summary : (last?.body ?? '');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openCase(c),
        // Viền trái dày 4 theo trạng thái (đỏ chưa xem, vàng đang xử lý, xanh đã đóng); chấm giữ lại để không chỉ dựa vào màu viền.
        child: Container(
          key: Key('caseBorder${c.id}'),
          decoration: BoxDecoration(border: Border(left: BorderSide(color: dotColor(c), width: 4))),
          padding: const EdgeInsets.all(Space.md),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 12, height: 12, decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor(c))),
              const SizedBox(width: Space.sm),
              Expanded(child: Text(c.driver, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
              if (c.isPriority)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: scheme.errorContainer, borderRadius: BorderRadius.circular(12)),
                  child: Text('Ưu tiên', style: TextStyle(color: scheme.onErrorContainer, fontSize: 12, fontWeight: FontWeight.w500)),
                ),
            ]),
            if (text.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis)),
            const SizedBox(height: 8),
            Text(
              '${last?.source ?? ''} · ${fmtDateTime(c.createdAt)}${c.owner.isEmpty ? '' : ' · ${c.owner}'}${c.etaAt != null && c.isOpen ? ' · ETA ${fmtTime(c.etaAt!)}' : ''}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.cases.where((c) => c.isOpen == showOpen).toList();
    final openCount = widget.cases.where((c) => c.isOpen).length;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(backgroundColor: Colors.transparent, title: const Text('Công việc')),
      floatingActionButton: FloatingActionButton.extended(heroTag: 'workFab', tooltip: 'Tạo vụ mới', onPressed: newCase, icon: const Icon(Icons.add), label: const Text('Tạo vụ')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, 88),
        children: [
          if (widget.loading) const LinearProgressIndicator(),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: true, label: Text('Đang mở ($openCount)', maxLines: 1, overflow: TextOverflow.ellipsis)),
              ButtonSegment(value: false, label: Text('Đã đóng (${widget.cases.length - openCount})', maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
            selected: {showOpen},
            style: const ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(0, 48))),
            onSelectionChanged: (s) => setState(() => showOpen = s.first),
          ),
          const SizedBox(height: 8),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text(showOpen ? 'Chưa có vụ nào đang mở' : 'Chưa có vụ nào đã đóng', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))),
            ),
          for (final c in shown) caseCard(c),
        ],
      ),
    );
  }
}

/// Form tạo vụ: tên tài xế, nguồn, nội dung dán tay.
class NewCaseSheet extends StatefulWidget {
  const NewCaseSheet({super.key, required this.store});
  final AppStore store;

  @override
  State<NewCaseSheet> createState() => _NewCaseSheetState();
}

class _NewCaseSheetState extends State<NewCaseSheet> {
  final driver = TextEditingController();
  final body = TextEditingController();
  String source = caseSources.first;
  bool saving = false;
  String error = '', driverError = '', bodyError = '';

  @override
  void dispose() {
    driver.dispose();
    body.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final name = driver.text.trim(), text = body.text.trim();
    setState(() {
      driverError = name.isEmpty ? 'Hãy nhập tên tài xế' : '';
      bodyError = text.isEmpty ? 'Hãy dán nội dung tin nhắn' : '';
      error = '';
    });
    if (name.isEmpty || text.isEmpty) return;
    setState(() => saving = true);
    try {
      await widget.store.createCase(name, source, text);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      // Lỗi: giữ nguyên nội dung đang nhập, hiện nút Thử lại.
      if (mounted) {
        setState(() {
          saving = false;
          error = describeError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Tạo vụ mới', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            key: const Key('driver'),
            controller: driver,
            decoration: InputDecoration(labelText: 'Tên tài xế', border: const OutlineInputBorder(), errorText: driverError.isEmpty ? null : driverError),
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: [for (final s in caseSources) ButtonSegment(value: s, label: Text(s))],
            selected: {source},
            onSelectionChanged: (s) => setState(() => source = s.first),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('body'),
            controller: body,
            maxLines: 6,
            maxLength: maxMessageLength,
            decoration: InputDecoration(labelText: 'Nội dung tin nhắn (dán vào)', alignLabelWithHint: true, border: const OutlineInputBorder(), errorText: bodyError.isEmpty ? null : bodyError),
          ),
          if (error.isNotEmpty)
            Row(children: [
              Expanded(child: Text(error, style: TextStyle(color: scheme.error))),
              TextButton(onPressed: saving ? null : save, child: const Text('Thử lại')),
            ]),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('create'),
            onPressed: saving ? null : save,
            child: saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Tạo vụ'),
          ),
        ]),
      ),
    );
  }
}
