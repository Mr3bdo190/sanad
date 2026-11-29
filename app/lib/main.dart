import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config.dart';
import 'data.dart';
import 'settings.dart';
import 'screens.dart';
import 'settings_screen.dart';
import 'update.dart';

late Repo repo;
final settings = Settings();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await settings.load();
  if (kSupabaseUrl.isNotEmpty && kSupabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(url: kSupabaseUrl, anonKey: kSupabaseAnonKey);
    repo = SupabaseRepo();
  } else {
    repo = DemoRepo();
  }
  try {
    await repo.init();
    // Test hook for screenshots only, compiled out unless defined.
    if (const bool.fromEnvironment('AUTOLOGIN') || Uri.base.queryParameters.containsKey('start')) await repo.signIn('abdullah@demo', '');
  } catch (_) {}
  runApp(const SanadApp());
}

class SanadApp extends StatelessWidget {
  const SanadApp({super.key});
  ThemeData _theme(Brightness b) {
    final seed = Color(Settings.accents[settings.accent]);
    final cs = ColorScheme.fromSeed(seedColor: seed, brightness: b);
    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: b == Brightness.dark ? const Color(0xFF0E0B16) : const Color(0xFFF7F5FB),
      cardTheme: CardThemeData(
        elevation: 0,
        color: b == Brightness.dark ? const Color(0xFF191426) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: b == Brightness.dark ? const Color(0xFF241C38) : const Color(0xFFEDE9F7),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(0, 50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: b == Brightness.dark ? const Color(0xFF150F22) : Colors.white,
        indicatorColor: cs.primary.withValues(alpha: .18),
      ),
      appBarTheme: const AppBarTheme(centerTitle: false, scrolledUnderElevation: 0, backgroundColor: Colors.transparent),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([settings, repo]),
      builder: (_, __) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'سند Sanad',
        themeMode: {'light': ThemeMode.light, 'dark': ThemeMode.dark}[settings.theme] ?? ThemeMode.system,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        locale: Locale(settings.lang),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (ctx, child) => MediaQuery(
          data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(settings.textScale)),
          child: Directionality(textDirection: settings.ar ? TextDirection.rtl : TextDirection.ltr, child: child!),
        ),
        home: repo.me == null ? const AuthScreen() : const HomeShell(),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static final start = const String.fromEnvironment('START', defaultValue: '') + (Uri.base.queryParameters['start'] ?? '');
  int tab = {'chats': 1, 'new': 2, 'me': 3}[start] ?? 0;
  UpdateInfo? update;
  @override
  void initState() {
    super.initState();
    if (start == 'settings') WidgetsBinding.instance.addPostFrameCallback((_) => openSettings(context));
    if (start == 'room') WidgetsBinding.instance.addPostFrameCallback((_) async {
      final u = (await repo.users()).first;
      if (mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoom(peer: u)));
    });
    checkForUpdate().then((u) {
      if (mounted) setState(() => update = u);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = settings.t;
    final pages = [const FeedScreen(), const ChatsScreen(), const ComposeScreen(), const ProfileScreen()];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          if (update != null) UpdateBanner(info: update!, onClose: () => setState(() => update = null)),
          Expanded(child: IndexedStack(index: tab, children: pages)),
        ]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home_rounded), label: t('الرئيسية', 'Home')),
          NavigationDestination(icon: const Icon(Icons.chat_bubble_outline), selectedIcon: const Icon(Icons.chat_bubble), label: t('الشات', 'Chats')),
          NavigationDestination(icon: const Icon(Icons.add_circle_outline), selectedIcon: const Icon(Icons.add_circle), label: t('جديد', 'New')),
          NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: t('حسابي', 'Me')),
        ],
      ),
    );
  }
}

void openSettings(BuildContext c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const SettingsScreen()));
