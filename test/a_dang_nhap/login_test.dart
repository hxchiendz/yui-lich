// Test màn đăng nhập: hiện/ẩn mật khẩu, Yui nhắm mở mắt và nhìn theo con trỏ, mở màn quên mật khẩu.
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/screens/a_dang_nhap/login_screen.dart';
import 'package:yui_lich/screens/a_dang_nhap/password_field.dart';
import 'package:yui_lich/screens/a_dang_nhap/reset_password_screen.dart';
import 'package:yui_lich/screens/a_dang_nhap/yui_face.dart';

import '../test_helpers.dart';

void main() {
  YuiFace face(WidgetTester t) => t.widget<YuiFace>(find.byType(YuiFace));
  bool hidden(WidgetTester t) => t.widget<EditableText>(find.descendant(of: find.byType(PasswordField), matching: find.byType(EditableText))).obscureText;

  Future<void> open(WidgetTester t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const NoMotion(); // nền trôi lặp mãi nên pumpAndSettle cần tắt chuyển động
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await t.pumpWidget(const MaterialApp(home: LoginScreen()));
    await t.pumpAndSettle();
  }

  testWidgets('gõ mật khẩu đang ẩn thì nhắm mắt, hiện mật khẩu thì mở mắt', (t) async {
    await open(t);
    expect(face(t).closed, false);
    await t.enterText(find.byType(PasswordField), 'bimat123');
    await t.pumpAndSettle();
    expect(hidden(t), true);
    expect(face(t).closed, true);

    await t.tap(find.byTooltip('Hiện mật khẩu'));
    await t.pumpAndSettle();
    expect(hidden(t), false);
    expect(face(t).closed, false);

    await t.tap(find.byTooltip('Ẩn mật khẩu'));
    await t.pumpAndSettle();
    expect(face(t).closed, true);

    await t.enterText(find.byKey(const Key('email')), 'a@b.vn'); // rời ô mật khẩu
    await t.pumpAndSettle();
    expect(face(t).closed, false);
  });

  testWidgets('Yui nhìn theo chuột', (t) async {
    await open(t);
    final center = t.getCenter(find.byType(YuiFace));
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: center);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(center + const Offset(300, 0));
    await t.pumpAndSettle();
    expect(face(t).gaze.dx, closeTo(1, .01));
    await mouse.moveTo(center + const Offset(-80, 0));
    await t.pumpAndSettle();
    expect(face(t).gaze.dx, closeTo(-.5, .01));
  });

  test('lấy mã từ liên kết trong email', () {
    expect(tokenFromLink('https://x.supabase.co/auth/v1/verify?token=pkce_ab12&type=recovery&redirect_to=http://localhost:3000'), 'pkce_ab12');
    expect(tokenFromLink('123456'), null);
  });

  testWidgets('Quên mật khẩu mở màn mới và mang theo email', (t) async {
    await open(t);
    await t.enterText(find.byKey(const Key('email')), 'a@b.vn');
    await t.ensureVisible(find.byKey(const Key('forgot')));
    await t.tap(find.byKey(const Key('forgot')));
    await t.pumpAndSettle();
    expect(find.text('Gửi email'), findsOneWidget);
    expect(find.text('a@b.vn'), findsOneWidget);
  });
}
