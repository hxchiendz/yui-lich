// Hàm dùng chung cho giao diện: nhãn/biểu tượng/màu theo loại lịch, định dạng ngày giờ, báo lỗi.
// Kiến thức: Lesson 2 (switch, hàm), Lesson 4 (Icon, Text), Lesson 5 (SnackBar).
import 'package:material_ui/material_ui.dart';

import '../../models/schedule_item.dart';

String kindLabel(ScheduleKind k) {
  switch (k) {
    case ScheduleKind.study:
      return 'Lịch học';
    case ScheduleKind.exam:
      return 'Lịch thi';
    case ScheduleKind.shift:
      return 'Ca làm';
    case ScheduleKind.personal:
      return 'Cá nhân';
  }
}

IconData kindIcon(ScheduleKind k) {
  switch (k) {
    case ScheduleKind.study:
      return Icons.school_outlined;
    case ScheduleKind.exam:
      return Icons.edit_note;
    case ScheduleKind.shift:
      return Icons.work_outline;
    case ScheduleKind.personal:
      return Icons.person_outline;
  }
}

/// Màu nền (container) và màu chữ theo loại, lấy từ theme nên đọc rõ cả sáng và tối.
(Color, Color) kindColors(BuildContext context, ScheduleKind k) {
  final s = Theme.of(context).colorScheme;
  switch (k) {
    case ScheduleKind.study:
      return (s.primaryContainer, s.onPrimaryContainer);
    case ScheduleKind.exam:
      return (s.errorContainer, s.onErrorContainer);
    case ScheduleKind.shift:
      return (s.tertiaryContainer, s.onTertiaryContainer);
    case ScheduleKind.personal:
      return (s.secondaryContainer, s.onSecondaryContainer);
  }
}

String two(int n) => n.toString().padLeft(2, '0');
String fmtTime(DateTime t) => '${two(t.hour)}:${two(t.minute)}';
String fmtDate(DateTime t) => '${two(t.day)}/${two(t.month)}/${t.year}';
String fmtDayMonth(DateTime t) => '${two(t.day)}/${two(t.month)}';
String fmtDateTime(DateTime t) => '${fmtTime(t)} ${fmtDayMonth(t)}';
String fmtMinutes(int m) => '${two(m ~/ 60)}:${two(m % 60)}';

const weekdayNames = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
String weekdayShort(DateTime d) => weekdayNames[d.weekday - 1];

/// "Thứ 6", "Chủ nhật".
String weekdayName(DateTime d) => d.weekday == DateTime.sunday ? 'Chủ nhật' : 'Thứ ${d.weekday + 1}';

/// Cộng [months] tháng; ngày vượt quá số ngày của tháng mới thì lùi về ngày cuối tháng
/// (31/1 + 1 tháng = 28/2, không nhảy cóc sang tháng 3).
DateTime addMonths(DateTime d, int months) {
  final first = DateTime(d.year, d.month + months, 1);
  final lastDay = DateTime(first.year, first.month + 1, 0).day;
  return DateTime(first.year, first.month, d.day > lastDay ? lastDay : d.day);
}

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

String remindLabel(int? m) => m == null ? 'Không nhắc' : (m == 0 ? 'Đúng giờ' : 'Trước $m phút');

/// Báo lỗi bằng SnackBar có nút "Thử lại".
void showRetrySnack(BuildContext context, String message, VoidCallback retry) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    content: Text(message),
    duration: const Duration(seconds: 8),
    action: SnackBarAction(label: 'Thử lại', onPressed: retry),
  ));
}

void showInfoSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar() // thông báo mới thay thông báo cũ, không xếp hàng chờ
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Cách xóa một lịch thuộc chuỗi lặp.
enum SeriesDelete { one, fromHere, all }

/// Hỏi xóa lịch thuộc chuỗi: null = Hủy.
Future<SeriesDelete?> askSeriesDelete(BuildContext context, String title) {
  return showDialog<SeriesDelete>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text('Xóa "$title"'),
      children: [
        const Padding(padding: EdgeInsets.fromLTRB(24, 0, 24, 8), child: Text('Lịch này nằm trong một chuỗi lặp hằng tuần. Bạn muốn xóa thế nào?')),
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx, SeriesDelete.one), child: const Text('Chỉ lịch này')),
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx, SeriesDelete.fromHere), child: const Text('Lịch này và các tuần sau')),
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx, SeriesDelete.all), child: const Text('Cả chuỗi')),
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext context, String title, String message, {String yes = 'Đồng ý'}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
      ],
    ),
  );
  return result ?? false;
}
