// Logic thuần của "chọn nhanh" ở màn Nhờ Yui: bước kế, tính ngày, tóm tắt, ghép câu gửi Yui. Không gọi AI, không đụng giao diện.
// Kiến thức: Lesson 2 (enum, List, Map, switch, hàm), Lesson 3 (null safety, record).
import '../b_lich/models/schedule_item.dart';
import '../../chung/ui.dart' show fmtDate, fmtDayMonth, fmtMinutes, kindLabel, weekdayName, weekdayNames, weekdayShort;

enum PickStep { kind, name, day, start, length, place, remind, repeat }

/// Số bước người dùng thấy (Việc gì + tên là bước 1).
int stepNumber(PickStep s) => const {PickStep.kind: 1, PickStep.name: 1, PickStep.day: 2, PickStep.start: 3, PickStep.length: 4, PickStep.place: 5, PickStep.remind: 6, PickStep.repeat: 7}[s]!;

const lengthPicks = <(String, int)>[('1 tiếng', 60), ('90 phút', 90), ('2 tiếng', 120), ('3 tiếng', 180)];
const startPicks = <(String, int)>[('7:00', 7 * 60), ('13:00', 13 * 60), ('18:00', 18 * 60), ('21:00', 21 * 60)];
const remindPicks = <(String, int?)>[('Không', null), ('Đúng giờ', 0), ('15 phút', 15), ('30 phút', 30), ('1 tiếng', 60)];
const repeatPicks = <(String, int)>[('Không', 1), ('4 tuần', 4), ('10 tuần', 10), ('15 tuần', 15)];

/// Ngày [weekday] (DateTime.monday…sunday) trong tuần của [today]; đã qua thì lấy tuần sau.
DateTime weekdayDate(DateTime today, int weekday) {
  final t = DateTime(today.year, today.month, today.day);
  final d = t.add(Duration(days: weekday - t.weekday));
  return d.isBefore(t) ? d.add(const Duration(days: 7)) : d;
}

/// Hôm nay, Mai, rồi T2…CN.
List<(String, DateTime)> dayPicks(DateTime today) {
  final t = DateTime(today.year, today.month, today.day);
  return [
    ('Hôm nay', t),
    ('Mai', t.add(const Duration(days: 1))),
    for (var w = DateTime.monday; w <= DateTime.sunday; w++) (weekdayNames[w - 1], weekdayDate(t, w)),
  ];
}

/// Tối đa [max] giá trị khác nhau, mục gần nhất trước. Bỏ giá trị rỗng.
List<String> recentValues(List<ScheduleItem> items, String Function(ScheduleItem) pick, {ScheduleKind? kind, int max = 4}) {
  final sorted = [...items.where((i) => kind == null || i.kind == kind)]..sort((a, b) => b.startsAt.compareTo(a.startsAt));
  return {for (final i in sorted) if (pick(i).trim().isNotEmpty) pick(i).trim()}.take(max).toList();
}

/// Các lựa chọn đã bấm. Bất biến: mỗi lần chọn trả về bản mới.
class QuickPick {
  const QuickPick([this._v = const {}]);
  final Map<PickStep, Object?> _v; // thứ tự thêm vào = thứ tự đã chọn

  QuickPick _set(PickStep s, Object? v) => QuickPick({..._v, s: v});

  QuickPick withKind(ScheduleKind k) => _set(PickStep.kind, k);
  QuickPick withName(String n) => n.trim().isEmpty ? this : _set(PickStep.name, n.trim());
  QuickPick withDay(DateTime d) => _set(PickStep.day, DateTime(d.year, d.month, d.day));
  QuickPick withPeriod(String key) => _set(PickStep.start, key); // chọn tiết thì có luôn giờ kết thúc
  QuickPick withStart(int minutes) => _set(PickStep.start, minutes);
  QuickPick withLength(int minutes) => _set(PickStep.length, minutes);

  /// "Tới giờ…": giờ kết thúc nhỏ hơn hoặc bằng giờ bắt đầu thì hiểu là hôm sau. Bằng nhau hoàn toàn thì bỏ qua.
  QuickPick withUntil(int endMinutes) {
    final start = startMin;
    if (start == null || endMinutes == start) return this;
    return withLength((endMinutes - start) % (24 * 60));
  }

  QuickPick withPlace(String p) => _set(PickStep.place, p.trim()); // rỗng = bỏ qua
  QuickPick withRemind(int? minutes) => _set(PickStep.remind, minutes);
  QuickPick withRepeat(int weeks) => _set(PickStep.repeat, weeks);

