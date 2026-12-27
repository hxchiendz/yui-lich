// Bảng cases, case_messages trong bộ nhớ (DEMO và test).
// Kiến thức: Lesson 3 (mixin, async/await, Future).
import '../../../du_lieu/memory_base.dart';
import '../models/work_case.dart';

mixin CasesMemory on MemoryBase {
  final _cases = <WorkCase>[];

  void addSampleCases() {
    final now = DateTime.now();
    _cases.addAll([
      WorkCase(
        id: newId(),
        driver: 'Nguyễn Văn An',
        summary: 'Xe hỏng lốp trước',
        owner: 'Chiến',
        createdAt: now.subtract(const Duration(minutes: 5)),
        messages: [
          CaseMessage(id: newId(), source: 'Quo', body: 'Hi, I have a flat front tire near exit 12. ETA in 25 minutes for the tow.', receivedAt: now.subtract(const Duration(minutes: 5))),
        ],
      ),
      WorkCase(
        id: newId(),
        driver: 'Trần Thị Bình',
        summary: 'Hỏi giờ giao hàng',
        seen: true,
        createdAt: now.subtract(const Duration(days: 1)),
        messages: [
          CaseMessage(id: newId(), source: 'Google Chat', body: 'Delivery ETA 6:30 PM at the warehouse, please confirm.', receivedAt: now.subtract(const Duration(days: 1))),
        ],
      ),
      WorkCase(
        id: newId(),
        driver: 'Lê Minh Cường',
        summary: 'Đã xử lý xong',
        seen: true,
        submittedAt: now.subtract(const Duration(days: 2)),
        closedAt: now.subtract(const Duration(days: 2)),
        createdAt: now.subtract(const Duration(days: 3)),
        messages: [
          CaseMessage(id: newId(), source: 'Quo', body: 'Trailer door is stuck, fixed now. Thanks!', receivedAt: now.subtract(const Duration(days: 3))),
        ],
      ),
    ]);
  }

  Future<List<WorkCase>> loadCases() async => List.of(_cases)..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Future<WorkCase> createCase(String driver, String source, String body) async {
    check();
    final id = newId();
    final now = DateTime.now();
    final c = WorkCase(
      id: id,
      driver: driver,
      createdAt: now,
      messages: [CaseMessage(id: newId(), caseId: id, source: source, body: body, receivedAt: now)],
    );
    _cases.add(c);
    return c;
  }

  Future<CaseMessage> addMessage(String caseId, String source, String body) async {
    check();
    final m = CaseMessage(id: newId(), caseId: caseId, source: source, body: body, receivedAt: DateTime.now());
    final index = _cases.indexWhere((c) => c.id == caseId);
    _cases[index] = _cases[index].copyWith(messages: [..._cases[index].messages, m]);
    return m;
  }

  Future<void> updateCase(WorkCase c) async {
    check();
    final index = _cases.indexWhere((x) => x.id == c.id);
    if (index >= 0) _cases[index] = c.copyWith(messages: _cases[index].messages);
  }

  Future<void> deleteCase(String id) async {
    check();
    _cases.removeWhere((c) => c.id == id);
  }
}
