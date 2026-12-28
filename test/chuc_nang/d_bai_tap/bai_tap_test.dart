// Test bài tập: model ↔ map, danh sách 2 nhóm, đánh dấu xong, form, nhắc hạn nộp, câu Yui, chấm tím và dòng 📌, 4 tab ở 360 px.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/chuc_nang/b_lich/reminders.dart';
import 'package:yui_lich/chuc_nang/b_lich/yui_says.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chuc_nang/d_bai_tap/models/task_item.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';

import '../../test_helpers.dart';

TaskItem task(String title, DateTime due, {int? remind, DateTime? doneAt, String id = ''}) =>
    TaskItem(id: id, title: title, dueAt: due, remindMinutes: remind, doneAt: doneAt);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  test('toMap/fromMap giữ đủ trường, giờ lưu UTC, không gửi id và user_id', () {
    final a = TaskItem(title: 'Đồ án', subject: 'Mobile', note: 'slide', dueAt: DateTime(2026, 12, 29, 23, 59), remindMinutes: 1440, doneAt: DateTime(2026, 12, 28, 8));
    final m = a.toMap();
    expect(m.keys, isNot(contains('id')));
    expect(m.keys, isNot(contains('user_id')));
    expect(m['due_at'], endsWith('Z'));
    final b = TaskItem.fromMap({...m, 'id': 'x'});
    expect((b.id, b.title, b.subject, b.note, b.dueAt, b.remindMinutes, b.doneAt), ('x', a.title, a.subject, a.note, a.dueAt, a.remindMinutes, a.doneAt));
  });

  test('nhắc hạn nộp chung giới hạn với lịch; bài đã xong thì không nhắc', () {
    final now = DateTime(2026, 12, 27, 10);
    final tasks = [
      task('Chưa xong', now.add(const Duration(days: 2)), remind: 1440),
      task('Xong rồi', now.add(const Duration(days: 2)), remind: 0, doneAt: now),
      task('Không nhắc', now.add(const Duration(days: 2))),
      task('Đã qua mốc', now.add(const Duration(minutes: 10)), remind: 60),
    ];
    expect(upcomingReminders([], [], now, tasks: tasks).map((r) => r.title), ['Hạn nộp: Chưa xong']);
    final many = [for (var i = 0; i < 80; i++) task('$i', now.add(Duration(days: i + 1)), remind: 0)];
    expect(upcomingReminders([], [], now, tasks: many), hasLength(maxReminders));
  });

  test('Yui nhắc bài hạn trong 3 ngày, sau luật thi', () {
    final now = DateTime(2026, 12, 27, 10); // Chủ nhật
    final tasks = [task('Lab socket', DateTime(2026, 12, 29, 23), id: '1'), task('Đồ án', DateTime(2027, 1, 9), id: '2')];
    expect(yuiSays([], now, now, tasks: tasks), 'Còn 2 bài chưa nộp, gần nhất là Lab socket hạn thứ 3 nè!');
    expect(yuiSays([], now, now, tasks: [task('Xa', DateTime(2027, 1, 9))]), 'Hôm nay bạn rảnh, nghỉ ngơi chút nha.');
    expect(yuiSays([exam('Toán', t(29, 9, 0), t(29, 11, 0))], now, now, tasks: tasks), contains('thi Toán'));
  });

  testWidgets('tab Bài tập: hạn gần trước, quá hạn chữ đỏ, bấm ô tròn thì sang Đã xong', (tester) async {
    final store = MemoryStore();
    await store.addTask(task('Sau', DateTime.now().add(const Duration(days: 2, hours: 1)))); // tính từ lúc chạy, để luôn là "còn 2 ngày"
    await store.addTask(task('Quá hạn', day(-2, 12)));
    await pumpApp(tester, store);
    await tester.tap(find.text('Bài tập'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa xong (2)'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Quá hạn')).dy, lessThan(tester.getTopLeft(find.text('Sau')).dy));
    final overdue = tester.widget<Text>(find.textContaining('quá hạn'));
    expect(overdue.style!.color, Theme.of(tester.element(find.text('Quá hạn'))).colorScheme.error);
    expect(find.textContaining('còn 2 ngày'), findsOneWidget);

    await tester.tap(find.byTooltip('Đánh dấu xong').first);
    await tester.pumpAndSettle();
    expect(find.text('Chưa xong (1)'), findsOneWidget);
    expect(find.text('Đã xong (1)'), findsOneWidget);
    expect(find.text('Quá hạn'), findsNothing); // nhóm Đã xong thu gọn
    expect((await store.loadTasks()).first.done, true);

    await tester.drag(find.text('Sau'), const Offset(300, 0)); // vuốt cũng đánh dấu xong
    await tester.pumpAndSettle();
    expect(find.text('Chưa xong (0)'), findsOneWidget);
  });

  testWidgets('thêm từ nút "+" của màn Lịch, lịch hôm đó có chấm tím và dòng Hạn nộp; sửa, xóa được', (tester) async {
    final store = MemoryStore();
    await store.addSchedules([plain('Buổi học', 0, kind: ScheduleKind.study)]);
    await pumpApp(tester, store);
    await openAddSheet(tester, 'Thêm bài tập');
    await tapKey(tester, 'taskSave');
    expect(find.text('Hãy nhập tên'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('taskTitle')), 'Nộp lab');
    await tester.tap(find.widgetWithText(ActionChip, 'Buổi học')); // gợi ý môn từ lịch học
    await tapKey(tester, 'taskSave');
    final saved = (await store.loadTasks()).single;
    expect((saved.title, saved.subject, saved.dueAt, saved.remindMinutes), ('Nộp lab', 'Buổi học', day(0, 23, 59), 1440));
    expect(find.byKey(Key('dueDot${DateTime.now().day}')), findsOneWidget);
    final line = find.text('📌 Hạn nộp: Nộp lab lúc 23:59');
    await tester.scrollUntilVisible(line, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(line);
    await tester.pumpAndSettle();
    await tapKey(tester, 'taskDelete');
    await tester.tap(find.text('Xóa').last);
    await tester.pumpAndSettle();
    expect(await store.loadTasks(), isEmpty);
  });

  testWidgets('lưu lỗi: giữ nội dung đang nhập, có Thử lại', (tester) async {
    final store = MemoryStore();
    await pumpApp(tester, store);
    await openAddSheet(tester, 'Thêm bài tập');
    await tester.enterText(find.byKey(const Key('taskTitle')), 'Giữ lại');
    store.failWith = Exception('SocketException');
    await tapKey(tester, 'taskSave');
    expect(find.text('Giữ lại'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
    store.failWith = null;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect((await store.loadTasks()).single.title, 'Giữ lại');
  });

  testWidgets('4 tab, tên rất dài, 360 px chữ x2: không tràn', (tester) async {
    final store = MemoryStore(withSample: true);
    await store.addTask(task('Một cái tên bài tập rất rất dài ' * 5, day(0, 23)));
    await pumpApp(tester, store, textScale: 2);
    for (final tab in ['Bài tập', 'Công việc', 'Cài đặt', 'Lịch']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tab);
    }
    await tester.tap(find.text('Bài tập').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Thêm bài tập'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
