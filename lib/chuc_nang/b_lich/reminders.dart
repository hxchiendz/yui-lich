// Thông báo nhắc lịch và nhắc ETA bằng flutter_local_notifications (vẫn báo khi app đã đóng).
// Kiến thức: Lesson 3 (async/await, Future, null safety), Lesson 2 (class, List, hàm).
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../chung/ui.dart' show fmtDateTime;
import 'models/schedule_item.dart';
import '../d_bai_tap/models/task_item.dart';
import '../g_cong_viec/models/work_case.dart';

/// Android giới hạn số alarm, nên chỉ đặt các mốc gần nhất.
const maxReminders = 60;

class Reminder {
  const Reminder(this.title, this.body, this.at);
  final String title, body;
  final DateTime at;
}

/// Gom nhắc lịch + nhắc hạn nộp bài chưa xong + nhắc ETA của vụ đang mở, bỏ mốc đã qua, lấy [limit] mốc gần nhất.
List<Reminder> upcomingReminders(List<ScheduleItem> items, List<WorkCase> cases, DateTime now, {int limit = maxReminders, List<TaskItem> tasks = const []}) {
  final all = <Reminder>[
    for (final i in items)
      if (i.remindAt != null && i.remindAt!.isAfter(now))
        Reminder(i.title, i.remindMinutes == 0 ? 'Bắt đầu bây giờ' : 'Bắt đầu sau ${i.remindMinutes} phút${i.place.isEmpty ? '' : ' · ${i.place}'}', i.remindAt!),
    for (final t in tasks)
      if (!t.done && t.remindAt != null && t.remindAt!.isAfter(now)) Reminder('Hạn nộp: ${t.title}', 'Nộp lúc ${fmtDateTime(t.dueAt)}', t.remindAt!),
    for (final c in cases)
      if (c.isOpen && c.etaAt != null && c.etaAt!.isAfter(now)) Reminder('ETA của ${c.driver}', 'Đến giờ ETA đã hẹn', c.etaAt!),
  ]..sort((a, b) => a.at.compareTo(b.at));
  return all.take(limit).toList();
}

class Reminders {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static Future<void> _running = Future.value();

  static Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
      // Android 13+ cần xin quyền thông báo.
      await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('Không khởi tạo được thông báo: $e');
    }
  }

  /// Hủy hết rồi đặt lại. Gọi sau mỗi lần tải dữ liệu nên sửa/xóa lịch, đóng vụ đều tự được hủy nhắc cũ.
  static Future<void> sync(List<ScheduleItem> items, List<WorkCase> cases, [List<TaskItem> tasks = const []]) {
    // Lần sau đợi lần trước xong rồi mới chạy, để hai lần không đặt chồng lên nhau (mỗi lần tự bắt lỗi nên chuỗi không đứt).
    return _running = _running.then((_) => _sync(items, cases, tasks));
  }

  static Future<void> _sync(List<ScheduleItem> items, List<WorkCase> cases, List<TaskItem> tasks) async {
    try {
      await _plugin.cancelAll();
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final canExact = await android?.canScheduleExactNotifications() ?? false;
      final mode = canExact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
      const details = NotificationDetails(
        android: AndroidNotificationDetails('reminders', 'Nhắc lịch', channelDescription: 'Nhắc lịch học, lịch thi, ca làm, hạn nộp và ETA', importance: Importance.high, priority: Priority.high),
      );
      final list = upcomingReminders(items, cases, DateTime.now(), tasks: tasks);
      for (var i = 0; i < list.length; i++) {
        final when = tz.TZDateTime.from(list[i].at, tz.UTC); // một thời điểm tuyệt đối, không phụ thuộc múi giờ
        try {
          await _plugin.zonedSchedule(i, list[i].title, list[i].body, when, details, androidScheduleMode: mode);
        } catch (_) {
          // Không được đặt giờ chính xác: lùi về inexact thay vì crash.
          await _plugin.zonedSchedule(i, list[i].title, list[i].body, when, details, androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle);
        }
      }
    } catch (e) {
      debugPrint('Không đặt được nhắc: $e');
    }
  }

  static Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('Không hủy được nhắc: $e');
    }
  }
}
