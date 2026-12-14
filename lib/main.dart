import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/home_page.dart';
import 'screens/login_page.dart';

// ── TP4 : Material 3 et Bascule de thème clair / sombre (Partie Bonus 4) ───────

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://xypipbewwacwsuaqmzxt.supabase.co',
    anonKey: 'sb_publishable_7cMw4cFanIgn62DVt_f2QA_t8Kq6fwM',
  );

  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // Notifier global accessible pour basculer le thème depuis n'importe quelle page
  static final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.light);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, currentMode, _) {
        return MaterialApp(
          title: 'EMSI Connect',
          debugShowCheckedModeBanner: false,
          themeMode: currentMode,

          // ── Thème Clair Material 3 ────────────────────────────────────────
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.green,
              brightness: Brightness.light,
            ),
            inputDecorationTheme: const InputDecorationTheme(
              border: OutlineInputBorder(),
            ),
          ),

          // ── Thème Sombre Material 3 ───────────────────────────────────────
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.green,
              brightness: Brightness.dark,
            ),
            inputDecorationTheme: const InputDecorationTheme(
              border: OutlineInputBorder(),
            ),
          ),

          // Gestion automatique de la session avec Supabase Auth
          home: StreamBuilder<AuthState>(
            stream: Supabase.instance.client.auth.onAuthStateChange,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Scaffold(
                  body: Center(
                    child: Text('Erreur d’authentification'),
                  ),
                );
              }

              final session = Supabase.instance.client.auth.currentSession;
              if (session != null) {
                return const HomePage();
              }

              return const LoginPage();
            },
          ),
        );
      },
    );
  }
}
