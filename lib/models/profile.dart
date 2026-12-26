// Hồ sơ người dùng (họ tên, MSSV): model nhỏ, fromMap/toMap viết tay.
// Kiến thức: Lesson 2 (class, Map, hàm), Lesson 3 (null safety).
class Profile {
  const Profile({this.fullName = '', this.studentId = ''});

  final String fullName;
  final String studentId;

  /// Tên gọi trong lời chào: từ cuối của họ tên ("Hà Xuân Chiến" → "Chiến"); trống thì rỗng.
  String get firstName {
    final words = fullName.trim().split(RegExp(r'\s+'));
    return words.last; // chuỗi rỗng tách ra [''], nên vẫn trả về ''
  }

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(fullName: m['full_name'] as String? ?? '', studentId: m['student_id'] as String? ?? '');

  Map<String, dynamic> toMap() => {'full_name': fullName, 'student_id': studentId};
}
