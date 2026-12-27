// Tìm lịch theo tên, địa điểm, ghi chú; không phân biệt hoa thường và dấu tiếng Việt. Chạm kết quả để sửa.
// Kiến thức: Lesson 2 (List, hàm, Map), Lesson 5 (StatefulWidget, setState, Navigator.push/pop), Lesson 4 (ListView, Card, Icon).
import 'package:material_ui/material_ui.dart';

import '../../../du_lieu/app_store.dart';
import '../models/schedule_item.dart';
import 'schedule_form.dart';
import '../../../chung/theme.dart';
import '../../../chung/ui.dart';

const _vietnameseLetters = {
  'a': 'àáạảãâầấậẩẫăằắặẳẵ',
  'e': 'èéẹẻẽêềếệểễ',
  'i': 'ìíịỉĩ',
  'o': 'òóọỏõôồốộổỗơờớợởỡ',
  'u': 'ùúụủũưừứựửữ',
  'y': 'ỳýỵỷỹ',
  'd': 'đ',
};
final _foldTable = {
  for (final e in _vietnameseLetters.entries)
    for (final c in e.value.split('')) c: e.key,
};

/// Chữ thường, bỏ dấu tiếng Việt: "Toán" → "toan", "di động" → "di dong".
String foldText(String s) => s.toLowerCase().split('').map((c) => _foldTable[c] ?? c).join().replaceAll(RegExp(r'[̀-ͯ]'), '');

/// Lịch chứa đủ mọi từ trong [query] (ở tên, địa điểm hoặc ghi chú). Sắp tới xếp trước (gần nhất lên đầu), đã qua xếp sau (mới nhất lên đầu).
List<ScheduleItem> searchItems(List<ScheduleItem> items, String query, DateTime now) {
  final words = foldText(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return [];
  final hits = <ScheduleItem>[];
  for (final i in items) {
    final text = foldText('${i.title} ${i.place} ${i.note}');
    if (words.every((w) => text.contains(w))) hits.add(i);
  }
  final upcoming = [for (final i in hits) if (i.endsAt.isAfter(now)) i]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  final past = [for (final i in hits) if (!i.endsAt.isAfter(now)) i]..sort((a, b) => b.startsAt.compareTo(a.startsAt));
  return [...upcoming, ...past];
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.store, required this.items, required this.onChanged});

  final AppStore store;
  final List<ScheduleItem> items;
  final VoidCallback onChanged; // báo màn chính tải lại sau khi sửa

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final query = TextEditingController();

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> open(ScheduleItem item) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ScheduleFormScreen(store: widget.store, existing: widget.items, item: item, initialDay: dayOnly(item.startsAt))),
    );
    if (saved == true) {
      widget.onChanged();
      if (mounted) Navigator.pop(context); // danh sách cũ đã lỗi thời, về màn Lịch để thấy dữ liệu mới
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final results = searchItems(widget.items, query.text, now);
    return Scaffold(
      appBar: AppBar(title: const Text('Tìm lịch')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            key: const Key('searchField'),
            controller: query,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Tên, địa điểm hoặc ghi chú',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: query.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Xóa chữ đã gõ',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(query.clear),
                    ),
            ),
          ),
        ),
        Expanded(
          child: results.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(query.text.trim().isEmpty ? 'Gõ để tìm. Không cần gõ dấu: "toan" cũng ra "Toán".' : 'Không có lịch nào khớp.', textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant)),
                  ),
                )
              : ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [for (final i in results) resultCard(i, now)]),
        ),
      ]),
    );
  }

  Widget resultCard(ScheduleItem item, DateTime now) {
    final scheme = Theme.of(context).colorScheme;
    final bg = kindStyle(context, item.kind).tint(scheme);
    final fg = scheme.onSurface;
    final past = !item.endsAt.isAfter(now);
    return Opacity(
      opacity: past ? .6 : 1,
      child: Card(
        color: bg,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => open(item),
          child: Padding(
            padding: const EdgeInsets.all(Space.md),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              KindBadge(item.kind, size: 32),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: Sizes.cardTitle))),
                    if (past) Text('Đã qua', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: Sizes.caption)),
                  ]),
                  Text('${weekdayName(item.startsAt)}, ${fmtDate(item.startsAt)} · ${fmtTime(item.startsAt)}–${fmtTime(item.endsAt)}', style: TextStyle(color: fg, fontFeatures: tabularFigures)),
                  if (item.place.isNotEmpty) Text(item.place, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg)),
                  if (item.note.isNotEmpty) Text(item.note, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: Sizes.caption)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
