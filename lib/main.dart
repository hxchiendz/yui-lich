// Khởi động app: theme, ngôn ngữ tiếng Việt, chọn màn đăng nhập hay màn chính.
// Kiến thức: Lesson 5 (StatefulWidget, setState, initState/dispose), Lesson 3 (async/await, null safety), Lesson 6 (assets, font).
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'du_lieu/app_store.dart';
import 'du_lieu/memory_store.dart';
import 'du_lieu/supabase_store.dart';
import 'chuc_nang/a_tai_khoan/screens/reset_password_screen.dart';
import 'chung/home_screen.dart';
import 'chung/theme.dart';
import 'chuc_nang/a_tai_khoan/screens/login_screen.dart';
import 'chuc_nang/c_nho_yui/assistant.dart';
import 'chuc_nang/b_lich/reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!demoMode) await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
  await Reminders.init();
  runApp(YuiApp(store: demoMode ? MemoryStore(withSample: true) : null));
}

class YuiApp extends StatefulWidget {
  /// [store] có sẵn = bỏ qua đăng nhập (DEMO và test). null = dùng Supabase.
  const YuiApp({super.key, this.store, this.assistant, this.authChanges});
  final AppStore? store;
  final Stream<AuthState>? authChanges; // test truyền luồng giả

  /// Trợ lý AI cho DEMO/test (mặc định DemoAssistant). Bản Supabase luôn dùng SupabaseAssistant.
  final Assistant? assistant;

  @override
  State<YuiApp> createState() => _YuiAppState();
}

class _YuiAppState extends State<YuiApp> {
  UserSettings settings = const UserSettings();
  StreamSubscription<AuthState>? authSub;
  final navigator = GlobalKey<NavigatorState>();
  final messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    final changes = widget.authChanges ?? (widget.store == null ? Supabase.instance.client.auth.onAuthStateChange : null);
    authSub = changes?.listen((state) {
      setState(() {}); // đăng nhập/đăng xuất thì dựng lại để chuyển màn
      // Mở app bằng liên kết đặt lại mật khẩu: hiện màn đặt mật khẩu mới.
      if (state.event == AuthChangeEvent.passwordRecovery && !ResetPasswordScreen.pasting) {
        afterFrame(() => navigator.currentState?.push(MaterialPageRoute<void>(builder: (_) => const ResetPasswordScreen(recovered: true))));
      }
    }, onError: (Object e) {
      // Chỉ báo lỗi của liên kết; lỗi làm mới phiên (mất mạng) thì bỏ qua như trước.
      if (e is AuthException && (e.statusCode == 'otp_expired' || e.message.contains('Code verifier'))) {
        afterFrame(() => messenger.currentState?.showSnackBar(SnackBar(content: Text(describeError(e)))));
      }
    });
  }

  /// Lúc mới mở app, sự kiện có thể tới trước khi Navigator dựng xong.
  void afterFrame(VoidCallback job) {
    WidgetsBinding.instance.addPostFrameCallback((_) => job());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    authSub?.cancel();
    super.dispose();
  }

  Widget home() {
    if (widget.store != null) {
      return HomeScreen(store: widget.store!, assistant: widget.assistant ?? DemoAssistant(), settings: settings, onSettings: (s) => setState(() => settings = s));
    }
    final client = Supabase.instance.client;
    final user = client.auth.currentSession?.user;
    if (user == null) return const LoginScreen();
    return HomeScreen(
      key: ValueKey(user.id), // đổi tài khoản thì tải lại từ đầu
      store: SupabaseStore(client),
      assistant: SupabaseAssistant(client),
      email: user.email,
      onlineHolidays: true,
      settings: settings,
      onSettings: (s) => setState(() => settings = s),
      onSignOut: () async {
        await client.auth.signOut();
        if (mounted) setState(() => settings = const UserSettings());
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: navigator,
      scaffoldMessengerKey: messenger,
      // Android 12+ mặc định có hiệu ứng giãn khi cuộn quá đầu/cuối; tắt đi cho mượt và gọn.
      scrollBehavior: const MaterialScrollBehavior().copyWith(overscroll: false),
      title: 'Yui Lịch',
      theme: buildTheme(Color(settings.color), Brightness.light),
      darkTheme: buildTheme(Color(settings.color), Brightness.dark),
      themeMode: settings.themeMode,
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: home(),
    );
  }
}
