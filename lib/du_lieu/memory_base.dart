// Phần chung của MemoryStore: cấp id, giả lập lỗi mạng.
// Kiến thức: Lesson 3 (class, kế thừa).
class MemoryBase {
  /// Nếu đặt, mọi thao tác ghi sẽ ném lỗi này (để test lỗi mạng).
  Object? failWith;

  var _nextId = 1;
  String newId() => 'id${_nextId++}';
  void check() {
    if (failWith != null) throw failWith!;
  }
}