  /// Quay lại một bước (bỏ lựa chọn cuối).
  QuickPick back() => _v.isEmpty ? this : QuickPick({..._v}..remove(_v.keys.last));

  ScheduleKind? get kind => _v[PickStep.kind] as ScheduleKind?;
  String? get name => _v[PickStep.name] as String?;
  DateTime? get day => _v[PickStep.day] as DateTime?;
  String? get period => _v[PickStep.start] is String ? _v[PickStep.start] as String : null;
  int? get startMin => _v[PickStep.start] is String ? periodTimes[period]![0] : _v[PickStep.start] as int?;
  int? get durationMin => period != null ? periodTimes[period]![1] - periodTimes[period]![0] : _v[PickStep.length] as int?;
  String get place => (_v[PickStep.place] as String?) ?? '';
  int? get remind => _v[PickStep.remind] as int?;
  int? get weeks => _v[PickStep.repeat] as int?;
  bool get isEmpty => _v.isEmpty;

  /// Bước phải hỏi tiếp theo; null là đã đủ. Chọn tiết thì bỏ bước "kéo dài".
  PickStep? get next {
    for (final s in PickStep.values) {
      if (s == PickStep.length && period != null) continue;
      if (!_v.containsKey(s)) return s;
    }
    return null;
  }

  DateTime? get startAt => day == null || startMin == null ? null : day!.add(Duration(minutes: startMin!));
  DateTime? get endAt => startAt == null || durationMin == null ? null : startAt!.add(Duration(minutes: durationMin!));
  bool get endsNextDay => startAt != null && endAt != null && endAt!.day != startAt!.day;

  /// Câu tóm tắt, cập nhật sau mỗi lần bấm.
  String get summary {
    final parts = <String>[
      if (kind != null) '${kindLabel(kind!)}${name == null ? '' : ' $name'}',
      if (day != null) '${weekdayShort(day!)} ${fmtDayMonth(day!)}',
      if (startMin != null) fmtMinutes(startMin!) + (durationMin == null ? '' : '–${fmtMinutes((startMin! + durationMin!) % (24 * 60))}${endsNextDay ? ' (hôm sau)' : ''}'),
      if (place.isNotEmpty) place,
      if (_v.containsKey(PickStep.remind)) remind == null ? 'không nhắc' : (remind == 0 ? 'nhắc đúng giờ' : 'nhắc ${remindText(remind!)}'),
      if (weeks != null) weeks! >= 2 ? 'lặp $weeks tuần' : 'không lặp',
    ];
    return parts.join(' · ');
  }

  /// Câu tiếng Việt đầy đủ gửi cho Yui; null nếu chưa chọn đủ.
  String? get message {
    if (next != null) return null;
    final what = const {ScheduleKind.study: 'lịch học', ScheduleKind.exam: 'lịch thi', ScheduleKind.shift: 'ca làm', ScheduleKind.personal: 'lịch cá nhân'}[kind]!;
    final end = fmtMinutes((startMin! + durationMin!) % (24 * 60));
    final remindWords = remind == null ? 'không cần nhắc' : (remind == 0 ? 'nhắc đúng giờ' : 'nhắc trước ${remindText(remind!)}');
    return 'Xếp $what $name vào ${weekdayName(day!)}, ngày ${fmtDate(day!)}, từ ${fmtMinutes(startMin!)} tới $end${endsNextDay ? ' ngày hôm sau' : ''}'
        '${place.isEmpty ? '' : ', ở $place'}, $remindWords, ${weeks! >= 2 ? 'lặp hằng tuần trong $weeks tuần' : 'không lặp'}.';
  }
}

String remindText(int m) => m == 60 ? '1 tiếng' : '$m phút';

/// Yui hỏi lại thì hiện nút của bước nào: bước đầu tiên chưa chọn; đã chọn đủ thì đoán theo câu hỏi; không đoán được thì bước 4 (kéo dài).
PickStep stepForQuestion(String reply, QuickPick pick) {
  if (pick.next != null) return pick.next!;
  final r = reply.toLowerCase();
  const hints = {
    PickStep.name: ['tên', 'môn'],
    PickStep.day: ['ngày nào', 'thứ mấy', 'hôm nào'],
    PickStep.start: ['mấy giờ', 'bắt đầu'],
    PickStep.place: ['ở đâu', 'phòng', 'địa điểm'],
    PickStep.remind: ['nhắc'],
    PickStep.repeat: ['lặp', 'mấy tuần'],
  };
  for (final e in hints.entries) {
    if (e.value.any(r.contains)) return e.key;
  }
  return PickStep.length;
}
