// Test hoạt hình Lottie: file đọc được, giảm chuyển động thì đứng yên.
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yui_lich/screens/chung/yui_lottie.dart';

import '../test_helpers.dart';


void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(mockNotifications);

  testWidgets('Lottie: file tự viết đọc được; giảm chuyển động thì đứng yên', (tester) async {
    for (final n in ['dang_nghi', 'lap_lanh']) {
      final c = await LottieComposition.fromByteData(await rootBundle.load('assets/lottie/$n.json'));
      expect(c.duration.inMilliseconds, 2000, reason: n);
      expect(c.layers, isNotEmpty);
    }
    await tester.pumpWidget(const MaterialApp(home: YuiLottie('dang_nghi')));
    await tester.pump();
    expect(tester.widget<Lottie>(find.byType(Lottie)).animate, isTrue);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const NoMotion();
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const MaterialApp(home: YuiLottie('dang_nghi')));
    await tester.pump();
    expect(tester.widget<Lottie>(find.byType(Lottie)).animate, isFalse);
  });
}
