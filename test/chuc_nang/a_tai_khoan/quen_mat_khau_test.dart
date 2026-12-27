// Test quên mật khẩu: parseRecovery, mỗi dạng gọi đúng hàm Supabase, nút Gửi lại khóa 60 giây, deep link mở màn đặt mật khẩu.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yui_lich/du_lieu/memory_store.dart';
import 'package:yui_lich/main.dart';
import 'package:yui_lich/chuc_nang/a_tai_khoan/screens/password_field.dart';
import 'package:yui_lich/chuc_nang/a_tai_khoan/screens/reset_password_screen.dart';
import 'package:yui_lich/chuc_nang/a_tai_khoan/recovery_link.dart';

import '../../test_helpers.dart';

/// Bản auth giả: chỉ ghi lại hàm nào được gọi.
class FakeAuth extends Fake implements GoTrueClient {
  final calls = <String>[];

  @override
  Future<void> resetPasswordForEmail(String email, {String? redirectTo, String? captchaToken}) async => calls.add('send $email $redirectTo');

  @override
  Future<AuthResponse> verifyOTP({String? email, String? phone, String? token, required OtpType type, String? redirectTo, String? captchaToken, String? tokenHash}) async {
    calls.add(tokenHash != null ? 'hash $tokenHash' : 'otp $email $token');
    return AuthResponse();
  }

  @override
  Future<AuthSessionUrlResponse> exchangeCodeForSession(String authCode) async {
    calls.add('code $authCode');
    return AuthSessionUrlResponse(session: Session(accessToken: 'a', tokenType: 'bearer', user: const User(id: 'u', appMetadata: {}, userMetadata: {}, aud: '', createdAt: '')), redirectType: null);
  }

  @override
  Future<AuthResponse> setSession(String refreshToken, {String? accessToken}) async {
    calls.add('session $refreshToken');
    return AuthResponse();
  }

  @override
  Future<UserResponse> updateUser(UserAttributes attributes, {String? emailRedirectTo}) async {
    calls.add('update');
    return UserResponse.fromJson({});
  }
}

const unclicked = 'https://x.supabase.co/auth/v1/verify?token=pkce_ab12&type=recovery&redirect_to=vn.hutech.yuilich://reset-password';
const clickedCode = 'http://localhost:3000/?code=1f2e-3d4c';
const clickedImplicit = 'http://localhost:3000/#access_token=aaa&expires_in=3600&refresh_token=rrr&token_type=bearer&type=recovery';
const expiredLink = 'http://localhost:3000/#error=access_denied&error_code=otp_expired&error_description=Email+link+is+invalid';

