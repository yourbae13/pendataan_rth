import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data/survey_repository.dart';
import 'pages/auth_page.dart';
import 'pages/main_shell.dart';
import 'pages/splash_page.dart';

const String themeKey = 'rth_theme';

const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String supabaseKey = String.fromEnvironment('SUPABASE_KEY');

const Color brandGreen = Color(0xFF15803D);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PendataanRthApp());
}

class _AppBootstrap {
  final SurveyRepository repo;
  _AppBootstrap(this.repo);
}

class PendataanRthApp extends StatefulWidget {
  const PendataanRthApp({super.key});

  @override
  State<PendataanRthApp> createState() => _PendataanRthAppState();
}

class _PendataanRthAppState extends State<PendataanRthApp> {
  late final Future<_AppBootstrap> _initFuture;
  bool _isDark = false;
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  @override
  void initState() {
    super.initState();
    _initFuture = _initializeApp();
  }

  Future<_AppBootstrap> _initializeApp() async {
    if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
      throw Exception(
        'SUPABASE_URL atau SUPABASE_KEY belum diatur.\n'
        'Jalankan dengan --dart-define-from-file=supabase.json',
      );
    }
    final savedTheme = await _prefs.getString(themeKey);
    if (mounted) setState(() => _isDark = savedTheme == 'dark');

    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
    final repo = SurveyRepository(Supabase.instance.client);
    await repo.initDatabase();

    await Future<void>.delayed(const Duration(milliseconds: 1200));
    return _AppBootstrap(repo);
  }

  Future<void> _toggleTheme(bool darkValue) async {
    setState(() => _isDark = darkValue);
    await _prefs.setString(themeKey, darkValue ? 'dark' : 'light');
  }

  @override
  Widget build(BuildContext context) {
    ThemeData buildTheme(Brightness b) => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: brandGreen, brightness: b),
    );

    return MaterialApp(
      title: 'Pendataan RTH',
      debugShowCheckedModeBanner: false,
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: FutureBuilder<_AppBootstrap>(
        future: _initFuture,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const SplashPage();
          }
          if (snap.hasError || !snap.hasData) {
            return SplashPage(errorMessage: snap.error.toString());
          }
          final boot = snap.data!;
          return StreamBuilder<AuthState>(
            stream: Supabase.instance.client.auth.onAuthStateChange,
            builder: (context, _) {
              final session = Supabase.instance.client.auth.currentSession;
              if (session == null) return const AuthPage();
              return MainShell(
                key: ValueKey(session.user.id),
                repo: boot.repo,
                user: session.user,
                isDark: _isDark,
                onThemeChanged: _toggleTheme,
              );
            },
          );
        },
      ),
    );
  }
}
