// Khởi động app: theme, ngôn ngữ tiếng Việt, chọn màn đăng nhập hay màn chính.
// Kiến thức: Lesson 5 (StatefulWidget, setState, initState/dispose), Lesson 3 (async/await, null safety), Lesson 6 (assets, font).
import 'dart:async';

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'data/app_store.dart';
import 'data/memory_store.dart';
import 'data/supabase_store.dart';
import 'screens/b_lich/home_screen.dart';
import 'screens/a_dang_nhap/login_screen.dart';
import 'services/assistant.dart';
import 'services/reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!demoMode) await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
  await Reminders.init();
  runApp(YuiApp(store: demoMode ? MemoryStore(withSample: true) : null));
}

class YuiApp extends StatefulWidget {
  /// [store] có sẵn = bỏ qua đăng nhập (DEMO và test). null = dùng Supabase.
  const YuiApp({super.key, this.store, this.assistant});
  final AppStore? store;

  /// Trợ lý AI cho DEMO/test (mặc định DemoAssistant). Bản Supabase luôn dùng SupabaseAssistant.
  final Assistant? assistant;

  @override
  State<YuiApp> createState() => _YuiAppState();
}

class _YuiAppState extends State<YuiApp> {
  UserSettings settings = const UserSettings();
  StreamSubscription<AuthState>? authSub;

  @override
  void initState() {
    super.initState();
    // Đăng nhập/đăng xuất thì dựng lại để chuyển màn.
    if (widget.store == null) authSub = Supabase.instance.client.auth.onAuthStateChange.listen((_) => setState(() {}));
  }

  @override
  void dispose() {
    authSub?.cancel();
    super.dispose();
  }

  ThemeData theme(Brightness b) => ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(seedColor: Color(settings.color), brightness: b),
        cardTheme: const CardThemeData(elevation: 0),
        // AppBar trong suốt: nếu không đặt, giờ/pin trên thanh trạng thái bị trắng trên nền sáng.
        appBarTheme: AppBarTheme(systemOverlayStyle: b == Brightness.light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light),
      );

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
      // Android 12+ mặc định có hiệu ứng giãn khi cuộn quá đầu/cuối; tắt đi cho mượt và gọn.
      scrollBehavior: const MaterialScrollBehavior().copyWith(overscroll: false),
      title: 'Yui Lịch',
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: settings.themeMode,
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: home(),
    );
  }
}
