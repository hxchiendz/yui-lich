// Trợ lý AI tạo lịch: abstract Assistant (bản thật gọi Edge Function ai-schedule, bản mẫu cho DEMO/test) và đổi JSON của AI thành lịch.
// Kiến thức: Lesson 3 (abstract class, kế thừa, async/await, Future, null safety), Lesson 2 (List, Map, hàm).
import 'dart:convert' show base64Encode;
import 'dart:typed_data' show Uint8List;

import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException, SupabaseClient;

import '../b_lich/models/schedule_item.dart';
import '../../chung/ui.dart' show fmtDayMonth, fmtTime;

/// Một tin trong cuộc trò chuyện. role gửi lên máy chủ chỉ là "user" hoặc "model".
class ChatMessage {
  const ChatMessage(this.fromUser, this.text, {this.image});
  final bool fromUser;
  final String text;
  final ChatImage? image; // ảnh thời khóa biểu, chỉ có ở tin của người dùng

  Map<String, dynamic> toJson() => {
        'role': fromUser ? 'user' : 'model',
        'text': text.length > 2000 ? text.substring(0, 2000) : text,
        if (image != null) 'image': {'mimeType': image!.mimeType, 'data': base64Encode(image!.bytes)},
      };
}

/// Ảnh gửi kèm cho Yui.
class ChatImage {
  const ChatImage(this.bytes);
  final Uint8List bytes;

  /// Máy chủ nhận dưới 5,6 triệu ký tự base64, tức khoảng 4,2 MB ảnh.
  static const maxBytes = 4200000;

  /// Đoán loại ảnh theo vài byte đầu (Android không phải lúc nào cũng cho biết).
  String get mimeType {
    if (bytes.length > 2 && bytes[0] == 0x89 && bytes[1] == 0x50) return 'image/png';
    if (bytes.length > 11 && String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') return 'image/webp';
    return 'image/jpeg';
  }
}

/// Một lịch do AI đề xuất (chưa lưu) cùng số tuần lặp.
class Proposal {
  const Proposal(this.item, this.weeks);

  /// Chuẩn hóa seriesId theo số tuần: từ 2 tuần thì có (giữ cái cũ), 1 tuần thì là lịch lẻ (null).
  factory Proposal.normalized(ScheduleItem item, int weeks) => Proposal(item.withSeries(weeks >= 2 ? (item.seriesId ?? newUuid()) : null), weeks);

  final ScheduleItem item;
  final int weeks;

  /// Các dòng sẽ được lưu: 1 dòng, hoặc [weeks] dòng dùng chung seriesId nếu lặp từ 2 tuần.
  List<ScheduleItem> get rows => weeklySeries(item, weeks);
}

class AssistantReply {
  const AssistantReply(this.reply, this.proposals);
  final String reply;
  final List<Proposal> proposals; // rỗng = Yui đang hỏi lại
}

/// Lỗi có câu tiếng Việt để hiện thẳng cho người dùng.
class AssistantException implements Exception {
  const AssistantException(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract class Assistant {
  Future<AssistantReply> ask(List<ChatMessage> messages, DateTime now);
}

final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final _timePattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

/// Đổi một lịch trong JSON của AI thành [Proposal]. Dữ liệu sai thì ném [FormatException].
/// `end` nhỏ hơn `start` nghĩa là sang hôm sau (dùng [computeEnd]).
Proposal proposalFromJson(Map<String, dynamic> m) {
  final date = m['date'], start = m['start'], end = m['end'];
  if (date is! String || !_datePattern.hasMatch(date) || start is! String || !_timePattern.hasMatch(start) || end is! String || !_timePattern.hasMatch(end)) {
    throw const FormatException('ngày giờ sai định dạng');
  }
  final day = DateTime.parse('${date}T00:00:00'); // không có múi giờ nên là giờ địa phương
  if (day.toIso8601String().substring(0, 10) != date) throw const FormatException('ngày không có thật'); // 2026-02-31
  int minutes(String hhmm) => int.parse(hhmm.substring(0, 2)) * 60 + int.parse(hhmm.substring(3));
  final startsAt = DateTime(day.year, day.month, day.day, minutes(start) ~/ 60, minutes(start) % 60);
  final endsAt = computeEnd(startsAt, minutes(end));
  final title = (m['title'] as String? ?? '').trim();
  if (endsAt == null || title.isEmpty) throw const FormatException('thiếu tên hoặc hai giờ bằng nhau');
  final weeks = ((m['weeks'] as num?)?.toInt() ?? 1).clamp(1, 52);
  final remind = m['remind_minutes'];
  return Proposal(
    ScheduleItem.create(
      ScheduleKind.values.byName(m['kind'] as String),
      title: title,
      place: (m['place'] as String? ?? '').trim(),
      note: (m['note'] as String? ?? '').trim(),
      startsAt: startsAt,
      endsAt: endsAt,
      remindMinutes: remind == null ? null : (remindChoices.contains(remind) ? remind as int : 15),
      seriesId: weeks >= 2 ? newUuid() : null,
    ),
    weeks,
  );
}

/// Đọc toàn bộ câu trả lời của Edge Function. Sai định dạng thì ném [AssistantException].
AssistantReply replyFromJson(Map<String, dynamic> data) {
  try {
    final items = data['items'] as List? ?? [];
    return AssistantReply(data['reply'] as String? ?? '', [for (final i in items) proposalFromJson(Map<String, dynamic>.from(i as Map))]);
  } on Object {
    throw const AssistantException('Yui trả lời chưa đúng định dạng. Bạn thử gõ lại nhé.');
  }
}

String _nowText(DateTime t) => '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}'
    'T${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Gọi Edge Function `ai-schedule` trên Supabase. Hàm này không ghi database; app tự lưu khi người dùng xác nhận.
class SupabaseAssistant implements Assistant {
  SupabaseAssistant(this.client);
  final SupabaseClient client;

  @override
  Future<AssistantReply> ask(List<ChatMessage> messages, DateTime now) async {
    // shortcut: chỉ gửi 20 tin gần nhất, nên sau khoảng 10 lượt hỏi đáp ảnh cũ không được gửi lại; chọn lại ảnh là được.
    final recent = messages.length > 20 ? messages.sublist(messages.length - 20) : messages;
    try {
      final res = await client.functions.invoke('ai-schedule', body: {'now': _nowText(now), 'messages': [for (final m in recent) m.toJson()]});
      final data = res.data;
      if (data is! Map) throw const AssistantException('Yui trả lời chưa đúng định dạng. Bạn thử gõ lại nhé.');
      return replyFromJson(Map<String, dynamic>.from(data));
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map && details['error'] is String) throw AssistantException(details['error'] as String); // câu của máy chủ, hiện thẳng
      if (e.status == 0) throw const AssistantException('Không kết nối được mạng. Hãy kiểm tra internet rồi gửi lại.');
      throw AssistantException('Yui chưa trả lời được (mã ${e.status}). Bạn thử lại sau nhé.');
    }
  }
}

/// Trả lời mẫu có sẵn cho DEMO và test, không cần mạng: lượt đầu hỏi lại, lượt sau ra lịch.
class DemoAssistant implements Assistant {
  DemoAssistant({this.delay = const Duration(milliseconds: 700)});
  final Duration delay;

