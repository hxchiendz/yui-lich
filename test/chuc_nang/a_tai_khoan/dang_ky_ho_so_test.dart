// Test đăng ký và hồ sơ: kiểm tra form (5 lỗi), Profile ↔ map, lưu hồ sơ trên MemoryStore, thẻ Hồ sơ trong Cài đặt, lời chào ở Lịch.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';
import 'package:yui_lich/chuc_nang/a_tai_khoan/models/profile.dart';
import 'package:yui_lich/chuc_nang/a_tai_khoan/screens/login_screen.dart';
import 'package:yui_lich/chuc_nang/a_tai_khoan/screens/signup_screen.dart';

import '../../test_helpers.dart';

void main() {
  setUp(mockNotifications);

  test('kiểm tra form đăng ký: đủ 5 loại lỗi', () {
    final errors = validateSignUp(fullName: '  ', studentId: 'x' * 21, email: 'abc', password: '123', confirm: '456');
    expect(errors.keys, unorderedEquals(['fullName', 'studentId', 'email', 'password', 'confirm']));
    expect(validateSignUp(fullName: 'Hà Xuân Chiến', studentId: '', email: 'a@b.vn', password: '123456', confirm: '123456'), isEmpty);
  });

  testWidgets('bấm Đăng ký khi form sai thì hiện lỗi ngay dưới từng ô, không gọi mạng', (t) async {
    await t.pumpWidget(const MaterialApp(home: SignUpScreen()));
    await t.tap(find.byKey(const Key('signUp')));
    await t.pump();
    expect(find.text('Hãy nhập họ tên.'), findsOneWidget);
    expect(find.text('Email phải có dấu @.'), findsOneWidget);
    expect(find.text('Mật khẩu cần ít nhất 6 ký tự.'), findsOneWidget);
    expect(find.text('Hai mật khẩu chưa khớp.'), findsNothing); // hai ô trống thì khớp nhau
  });

  testWidgets('màn đăng nhập có dòng "Chưa có tài khoản? Đăng ký" mở màn đăng ký', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const NoMotion(); // nền trôi lặp mãi nên pumpAndSettle cần tắt chuyển động
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await t.pumpWidget(const MaterialApp(home: LoginScreen()));
    await t.pumpAndSettle();
    expect(find.text('Chưa có tài khoản?'), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('openSignUp')));
    await t.tap(find.byKey(const Key('openSignUp')));
    await t.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsOneWidget);
  });

  test('Profile.fromMap / toMap và tên gọi', () {
    final p = Profile.fromMap({'full_name': 'Hà Xuân Chiến', 'student_id': '2380612351'});
    expect(p.toMap(), {'full_name': 'Hà Xuân Chiến', 'student_id': '2380612351'});
    expect(p.firstName, 'Chiến');
    final empty = Profile.fromMap({'full_name': null, 'student_id': null});
    expect(empty.fullName, '');
    expect(empty.firstName, '');
  });

  test('MemoryStore lưu và đọc lại hồ sơ, lỗi mạng thì ném lỗi', () async {
    final store = MemoryStore();
    await store.saveProfile(const Profile(fullName: 'An', studentId: '1'));
    expect((await store.loadProfile()).fullName, 'An');
    store.failWith = Exception('mất mạng');
    expect(() => store.saveProfile(const Profile(fullName: 'B')), throwsException);
  });

  testWidgets('Cài đặt có thẻ Hồ sơ, sửa xong thẻ và lời chào đổi theo', (t) async {
    final store = MemoryStore(withSample: true);
    await pumpApp(t, store);
    expect(find.text('Chào Minh'), findsOneWidget);
    await t.tap(find.text('Cài đặt'));
    await t.pumpAndSettle();
    expect(find.text('Trần Văn Minh'), findsOneWidget);
    await t.tap(find.byKey(const Key('editProfile')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('profileName')), 'Hà Xuân Chiến');
    await t.tap(find.byKey(const Key('profileSave')));
    await t.pumpAndSettle();
    expect(find.text('Hà Xuân Chiến'), findsOneWidget);
    expect((await store.loadProfile()).fullName, 'Hà Xuân Chiến');
    await t.tap(find.text('Lịch'));
    await t.pumpAndSettle();
    expect(find.text('Chào Chiến'), findsOneWidget);
  });

  testWidgets('lưu hồ sơ lỗi: giữ hộp thoại, giữ nội dung, có nút Thử lại', (t) async {
    final store = MemoryStore(withSample: true);
    await pumpApp(t, store);
    await t.tap(find.text('Cài đặt'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('editProfile')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('profileName')), 'Tên mới');
    store.failWith = Exception('mất mạng');
    await t.tap(find.byKey(const Key('profileSave')));
    await t.pumpAndSettle();
    expect(find.text('Thử lại'), findsOneWidget);
    expect(find.text('Tên mới'), findsOneWidget);
    store.failWith = null;
    await t.tap(find.byKey(const Key('profileSave')));
    await t.pumpAndSettle();
    expect((await store.loadProfile()).fullName, 'Tên mới');
  });

  testWidgets('chưa có họ tên thì không hiện lời chào', (t) async {
    await pumpApp(t, MemoryStore());
    expect(find.byKey(const Key('greeting')), findsNothing);
  });
}
