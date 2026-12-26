// Kho dữ liệu trong bộ nhớ, có dữ liệu mẫu quanh ngày hôm nay. Dùng cho DEMO và test.
// Kiến thức: Lesson 3 (kế thừa/implements abstract class, async), Lesson 2 (List).
import '../models/profile.dart';
import '../models/schedule_item.dart';
import '../models/work_case.dart';
import 'app_store.dart';

class MemoryStore implements AppStore {
  MemoryStore({bool withSample = false}) {
    if (withSample) {
      _addSample();
      _profile = const Profile(fullName: 'Trần Văn Minh', studentId: '2380000000');
    }
  }

  /// Nếu đặt, mọi thao tác ghi sẽ ném lỗi này (để test lỗi mạng).
  Object? failWith;

  final _schedules = <ScheduleItem>[];
  final _cases = <WorkCase>[];
  var _settings = const UserSettings();
  var _profile = const Profile();
  var _nextId = 1;

  String _newId() => 'id${_nextId++}';
  void _check() {
    if (failWith != null) throw failWith!;
  }

  void _addSample() {
    final now = DateTime.now();
    DateTime at(int dayOffset, int h, int m) => DateTime(now.year, now.month, now.day + dayOffset, h, m);
    _schedules.addAll([
      StudyEvent(id: _newId(), title: 'Lập trình trên thiết bị di động', place: 'Phòng A2-301', startsAt: at(0, 12, 30), endsAt: at(0, 14, 45), remindMinutes: 15),
      PersonalEvent(id: _newId(), title: 'Họp nhóm đồ án', place: 'Thư viện', startsAt: at(0, 16, 0), endsAt: at(0, 17, 0), remindMinutes: 30),
      WorkShift(id: _newId(), title: 'Ca tối cửa hàng', place: 'Quận 1', startsAt: at(1, 21, 0), endsAt: at(2, 6, 0), remindMinutes: 60),
      ExamEvent(id: _newId(), title: 'Cơ sở dữ liệu', place: 'Phòng B1-205', startsAt: at(3, 9, 20), endsAt: at(3, 11, 35), remindMinutes: 60),
    ]);
    // Một chuỗi lặp 4 tuần (cách nhau 7 ngày, tuần đầu là hôm qua) để thử xóa chuỗi.
    final sid = newUuid();
    for (var week = 0; week < 4; week++) {
      _schedules.add(StudyEvent(id: _newId(), title: 'Mạng máy tính', place: 'Phòng A1-102', startsAt: at(-1 + 7 * week, 6, 45), endsAt: at(-1 + 7 * week, 9, 0), seriesId: sid));
    }
    _cases.addAll([
      WorkCase(
        id: _newId(),
        driver: 'Nguyễn Văn An',
        summary: 'Xe hỏng lốp trước',
        owner: 'Chiến',
        createdAt: now.subtract(const Duration(minutes: 5)),
        messages: [
          CaseMessage(id: _newId(), source: 'Quo', body: 'Hi, I have a flat front tire near exit 12. ETA in 25 minutes for the tow.', receivedAt: now.subtract(const Duration(minutes: 5))),
        ],
      ),
      WorkCase(
        id: _newId(),
        driver: 'Trần Thị Bình',
        summary: 'Hỏi giờ giao hàng',
        seen: true,
        createdAt: now.subtract(const Duration(days: 1)),
        messages: [
          CaseMessage(id: _newId(), source: 'Google Chat', body: 'Delivery ETA 6:30 PM at the warehouse, please confirm.', receivedAt: now.subtract(const Duration(days: 1))),
        ],
      ),
      WorkCase(
        id: _newId(),
        driver: 'Lê Minh Cường',
        summary: 'Đã xử lý xong',
        seen: true,
        submittedAt: now.subtract(const Duration(days: 2)),
        closedAt: now.subtract(const Duration(days: 2)),
        createdAt: now.subtract(const Duration(days: 3)),
        messages: [
          CaseMessage(id: _newId(), source: 'Quo', body: 'Trailer door is stuck, fixed now. Thanks!', receivedAt: now.subtract(const Duration(days: 3))),
        ],
      ),
    ]);
  }

  @override
  Future<List<ScheduleItem>> loadSchedules() async => List.of(_schedules)..sort((a, b) => a.startsAt.compareTo(b.startsAt));

  @override
  Future<void> addSchedules(List<ScheduleItem> items) async {
    _check();
    for (final i in items) {
      _schedules.add(i.withId(_newId()));
    }
  }

  @override
  Future<void> updateSchedule(ScheduleItem item) async {
    _check();
    final index = _schedules.indexWhere((s) => s.id == item.id);
    if (index >= 0) _schedules[index] = item;
  }

  @override
  Future<void> deleteSchedule(String id) async {
    _check();
    _schedules.removeWhere((s) => s.id == id);
  }

  @override
  Future<void> deleteSeries(String seriesId, {DateTime? from}) async {
    _check();
    _schedules.removeWhere((s) => s.seriesId == seriesId && (from == null || !s.startsAt.isBefore(from)));
  }

  @override
  Future<List<WorkCase>> loadCases() async => List.of(_cases)..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<WorkCase> createCase(String driver, String source, String body) async {
    _check();
    final id = _newId();
    final now = DateTime.now();
    final c = WorkCase(
      id: id,
      driver: driver,
      createdAt: now,
      messages: [CaseMessage(id: _newId(), caseId: id, source: source, body: body, receivedAt: now)],
    );
    _cases.add(c);
    return c;
  }

  @override
  Future<CaseMessage> addMessage(String caseId, String source, String body) async {
    _check();
    final m = CaseMessage(id: _newId(), caseId: caseId, source: source, body: body, receivedAt: DateTime.now());
    final index = _cases.indexWhere((c) => c.id == caseId);
    _cases[index] = _cases[index].copyWith(messages: [..._cases[index].messages, m]);
    return m;
  }

  @override
  Future<void> updateCase(WorkCase c) async {
    _check();
    final index = _cases.indexWhere((x) => x.id == c.id);
    if (index >= 0) _cases[index] = c.copyWith(messages: _cases[index].messages);
  }

  @override
  Future<void> deleteCase(String id) async {
    _check();
    _cases.removeWhere((c) => c.id == id);
  }

  @override
  Future<UserSettings> loadSettings() async => _settings;

  @override
  Future<void> saveSettings(UserSettings settings) async {
    _check();
    _settings = settings;
  }

  @override
  Future<Profile> loadProfile() async => _profile;

  @override
  Future<void> saveProfile(Profile profile) async {
    _check();
    _profile = profile;
  }
}