  @override
  Future<AssistantReply> ask(List<ChatMessage> messages, DateTime now) async {
    await Future<void>.delayed(delay);
    if (messages.any((m) => m.image != null)) return _sampleTimetable(now);
    if (messages.where((m) => m.fromUser).length < 2 && !messages.last.text.contains(' tới ')) { // câu của chọn nhanh đã đủ ý
      return const AssistantReply('Yui cần hỏi thêm chút nhé: bạn học môn gì, vào thứ mấy, tiết nào, ở phòng nào và muốn lặp mấy tuần?', []);
    }
    var days = (DateTime.friday - now.weekday + 7) % 7; // thứ 6 gần nhất chưa qua
    if (DateTime(now.year, now.month, now.day + days, 6, 45).isBefore(now)) days += 7;
    final friday = DateTime(now.year, now.month, now.day + days);
    DateTime at(int h, int m) => DateTime(friday.year, friday.month, friday.day, h, m);
    return AssistantReply('Yui soạn xong 2 lịch rồi. Bạn xem lại rồi bấm lưu nhé!', [
      Proposal(StudyEvent(title: 'Toán', place: 'A2-301', startsAt: at(6, 45), endsAt: at(9, 0), remindMinutes: 15, seriesId: newUuid()), 10),
      Proposal(WorkShift(title: 'Ca làm tối', place: 'Quận 1', startsAt: at(21, 0), endsAt: DateTime(friday.year, friday.month, friday.day + 1, 6, 0), remindMinutes: 30), 1),
    ]);
  }
}

/// DEMO: các thẻ giống thời khóa biểu trong ảnh mẫu (tham_khao/Lich_tuan_mau.png), lặp 10 tuần từ lần gặp kế tiếp.
AssistantReply _sampleTimetable(DateTime now) {
  Proposal study(int weekday, String periods, String title, String room) {
    final time = periodTimes[periods]!;
    DateTime at(int days, int minutes) => DateTime(now.year, now.month, now.day + days, minutes ~/ 60, minutes % 60);
    var days = (weekday - now.weekday + 7) % 7;
    if (at(days, time[0]).isBefore(now)) days += 7;
    return Proposal(StudyEvent(title: title, place: room, startsAt: at(days, time[0]), endsAt: at(days, time[1]), remindMinutes: 15, seriesId: newUuid()), 10);
  }

  const mobile = 'Lập trình trên thiết bị di động', network = 'Lập trình mạng máy tính';
  return AssistantReply('Yui đọc được 6 buổi trong ảnh. Bạn xem lại rồi bấm lưu nhé!', [
    study(DateTime.monday, '1-3', mobile, 'B-06.03'),
    study(DateTime.tuesday, '7-11', 'Thực hành bảo mật thông tin nâng cao', 'B-06.01'),
    study(DateTime.thursday, '4-6', network, 'B-06.03'),
    study(DateTime.thursday, '7-11', 'Thực hành lập trình mạng máy tính', 'B-06.04'),
    study(DateTime.saturday, '1-3', mobile, 'B-06.02'),
    study(DateTime.saturday, '4-6', network, 'B-06.02'),
  ]);
}

String _describe(ScheduleItem i) => '${i.title} (${fmtTime(i.startsAt)}–${fmtTime(i.endsAt)} ${fmtDayMonth(i.startsAt)})';

/// Với mỗi đề xuất, nêu các lịch nó trùng giờ: lịch đã có, hoặc đề xuất khác của AI. Kiểm tra mọi tuần.
List<List<String>> proposalConflicts(List<Proposal> proposals, List<ScheduleItem> existing) {
  final rows = [for (final p in proposals) p.rows];
  return [
    for (var i = 0; i < proposals.length; i++)
      <String>{
        for (final row in rows[i]) ...[
          for (final e in conflictsOf(existing, row)) _describe(e),
          for (var j = 0; j < proposals.length; j++)
            if (j != i && rows[j].any((other) => other.overlaps(row))) 'lịch Yui đề xuất "${proposals[j].item.title}"',
        ],
      }.toList(),
  ];
}
