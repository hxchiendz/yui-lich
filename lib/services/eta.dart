// Đọc ETA từ tin nhắn ("ETA in 25 minutes", "ETA 18:30", "ETA 6:30 PM") và đề xuất giờ để người dùng duyệt.
// Kiến thức: Lesson 2 (class, List, hàm), Lesson 3 (null safety).

/// Một giờ ETA đề xuất. Nếu tin ghi múi giờ khác ([zone] khác null) thì [at] là null:
/// không tự đoán, để người dùng tự chọn giờ ([clock] chỉ để hiển thị lại điều tin nhắn ghi).
class EtaOption {
  const EtaOption({this.at, this.zone, this.clock = ''});
  final DateTime? at;
  final String? zone;
  final String clock;

  String get label => zone != null ? 'ETA $clock $zone' : 'ETA ${_hhmm(at!)}';
}

String _hhmm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

final _clockEta = RegExp(
  r'\bETA\b[^\n.!?]{0,50}?\b(\d{1,2}):(\d{2})\s*(AM|PM)?\s*(PT|CT|ET|UTC)?\b',
  caseSensitive: false,
);
final _relativeEta = RegExp(r'\bETA\s*(?:is|in|:)?\s*(\d{1,3})\s*(?:min(?:ute)?s?)\b', caseSensitive: false);

/// [received] là giờ nhận tin (giờ máy). Giờ đã qua trong ngày được hiểu là hôm sau.
List<EtaOption> etaOptions(String text, DateTime received) {
  final options = <EtaOption>[];
  for (final m in _clockEta.allMatches(text)) {
    var hour = int.parse(m[1]!);
    final minute = int.parse(m[2]!);
    final ampm = m[3]?.toUpperCase();
    if (minute > 59 || hour > 23) continue;
    if (ampm != null) {
      if (hour < 1 || hour > 12) continue;
      hour = hour % 12 + (ampm == 'PM' ? 12 : 0);
    }
    final zone = m[4]?.toUpperCase();
    final clock = '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
    if (zone != null) {
      options.add(EtaOption(zone: zone, clock: clock));
      continue;
    }
    var at = DateTime(received.year, received.month, received.day, hour, minute);
    final receivedMinute = DateTime(received.year, received.month, received.day, received.hour, received.minute);
    if (at.isBefore(receivedMinute)) at = DateTime(at.year, at.month, at.day + 1, hour, minute);
    options.add(EtaOption(at: at, clock: clock));
  }
  final rel = _relativeEta.firstMatch(text);
  if (rel != null) {
    final t = received.add(Duration(minutes: int.parse(rel[1]!)));
    final at = DateTime(t.year, t.month, t.day, t.hour, t.minute); // bỏ giây cho khớp giờ hiển thị
    options.add(EtaOption(at: at, clock: _hhmm(at)));
  }
  return options;
}
