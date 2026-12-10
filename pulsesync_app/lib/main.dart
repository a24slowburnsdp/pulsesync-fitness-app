import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/goal_provider.dart';
import 'providers/recovery_provider.dart';
import 'providers/sync_provider.dart';
import 'providers/workout_provider.dart';
import 'services/api_service.dart';
import 'services/connectivity_service.dart';
import 'services/local_db_service.dart';
import 'services/storage_service.dart';
import 'views/auth/login_screen.dart';
import 'views/main_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final apiService = ApiService();
  final storageService = StorageService();
  final localDbService = LocalDbService();
  final connectivityService = ConnectivityService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            apiService,
            storageService,
            localDbService,
          )..tryAutoLogin(),
        ),
        ChangeNotifierProvider(
          create: (_) => WorkoutProvider(apiService, localDbService),
        ),
        ChangeNotifierProvider(
          create: (_) => RecoveryProvider(apiService, localDbService),
        ),
        ChangeNotifierProvider(
          create: (_) => GoalProvider(apiService, localDbService),
        ),
        ChangeNotifierProvider(
          create: (_) => SyncProvider(
            connectivityService,
            localDbService,
            apiService,
          ),
        ),
      ],
      child: const PulseSyncApp(),
    ),
  );
}

class PulseSyncApp extends StatelessWidget {
  const PulseSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PulseSync',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return auth.isAuthenticated ? const MainShell() : const LoginScreen();
  }
}