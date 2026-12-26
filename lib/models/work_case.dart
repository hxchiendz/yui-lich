// Mô hình công việc: WorkCase (một vụ của tài xế) và CaseMessage (tin trong vụ).
// Kiến thức: Lesson 2 (class, List, hàm), Lesson 3 (null safety).

/// Từ khóa báo vụ ưu tiên (lấy từ app Yui gốc).
final priorityPattern = RegExp(
  r'accident|injur|fire|blowout|flat (?:front |rear )?tire|broke down|breakdown|smoking|liftgate (?:stuck|failed)',
  caseSensitive: false,
);

const caseSources = ['Quo', 'Google Chat'];
const maxMessageLength = 6000;

class CaseMessage {
  const CaseMessage({this.id = '', this.caseId = '', required this.source, required this.body, required this.receivedAt});

  final String id, caseId, source, body;
  final DateTime receivedAt;

  factory CaseMessage.fromMap(Map<String, dynamic> m) => CaseMessage(
        id: m['id'] as String,
        caseId: m['case_id'] as String,
        source: m['source'] as String,
        body: m['body'] as String,
        receivedAt: DateTime.parse(m['received_at'] as String).toLocal(),
      );

  /// Không có id và user_id (database tự điền).
  Map<String, dynamic> toMap() => {
        'case_id': caseId,
        'source': source,
        'body': body,
        'received_at': receivedAt.toUtc().toIso8601String(),
      };
}

class WorkCase {
  const WorkCase({
    required this.id,
    required this.driver,
    this.summary = '',
    this.owner = '',
    this.seen = false,
    this.etaAt,
    this.submittedAt,
    this.closedAt,
    required this.createdAt,
    this.messages = const [],
  });

  final String id, driver, summary, owner;
  final bool seen;
  final DateTime? etaAt, submittedAt, closedAt;
  final DateTime createdAt;
  final List<CaseMessage> messages;

  bool get isOpen => closedAt == null;

  /// Có từ khóa ưu tiên trong tóm tắt hoặc bất kỳ tin nào.
  bool get isPriority =>
      priorityPattern.hasMatch(summary) || messages.any((m) => priorityPattern.hasMatch(m.body));

  WorkCase copyWith({
    String? summary,
    String? owner,
    bool? seen,
    DateTime? etaAt,
    bool clearEta = false,
    DateTime? submittedAt,
    DateTime? closedAt,
    bool clearClosed = false,
    List<CaseMessage>? messages,
  }) =>
      WorkCase(
        id: id,
        driver: driver,
        summary: summary ?? this.summary,
        owner: owner ?? this.owner,
        seen: seen ?? this.seen,
        etaAt: clearEta ? null : (etaAt ?? this.etaAt),
        submittedAt: submittedAt ?? this.submittedAt,
        closedAt: clearClosed ? null : (closedAt ?? this.closedAt),
        createdAt: createdAt,
        messages: messages ?? this.messages,
      );

  factory WorkCase.fromMap(Map<String, dynamic> m, [List<CaseMessage> messages = const []]) {
    DateTime? time(String key) => m[key] == null ? null : DateTime.parse(m[key] as String).toLocal();
    return WorkCase(
      id: m['id'] as String,
      driver: m['driver'] as String,
      summary: m['summary'] as String? ?? '',
      owner: m['owner'] as String? ?? '',
      seen: m['seen'] as bool? ?? false,
      etaAt: time('eta_at'),
      submittedAt: time('submitted_at'),
      closedAt: time('closed_at'),
      createdAt: DateTime.parse(m['created_at'] as String).toLocal(),
      messages: messages,
    );
  }

  /// Các cột có thể sửa (không có id, user_id).
  Map<String, dynamic> toMap() => {
        'driver': driver,
        'summary': summary,
        'owner': owner,
        'seen': seen,
        'eta_at': etaAt?.toUtc().toIso8601String(),
        'submitted_at': submittedAt?.toUtc().toIso8601String(),
        'closed_at': closedAt?.toUtc().toIso8601String(),
      };
}
