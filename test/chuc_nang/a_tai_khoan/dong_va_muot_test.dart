// Test màn đăng nhập động: con trỏ nhích không dựng lại form, giảm chuyển động thì đứng yên, form lắc khi lỗi, hủy hết controller khi thoát.
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/chuc_nang/a_tai_khoan/screens/login_screen.dart';
import 'package:yui_lich/chuc_nang/a_tai_khoan/screens/reset_password_screen.dart';
import 'package:yui_lich/chuc_nang/a_tai_khoan/screens/signup_screen.dart';
import 'package:yui_lich/chung/yui_face.dart';

import '../../test_helpers.dart';

void main() {
  void still(WidgetTester t) {
    t.platformDispatcher.accessibilityFeaturesTestValue = const NoMotion();
    addTearDown(t.platformDispatcher.clearAllTestValues);
  }

  testWidgets('con trỏ nhích chỉ đổi hướng nhìn của Yui, không dựng lại màn đăng nhập', (t) async {
    still(t);
    await t.pumpWidget(const MaterialApp(home: LoginScreen()));
    await t.pumpAndSettle();
    final screen = t.element(find.byType(LoginScreen));
    final face = t.widget<YuiFace>(find.byType(YuiFace));
    final before = face.gaze;
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: t.getCenter(find.byType(YuiFace)));
    addTearDown(mouse.removePointer);
    for (final dx in [50.0, 90.0, 130.0]) {
      await mouse.moveTo(t.getCenter(find.byType(YuiFace)) + Offset(dx, 20));
      expect(screen.dirty, false, reason: 'màn đăng nhập không được setState khi con trỏ nhích');
    }
    expect(face.gaze, isNot(before)); // nhưng Yui đã đổi hướng nhìn
    await t.pumpAndSettle();
  });

  testWidgets('giảm chuyển động: không còn animation nào chạy, bình thường thì nền và Yui vẫn chuyển động', (t) async {
    await t.pumpWidget(const MaterialApp(home: LoginScreen()));
    await t.pump(const Duration(seconds: 1));
    expect(t.hasRunningAnimations, true); // nền trôi + Yui thở

    still(t);
    await t.pumpWidget(const MaterialApp(home: SizedBox())); // dựng lại từ đầu với "giảm chuyển động"
    await t.pumpWidget(const MaterialApp(home: LoginScreen()));
    await t.pump(const Duration(seconds: 1));
    expect(t.hasRunningAnimations, false);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('đăng nhập thiếu thông tin: hiện lỗi và form lắc rồi về chỗ cũ', (t) async {
    await t.pumpWidget(const MaterialApp(home: LoginScreen()));
    await t.pump(const Duration(seconds: 1));
    final x0 = t.getTopLeft(find.byKey(const Key('email'))).dx;
    await t.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await t.pump(); // khung đầu: đồng hồ lắc bắt đầu
    await t.pump(const Duration(milliseconds: 50)); // 1/8 chu kỳ lắc: lệch xa nhất
    expect(find.text('Hãy nhập email và mật khẩu.'), findsOneWidget);
    expect(t.getTopLeft(find.byKey(const Key('email'))).dx, isNot(x0)); // đang lắc
    await t.pump(const Duration(seconds: 1));
    expect(t.getTopLeft(find.byKey(const Key('email'))).dx, closeTo(x0, .01));
  });

  testWidgets('đăng ký và quên mật khẩu dùng chung nền và Yui', (t) async {
    still(t);
    for (final screen in <Widget>[const SignUpScreen(), const ResetPasswordScreen()]) {
      await t.pumpWidget(MaterialApp(home: screen));
      await t.pumpAndSettle();
      expect(find.byType(YuiFace), findsOneWidget);
    }
  });

  testWidgets('thoát màn đăng nhập thì hủy hết controller/timer (không báo lỗi ticker còn chạy)', (t) async {
    await t.pumpWidget(const MaterialApp(home: LoginScreen()));
    await t.pump(const Duration(seconds: 4)); // đủ để hẹn giờ chớp mắt chạy
    await t.pumpWidget(const MaterialApp(home: SizedBox()));
    await t.pump(const Duration(seconds: 7)); // hẹn giờ chớp mắt cũ mà chưa hủy sẽ gọi setState sau dispose
    expect(t.takeException(), isNull);
  });

  testWidgets('Yui tự chớp mắt trong vòng 7 giây', (t) async {
    await t.pumpWidget(const MaterialApp(home: LoginScreen()));
    var sawClosed = false;
    for (var i = 0; i < 80; i++) {
      await t.pump(const Duration(milliseconds: 100));
      if (find.bySemanticsLabel('Yui đang nhắm mắt').evaluate().isNotEmpty) sawClosed = true;
    }
    expect(sawClosed, true);
    await t.pumpWidget(const MaterialApp(home: SizedBox()));
  });
}
