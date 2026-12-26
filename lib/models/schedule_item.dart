// Mô hình lịch: abstract class + 4 lớp con + mixin Remindable, cùng hàm tính giờ/trùng giờ/lặp tuần/chuỗi lặp.
// Kiến thức: Lesson 2 (class, enum, List, hàm), Lesson 3 (abstract, kế thừa, mixin, null safety).
import 'dart:math' show Random;

enum ScheduleKind { study, exam, shift, personal }

/// Giờ tham khảo, kiểm tra lại với lịch của trường.
/// Mỗi phần tử: [giờ bắt đầu, giờ kết thúc] theo phút trong ngày.
const periodTimes = <String, List<int>>{
  '1-3': [6 * 60 + 45, 9 * 60],
  '4-6': [9 * 60 + 20, 11 * 60 + 35],
  '7-9': [12 * 60 + 30, 14 * 60 + 45],
  '7-11': [12 * 60 + 30, 16 * 60 + 35],
  '10-12': [15 * 60 + 5, 17 * 60 + 20],
};

/// Các mốc "nhắc trước" (phút). null = không nhắc, 0 = đúng giờ.
const remindChoices = <int?>[null, 0, 5, 15, 30, 60];

/// Mixin: bất cứ thứ gì có giờ bắt đầu và số phút nhắc trước đều tính được giờ nhắc.
mixin Remindable {
  DateTime get startsAt;
  int? get remindMinutes;

  DateTime? get remindAt => remindMinutes == null
      ? null
      : startsAt.subtract(Duration(minutes: remindMinutes!));
}

abstract class ScheduleItem with Remindable {
  const ScheduleItem({
    this.id = '',
    required this.title,
    this.place = '',
    this.note = '',
    required this.startsAt,
    required this.endsAt,
    this.remindMinutes,
    this.seriesId,
  });

  final String id; // rỗng = chưa lưu
  final String title, place, note;
  @override
  final DateTime startsAt;
  final DateTime endsAt;
  @override
  final int? remindMinutes;

  /// Các lịch tạo cùng lúc bằng "lặp hằng tuần" (từ 2 tuần) có chung seriesId. null = lịch lẻ.
  final String? seriesId;

  ScheduleKind get kind;

  /// Tạo đúng lớp con theo loại.
  factory ScheduleItem.create(
    ScheduleKind kind, {
    String id = '',
    required String title,
    String place = '',
    String note = '',
    required DateTime startsAt,
    required DateTime endsAt,
    int? remindMinutes,
    String? seriesId,
  }) {
    switch (kind) {
      case ScheduleKind.study:
        return StudyEvent(id: id, title: title, place: place, note: note, startsAt: startsAt, endsAt: endsAt, remindMinutes: remindMinutes, seriesId: seriesId);
      case ScheduleKind.exam:
        return ExamEvent(id: id, title: title, place: place, note: note, startsAt: startsAt, endsAt: endsAt, remindMinutes: remindMinutes, seriesId: seriesId);
      case ScheduleKind.shift:
        return WorkShift(id: id, title: title, place: place, note: note, startsAt: startsAt, endsAt: endsAt, remindMinutes: remindMinutes, seriesId: seriesId);
      case ScheduleKind.personal:
        return PersonalEvent(id: id, title: title, place: place, note: note, startsAt: startsAt, endsAt: endsAt, remindMinutes: remindMinutes, seriesId: seriesId);
    }
  }

  /// Đọc từ map của Supabase: giờ lưu UTC, hiện giờ địa phương. Dòng cũ chưa có series_id coi như lịch lẻ.
  factory ScheduleItem.fromMap(Map<String, dynamic> m) {
    return ScheduleItem.create(
      ScheduleKind.values.byName(m['kind'] as String),
      id: m['id'] as String? ?? '',
      title: m['title'] as String,
      place: m['place'] as String? ?? '',
      note: m['note'] as String? ?? '',
      startsAt: DateTime.parse(m['starts_at'] as String).toLocal(),
      endsAt: DateTime.parse(m['ends_at'] as String).toLocal(),
      remindMinutes: m['remind_minutes'] as int?,
      seriesId: m['series_id'] as String?,
    );
  }

  /// Map để ghi: không có id và user_id (database tự điền).
  Map<String, dynamic> toMap() => {
        'kind': kind.name,
        'title': title,
        'place': place,
        'note': note,
        'starts_at': startsAt.toUtc().toIso8601String(),
        'ends_at': endsAt.toUtc().toIso8601String(),
        'remind_minutes': remindMinutes,
        'series_id': seriesId,
      };

