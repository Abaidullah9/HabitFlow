import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'data/hive_setup.dart';
import 'data/models/habit.dart';
import 'data/services/notification_service.dart';
import 'firebase_options.dart';
import 'presentation/navigation/main_nav.dart';
import 'presentation/screens/add_habit_screen.dart';
import 'presentation/screens/badges_screen.dart';
import 'presentation/screens/calendar_screen.dart';
import 'presentation/screens/premium_screen.dart';
import 'presentation/screens/pomodoro_screen.dart';
import 'providers/core_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Boot the local-first Hive store before any widget reads from it.
  await initHive();

  // Initialise the local-notification plugin (idempotent).
  await NotificationService.instance.init();

  // Initialise Firebase. This is best-effort: the app is fully functional
  // offline, and Firebase is only used by premium cloud sync. If init fails
  // (no network, misconfigured project, etc.) we catch and carry on — the
  // auth/sync services degrade gracefully and the rest of the app keeps
  // working.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization skipped: $e');
  }

  runApp(const ProviderScope(child: HabitFlowApp()));
}

class HabitFlowApp extends ConsumerWidget {
  const HabitFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final variant = ref.watch(themeVariantProvider);

    final light = AppTheme.light(seed: variant.seed);
    final dark = AppTheme.dark(seed: variant.seed);

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: light,
      darkTheme: dark,
      themeMode: mode,
      initialRoute: '/',
      onGenerateRoute: _routes,
    );
  }

  Route<dynamic> _routes(RouteSettings settings) {
    final name = settings.name;
    final args = settings.arguments;

    switch (name) {
      case '/':
        return _page(const MainNavShell());
      case '/add-habit':
        return _page(AddHabitScreen(existing: args as Habit?));
      case '/calendar':
        return _page(CalendarScreen(habitId: args as String));
      case '/premium':
        return _page(const PremiumScreen());
      case '/pomodoro':
        return _page(const PomodoroScreen());
      case '/badges':
        return _page(const BadgesScreen());
      default:
        return _page(const MainNavShell());
    }
  }

  MaterialPageRoute _page(Widget screen) =>
      MaterialPageRoute(builder: (_) => screen);
}
