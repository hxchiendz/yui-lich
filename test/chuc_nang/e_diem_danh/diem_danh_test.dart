// Test điểm danh: tính giống hàm SQL, nút trong form (bấm lại thì bỏ), nhãn trên trục thời gian, màn Chuyên cần, Yui nhắc.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chuc_nang/b_lich/yui_says.dart';
import 'package:yui_lich/chuc_nang/e_diem_danh/models/attendance.dart';
import 'package:yui_lich/chuc_nang/e_diem_danh/screens/attendance_screen.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  test('tổng hợp: chỉ buổi học đã qua, gom theo môn, tỉ lệ làm tròn 1 chữ số', () {
    final now = t(27, 12, 0);
    final items = [
      for (var i = 1; i <= 6; i++) study('Toán', t(i, 7, 0), t(i, 9, 0), id: 'm$i'),
      study('Toán', t(30, 7, 0), t(30, 9, 0), id: 'future'),
      exam('Thi', t(1, 7, 0), t(1, 9, 0)),
    ];
    final s = summarizeAttendance(items, {'m1': AttendanceStatus.absent, 'm2': AttendanceStatus.late, 'm3': AttendanceStatus.present, 'future': AttendanceStatus.absent}, now).single;
    expect((s.title, s.total, s.present, s.late, s.absent, s.unmarked, s.absentRate), ('Toán', 6, 1, 1, 1, 3, 16.7));
    expect(fmtRate(s.absentRate), '16,7%');
    expect(fmtRate(20), '20%');
  });

  test('Yui nhắc môn vắng từ 15%, sau luật thi', () {
    final now = DateTime(2026, 12, 27, 10);
    const risky = SubjectAttendance(title: 'Toán', total: 5, absent: 1);
    expect(yuiSays([], now, now, attendance: [risky]), 'Môn Toán vắng 20% rồi, coi chừng cấm thi nha!');
    expect(yuiSays([], now, now, attendance: const [SubjectAttendance(title: 'Toán', total: 10, absent: 1)]), 'Hôm nay bạn rảnh, nghỉ ngơi chút nha.');
    expect(yuiSays([exam('Lý', t(29, 9, 0), t(29, 11, 0))], now, now, attendance: [risky]), contains('thi Lý'));
  });

  testWidgets('chạm lịch học đã bắt đầu: điểm danh, nhãn trên trục; bấm lại thì bỏ', (tester) async {
    final store = MemoryStore();
    final start = DateTime.now().subtract(const Duration(minutes: 1));
    await store.addSchedules([study('Đang học', start, start.add(const Duration(hours: 2)))]);
    await pumpApp(tester, store);
    Future<void> open() async {
      await tapDayItem(tester, 'Đang học');
    }

    await open();
    await tapKey(tester, 'mark_absent');
    expect((await store.loadAttendance()).values.single, AttendanceStatus.absent);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Lịch học · Vắng'), findsOneWidget);

    await open();
    expect(tester.widget<ChoiceChip>(find.byKey(const Key('mark_absent'))).selected, true);
    await tapKey(tester, 'mark_absent');
    expect(await store.loadAttendance(), isEmpty);
  });

  testWidgets('lịch chưa bắt đầu hoặc không phải lịch học thì không có nút điểm danh', (tester) async {
    final store = MemoryStore();
    await store.addSchedules([plain('Ngày mai học', 1, kind: ScheduleKind.study)]);
    await pumpApp(tester, store);
    await tester.tap(find.byTooltip('Tuần sau'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tìm kiếm'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('searchField')), 'ngay mai');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ngày mai học'));
    await tester.pumpAndSettle();
    expect(find.text('Sửa lịch'), findsOneWidget);
    expect(find.byKey(const Key('mark_present')), findsNothing);
  });

  testWidgets('màn Chuyên cần từ Cài đặt, 360 px chữ x2 không tràn', (tester) async {
    final store = MemoryStore(withSample: true);
    await pumpApp(tester, store, textScale: 2);
    await tester.tap(find.text('Cài đặt').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Chuyên cần'), 200, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(find.text('Chuyên cần')); // hẳn vào màn hình, không nằm sát mép
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chuyên cần'));
    await tester.pumpAndSettle();
    expect(find.text('Vắng 1/5 (20%)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