void main() {
  test('parseRecovery: 3 dạng liên kết, mã số, lỗi, rác, liên kết bị xuống dòng', () {
    void check(String input, RecoveryKind kind, [String value = '']) {
      final r = parseRecovery(input);
      expect((r.kind, r.value), (kind, value), reason: input);
    }

    check(unclicked, RecoveryKind.tokenHash, 'pkce_ab12');
    check(clickedCode, RecoveryKind.code, '1f2e-3d4c');
    check('localhost:3000/?code=1f2e-3d4c', RecoveryKind.code, '1f2e-3d4c');
    check(clickedImplicit, RecoveryKind.refreshToken, 'rrr');
    check(' 123456 ', RecoveryKind.otp, '123456');
    check(expiredLink, RecoveryKind.expired);
    check('http://localhost:3000/?error=server_error', RecoveryKind.expired);
    check('xin chào 100%', RecoveryKind.invalid);
    check('', RecoveryKind.invalid);
    check('  https://x.supabase.co/auth/v1/verify?tok\nen=pkce_ab\r\n 12&type=recovery ', RecoveryKind.tokenHash, 'pkce_ab12');
  });

  Future<FakeAuth> open(WidgetTester t, {bool recovered = false}) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const NoMotion();
    addTearDown(t.platformDispatcher.clearAllTestValues);
    final auth = FakeAuth();
    await t.pumpWidget(MaterialApp(home: ResetPasswordScreen(initialEmail: 'a@b.vn', recovered: recovered, auth: auth)));
    await t.pumpAndSettle();
    return auth;
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  const next = Key('resetNext');
  const resend = Key('resend');

  for (final (name, input, call) in [
    ('liên kết chưa bấm', unclicked, 'hash pkce_ab12'),
    ('địa chỉ ?code=', clickedCode, 'code 1f2e-3d4c'),
    ('địa chỉ #access_token=', clickedImplicit, 'session rrr'),
    ('mã số', '123456', 'otp a@b.vn 123456'),
  ]) {
    testWidgets('dán $name thì gọi đúng hàm rồi đổi mật khẩu', (t) async {
      final auth = await open(t);
      await tap(t, find.byKey(next));
      await t.enterText(find.byKey(const Key('code')), input);
      await t.enterText(find.byType(PasswordField), 'matkhaugia');
      await tap(t, find.byKey(next));
      expect(auth.calls, ['send a@b.vn $recoveryRedirect', call, 'update']);
    });
  }

  testWidgets('địa chỉ lỗi hoặc rác: báo tiếng Việt, không gọi Supabase', (t) async {
    final auth = await open(t);
    await tap(t, find.byKey(next));
    await t.enterText(find.byKey(const Key('code')), expiredLink);
    await t.enterText(find.byType(PasswordField), 'matkhaugia');
    await tap(t, find.byKey(next));
    expect(find.text('Liên kết đã dùng hoặc hết hạn, hãy bấm Gửi lại thư.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('code')), 'rác');
    await tap(t, find.byKey(next));
    expect(find.textContaining('Chưa nhận ra liên kết'), findsOneWidget);
    expect(auth.calls, hasLength(1));
  });

  testWidgets('nút Gửi lại thư bị khóa đúng 60 giây, đổi email cũng không gửi sớm được', (t) async {
    final auth = await open(t);
    await tap(t, find.byKey(next));
    bool enabled(Key key) => t.widget<ButtonStyleButton>(find.byKey(key)).onPressed != null;
    expect(enabled(resend), false);
    await t.pump(const Duration(seconds: 59));
    expect(enabled(resend), false);
    await tap(t, find.text('Đổi email'));
    expect(enabled(next), false);
    await t.pump(const Duration(seconds: 2));
    expect(enabled(next), true);
    await tap(t, find.byKey(next));
    await t.pump(const Duration(seconds: 61));
    expect(enabled(resend), true);
    await tap(t, find.byKey(resend));
    expect(auth.calls, hasLength(3));
    expect(enabled(resend), false);
  });

  testWidgets('mở bằng deep link: chỉ 2 ô mật khẩu, phải giống nhau', (t) async {
    final auth = await open(t, recovered: true);
    expect(find.byType(PasswordField), findsNWidgets(2));
    expect(find.byKey(const Key('resetEmail')), findsNothing);
    expect(find.byKey(const Key('code')), findsNothing);
    await t.enterText(find.byType(PasswordField).first, 'matkhaugia');
    await t.enterText(find.byType(PasswordField).last, 'khac-nhau');
    await tap(t, find.byKey(next));
    expect(find.text('Hai mật khẩu chưa giống nhau.'), findsOneWidget);
    expect(auth.calls, isEmpty);
    await t.enterText(find.byType(PasswordField).last, 'matkhaugia');
    await tap(t, find.byKey(next));
    expect(auth.calls, ['update']);
  });

  testWidgets('sự kiện passwordRecovery mở màn đặt mật khẩu; liên kết hết hạn thì báo', (t) async {
    mockNotifications();
    t.platformDispatcher.accessibilityFeaturesTestValue = const NoMotion();
    addTearDown(t.platformDispatcher.clearAllTestValues);
    final events = StreamController<AuthState>();
    addTearDown(events.close);
    await t.pumpWidget(YuiApp(store: MemoryStore(), authChanges: events.stream));
    await t.pumpAndSettle();

    events.addError(const AuthException('Error in URL with unspecified error_description', statusCode: 'otp_expired'));
    await t.pumpAndSettle();
    expect(find.text('Liên kết đã dùng hoặc hết hạn, hãy bấm Gửi lại thư.'), findsOneWidget);

    events.add(const AuthState(AuthChangeEvent.passwordRecovery, null));
    await t.pumpAndSettle();
    expect(find.text('Đặt mật khẩu mới'), findsOneWidget);
  });
}
