// Test logic: chuỗi lặp (seriesId), xóa chuỗi trong MemoryStore, đổi tháng.
import 'package:flutter_test/flutter_test.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';
import 'package:yui_lich/chuc_nang/b_lich/models/schedule_item.dart';
import 'package:yui_lich/chung/ui.dart';

import '../../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  group('chuỗi lặp (seriesId)', () {
    final first = study('Học', t(21, 7, 0), t(21, 9, 0));

    test('từ 2 tuần thì mọi dòng chung một seriesId dạng UUID v4', () {
      final rows = weeklySeries(first, 4);
      final id = rows.first.seriesId!;
      expect(rows.every((r) => r.seriesId == id), isTrue);
      expect(id, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
      expect(weeklySeries(first, 4).first.seriesId, isNot(id)); // mỗi lần tạo chuỗi mới là một id mới
    });

    test('1 tuần là lịch lẻ (seriesId null), kể cả khi lịch gốc từng có seriesId', () {
      expect(weeklySeries(first, 1).single.seriesId, isNull);
      expect(weeklySeries(first.withSeries('abc'), 1).single.seriesId, isNull);
    });

    test('seriesId đi qua toMap / fromMap / withTimes / withId; dòng cũ không có thì là lịch lẻ', () {
      final item = first.withSeries('11111111-1111-4111-8111-111111111111').withId('x');
      expect(item.toMap()['series_id'], '11111111-1111-4111-8111-111111111111');
      final back = ScheduleItem.fromMap({...item.toMap(), 'id': 'x'});
      expect(back.seriesId, item.seriesId);
      expect(item.withTimes(t(22, 7, 0), t(22, 9, 0)).seriesId, item.seriesId);
      expect(item.withId('y').seriesId, item.seriesId);
      final old = {...item.toMap()}..remove('series_id');
      expect(ScheduleItem.fromMap(old).seriesId, isNull);
    });
  });

  group('xóa chuỗi (MemoryStore)', () {
    Future<(MemoryStore, List<ScheduleItem>)> seeded() async {
      final store = MemoryStore();
      await store.addSchedules(weeklySeries(study('Học', t(7, 7, 0), t(7, 9, 0)), 4)); // 7, 14, 21, 28/12
      await store.addSchedules([study('Lẻ', t(8, 7, 0), t(8, 9, 0))]);
      return (store, await store.loadSchedules());
    }

    test('cả chuỗi', () async {
      final (store, all) = await seeded();
      await store.deleteSeries(all.firstWhere((i) => i.seriesId != null).seriesId!);
      expect((await store.loadSchedules()).map((i) => i.title), ['Lẻ']);
    });

    test('từ lịch này trở đi: giữ các tuần trước', () async {
      final (store, all) = await seeded();
      final third = all.where((i) => i.seriesId != null).toList()[2];
      await store.deleteSeries(third.seriesId!, from: third.startsAt);
      final left = await store.loadSchedules();
      expect(left.where((i) => i.seriesId != null).map((i) => i.startsAt.day), [7, 14]);
      expect(left.any((i) => i.title == 'Lẻ'), isTrue);
    });

    test('chỉ lịch này: deleteSchedule không đụng lịch khác trong chuỗi', () async {
      final (store, all) = await seeded();
      await store.deleteSchedule(all.where((i) => i.seriesId != null).toList()[1].id);
      expect((await store.loadSchedules()).where((i) => i.seriesId != null).length, 3);
    });
  });

  group('đổi tháng', () {
    test('từ ngày 31 không nhảy cóc tháng', () {
      expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
      expect(addMonths(DateTime(2028, 1, 31), 1), DateTime(2028, 2, 29)); // năm nhuận
      expect(addMonths(DateTime(2026, 3, 31), -1), DateTime(2026, 2, 28));
      expect(addMonths(DateTime(2026, 12, 31), 2), DateTime(2027, 2, 28));
      expect(addMonths(DateTime(2026, 12, 15), 1), DateTime(2027, 1, 15));
      expect(addMonths(DateTime(2026, 1, 31), 11), DateTime(2026, 12, 31));
    });
  });
}
