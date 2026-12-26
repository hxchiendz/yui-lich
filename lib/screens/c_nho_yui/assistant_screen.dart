// Màn "Nhờ Yui": chat với trợ lý AI, xem các thẻ lịch Yui đề xuất, sửa/bỏ, rồi bấm lưu. AI không bao giờ tự lưu.
// Kiến thức: Lesson 8 (Lottie), Lesson 5 (StatefulWidget, setState, vòng đời, Navigator.push/pop), Lesson 3 (async/await, Future), Lesson 4 (Column, Row, Card, Wrap).
import 'package:material_ui/material_ui.dart';

import '../../data/app_store.dart';
import '../../data/supabase_store.dart';
import '../../models/schedule_item.dart';
import '../../services/assistant.dart';
import '../b_lich/schedule_form.dart';
import '../chung/ui.dart';
import '../a_dang_nhap/yui_face.dart';
import '../chung/theme.dart';
import '../chung/yui_lottie.dart';
import '../../services/quick_pick.dart';
import 'quick_pick_bar.dart';

const _suggestions = [
  'Học Toán thứ 6 tiết 1-3 phòng A2-301, lặp 10 tuần',
  'Thi Cơ sở dữ liệu ngày 28/12 lúc 9h20 phòng B1-205',
  'Ca làm tối mai từ 21h tới 6h sáng hôm sau',
];

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key, required this.store, required this.assistant, required this.existing});

  final AppStore store;
  final Assistant assistant;
  final List<ScheduleItem> existing; // để báo trùng giờ

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final input = TextEditingController();
  final focus = FocusNode();
  final scroll = ScrollController();
  final history = <ChatMessage>[]; // chỉ nằm trong bộ nhớ, thoát màn là mất
  List<Proposal> proposals = [];
  List<List<String>> conflicts = [];
  bool thinking = false, saving = false;
  bool saveLocked = false; // chặn bấm Lưu lần hai (kể cả lúc đang hiện hộp thoại hỏi lại)
  String error = '';
  QuickPick pick = const QuickPick(); // các nút chọn nhanh đã bấm
  PickStep? askedStep; // Yui hỏi lại thì hiện nút của bước này
  bool typingName = false; // đã bấm "Tên khác": chữ gõ vào ô nhập là tên

  @override
  void initState() {
    super.initState();
    focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    input.dispose();
    focus.dispose();
    scroll.dispose();
    super.dispose();
  }

  void refreshConflicts() => conflicts = proposalConflicts(proposals, widget.existing);

  void scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
      });

  /// Gửi một câu cho Yui. Lỗi thì giữ nguyên câu đã gõ và hiện đúng câu lỗi; không tự gửi lại.
  Future<void> send([String? preset]) async {
    if (thinking) return;
    if (preset != null) input.text = preset;
    final text = input.text.trim();
    if (text.isEmpty) return;
    if (typingName) {
      setState(() {
        pick = pick.withName(text);
        typingName = false;
        input.clear();
      });
      return;
    }
    setState(() {
      thinking = true;
      error = '';
    });
    scrollToEnd();
    try {
      final reply = await widget.assistant.ask([...history, ChatMessage(true, text)], DateTime.now());
      if (!mounted) return;
      setState(() {
        history..add(ChatMessage(true, text))..add(ChatMessage(false, reply.reply));
        proposals = [...reply.proposals];
        // Yui soạn xong thì làm lại từ đầu; Yui hỏi lại thì giữ các nút đã chọn và hiện nút bước còn thiếu.
        askedStep = proposals.isEmpty && !pick.isEmpty ? stepForQuestion(reply.reply, pick) : null;
        if (proposals.isNotEmpty) pick = const QuickPick();
        refreshConflicts();
        input.clear();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => error = e is AssistantException ? e.message : describeError(e));
    }
    if (mounted) setState(() => thinking = false);
    scrollToEnd();
  }

  Future<void> edit(int index) async {
    final p = proposals[index];
    final updated = await Navigator.push<Proposal>(
      context,
      MaterialPageRoute(builder: (_) => ScheduleFormScreen(store: widget.store, existing: widget.existing, draft: p, initialDay: dayOnly(p.item.startsAt))),
    );
    if (updated == null || !mounted) return;
    setState(() {
      proposals[index] = updated;
      refreshConflicts();
    });
  }

  void discard(int index) => setState(() {
        proposals.removeAt(index);
        refreshConflicts();
      });

  /// Lưu tất cả trong một lần ghi. Bấm hai lần không lưu hai lần.
  Future<void> saveAll() async {
    if (saveLocked || proposals.isEmpty) return;
    saveLocked = true;
    final clashing = conflicts.where((c) => c.isNotEmpty).length;
    if (clashing > 0) {
      final ok = await confirm(context, 'Trùng giờ', '$clashing lịch đang trùng giờ với lịch khác (xem cảnh báo đỏ trên thẻ). Bạn vẫn muốn lưu?', yes: 'Vẫn lưu');
      if (!ok || !mounted) {
        saveLocked = false;
        return;
      }
    }
    setState(() => saving = true);
    try {
      await widget.store.addSchedules([for (final p in proposals) ...p.rows]);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      saveLocked = false;
      setState(() => saving = false); // giữ nguyên các thẻ để thử lại
      showRetrySnack(context, describeError(e), saveAll);
    }
  }

  Offset get look {
    if (thinking) return const Offset(.7, -.6); // đang nghĩ: nhìn lên
    if (focus.hasFocus && input.text.isNotEmpty) return Offset((input.text.length / 20 - 1).clamp(-1.0, 1.0) * .6, .8); // người dùng gõ: nhìn xuống
    return Offset.zero;
  }

  Widget bubble(String text, {required bool mine}) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .85),
        decoration: BoxDecoration(color: mine ? scheme.primaryContainer : scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(16)),
        child: Text(text, style: TextStyle(color: mine ? scheme.onPrimaryContainer : scheme.onSurface)),
      ),
    );
  }

  Widget proposalCard(int index) {
    final scheme = Theme.of(context).colorScheme;
    final p = proposals[index];
    final item = p.item;
    final bg = kindStyle(context, item.kind).tint(scheme);
    final fg = scheme.onSurface;
    final clash = conflicts[index];
    return Card(
      key: Key('proposal$index'),
      color: bg,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            KindBadge(item.kind, size: 28),
            const SizedBox(width: Space.sm),
            Expanded(child: Text('${kindLabel(item.kind)}: ${item.title}', maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 4),
          Text('${weekdayName(item.startsAt)}, ${fmtDate(item.startsAt)}', style: TextStyle(color: fg)),
          Text('${fmtTime(item.startsAt)}–${fmtTime(item.endsAt)}${sameDay(item.startsAt, item.endsAt) ? '' : ' · kết thúc hôm sau'}', style: TextStyle(color: fg)),
          if (item.place.isNotEmpty) Text(item.place, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg)),
          Text('${remindLabel(item.remindMinutes)}${p.weeks >= 2 ? ' · lặp ${p.weeks} tuần' : ''}', style: TextStyle(color: fg, fontSize: 12)),
          if (clash.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Trùng giờ với: ${clash.take(3).join('; ')}${clash.length > 3 ? '…' : ''}', style: TextStyle(color: scheme.error, fontWeight: FontWeight.w500)),
            ),
          Wrap(children: [
            TextButton(onPressed: saving ? null : () => edit(index), child: const Text('Sửa')),
            TextButton(onPressed: saving ? null : () => discard(index), child: const Text('Bỏ')),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Nhờ Yui')),
      body: LayoutBuilder(builder: (context, box) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Row(children: [
            YuiFace(size: 64, look: look),
            const SizedBox(width: 12),
            Expanded(child: Text(thinking ? 'Yui đang nghĩ…' : 'Kể cho Yui nghe bạn muốn xếp lịch gì nhé.', style: TextStyle(color: scheme.onSurfaceVariant))),
            if (thinking) const YuiLottie('dang_nghi', width: 48, height: 32),
          ]),
        ),
        Expanded(
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              if (history.isEmpty && !thinking)
                for (final s in _suggestions)
                  Card(
                    child: InkWell(
                      onTap: () => send(s),
                      child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [Expanded(child: Text(s)), const Icon(Icons.north_east, size: 16)])),
                    ),
                  ),
              for (final m in history) bubble(m.text, mine: m.fromUser),
              if (error.isNotEmpty)
                Card(color: scheme.errorContainer, child: Padding(padding: const EdgeInsets.all(12), child: Text(error, key: const Key('assistantError'), style: TextStyle(color: scheme.onErrorContainer)))),
              for (var i = 0; i < proposals.length; i++) proposalCard(i),
              if (proposals.isNotEmpty)
                FilledButton(
                  key: const Key('saveAll'),
                  onPressed: saving ? null : saveAll,
                  child: saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text('Lưu ${proposals.length} lịch'),
                ),
            ],
          ),
        ),
        // Phần dưới chiếm tối đa 60% chiều cao: ô nhập luôn thấy được, thanh chọn nhanh tự cuộn khi bàn phím hoặc chữ lớn làm hết chỗ.
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: box.maxHeight * .6),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (proposals.isEmpty) // có thẻ lịch rồi thì nhường chỗ cho thẻ và nút Lưu
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: QuickPickBar(
                    pick: pick,
                    step: askedStep ?? pick.next,
                    existing: widget.existing,
                    today: DateTime.now(),
                    enabled: !thinking && !saving,
                    typingName: typingName,
                    onChanged: (p) => setState(() {
                      pick = p;
                      askedStep = null;
                      typingName = false;
                    }),
                    onOtherName: () {
                      setState(() => typingName = true);
                      focus.requestFocus();
                    },
                    onSend: () {
                      final m = pick.message;
                      if (m != null) send(m);
                    },
                  ),
                ),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Expanded(
                      child: TextField(
                        key: const Key('assistantInput'),
                        controller: input,
                        focusNode: focus,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 2000,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(hintText: 'Hoặc gõ tự do…', border: OutlineInputBorder(), counterText: ''),
                      ),
                    ),
                    IconButton.filled(key: const Key('send'), tooltip: 'Gửi', onPressed: thinking ? null : () => send(), icon: const Icon(Icons.send)),
                  ]),
                  const SizedBox(height: 4),
                  Text('Nội dung bạn gõ được gửi tới Google Gemini để xử lý. Đừng ghi thông tin riêng tư.', style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
                ]),
              ),
            ),
          ]),
        ),
      ])),
    );
  }
}