  /// Bản sao với giờ khác (dùng cho lặp tuần). Bản sao chưa có id, giữ nguyên seriesId.
  ScheduleItem withTimes(DateTime start, DateTime end, {String? id}) =>
      ScheduleItem.create(kind, id: id ?? '', title: title, place: place, note: note, startsAt: start, endsAt: end, remindMinutes: remindMinutes, seriesId: seriesId);

  /// Bản sao có id (sau khi lưu xong).
  ScheduleItem withId(String newId) => withTimes(startsAt, endsAt, id: newId);

  /// Bản sao có seriesId khác (hoặc null).
  ScheduleItem withSeries(String? newSeriesId) =>
      ScheduleItem.create(kind, id: id, title: title, place: place, note: note, startsAt: startsAt, endsAt: endsAt, remindMinutes: remindMinutes, seriesId: newSeriesId);

  bool overlaps(ScheduleItem other) =>
      startsAt.isBefore(other.endsAt) && endsAt.isAfter(other.startsAt);
}

class StudyEvent extends ScheduleItem {
  const StudyEvent({super.id, required super.title, super.place, super.note, required super.startsAt, required super.endsAt, super.remindMinutes, super.seriesId});
  @override
  ScheduleKind get kind => ScheduleKind.study;
}

class ExamEvent extends ScheduleItem {
  const ExamEvent({super.id, required super.title, super.place, super.note, required super.startsAt, required super.endsAt, super.remindMinutes, super.seriesId});
  @override
  ScheduleKind get kind => ScheduleKind.exam;
}

class WorkShift extends ScheduleItem {
  const WorkShift({super.id, required super.title, super.place, super.note, required super.startsAt, required super.endsAt, super.remindMinutes, super.seriesId});
  @override
  ScheduleKind get kind => ScheduleKind.shift;
}

class PersonalEvent extends ScheduleItem {
  const PersonalEvent({super.id, required super.title, super.place, super.note, required super.startsAt, required super.endsAt, super.remindMinutes, super.seriesId});
  @override
  ScheduleKind get kind => ScheduleKind.personal;
}

/// Giờ kết thúc từ giờ bắt đầu + số phút trong ngày của giờ kết thúc.
/// Nhỏ hơn giờ bắt đầu = sang hôm sau (ca 21:00–06:00). Bằng nhau = null (không hợp lệ).
DateTime? computeEnd(DateTime start, int endMinutes) {
  final startMinutes = start.hour * 60 + start.minute;
  if (endMinutes == startMinutes) return null;
  final nextDay = endMinutes < startMinutes ? 1 : 0;
  return DateTime(start.year, start.month, start.day + nextDay, endMinutes ~/ 60, endMinutes % 60);
}

/// UUID v4 ngẫu nhiên (đủ để làm seriesId), không cần thêm thư viện.
String newUuid() {
  final random = Random.secure();
  final b = List<int>.generate(16, (_) => random.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40; // phiên bản 4
  b[8] = (b[8] & 0x3f) | 0x80; // biến thể RFC 4122
  final h = [for (final x in b) x.toRadixString(16).padLeft(2, '0')].join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

/// Lặp hằng tuần: tuần 0 là chính nó. Cộng ngày theo lịch nên giữ nguyên giờ trên đồng hồ.
/// Từ 2 tuần trở lên thì mọi dòng dùng chung một seriesId (dùng lại cái có sẵn nếu [first] đã có).
List<ScheduleItem> weeklySeries(ScheduleItem first, int weeks) {
  final sid = weeks >= 2 ? (first.seriesId ?? newUuid()) : null; // 1 tuần = lịch lẻ
  return [
    for (var i = 0; i < weeks; i++)
      first.withSeries(sid).withTimes(
            DateTime(first.startsAt.year, first.startsAt.month, first.startsAt.day + 7 * i, first.startsAt.hour, first.startsAt.minute),
            DateTime(first.endsAt.year, first.endsAt.month, first.endsAt.day + 7 * i, first.endsAt.hour, first.endsAt.minute),
            id: i == 0 ? first.id : '',
          ),
  ];
}

/// Các mục đã có bị trùng giờ với [candidate]. Mục đang sửa (cùng id) không tự trùng với chính nó.
List<ScheduleItem> conflictsOf(List<ScheduleItem> existing, ScheduleItem candidate) => [
      for (final e in existing)
        if ((candidate.id.isEmpty || e.id != candidate.id) && e.overlaps(candidate)) e,
    ];
