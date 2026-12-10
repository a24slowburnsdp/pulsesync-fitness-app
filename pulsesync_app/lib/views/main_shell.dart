import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/goal_provider.dart';
import '../providers/recovery_provider.dart';
import '../providers/sync_provider.dart';
import '../providers/workout_provider.dart';
import 'dashboard/dashboard_screen.dart';
import 'goals/goals_screen.dart';
import 'profile/profile_screen.dart';
import 'recovery/recovery_screen.dart';
import 'workouts/workouts_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeData());
  }

  Future<void> _initializeData() async {
    final auth = context.read<AuthProvider>();
    final sync = context.read<SyncProvider>();
    final workoutProv = context.read<WorkoutProvider>();
    final recoveryProv = context.read<RecoveryProvider>();
    final goalProv = context.read<GoalProvider>();

    await sync.init(
      onBackOnline: () async {
        if (!mounted) return;
        final msg = await sync.syncAll(
          token: auth.token,
          workoutProvider: workoutProv,
          recoveryProvider: recoveryProv,
          goalProvider: goalProv,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg)),
          );
        }
      },
    );

    if (sync.isOnline) {
      await sync.syncAll(
        token: auth.token,
        workoutProvider: workoutProv,
        recoveryProvider: recoveryProv,
        goalProvider: goalProv,
      );
    } else {
      await Future.wait([
        workoutProv.loadWorkouts(token: auth.token, isOnline: false),
        recoveryProv.loadLogs(token: auth.token, isOnline: false),
        goalProv.loadGoals(token: auth.token, isOnline: false),
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      DashboardScreen(
        onNavigateTab: (index) => setState(() => _currentIndex = index),
      ),
      const WorkoutsScreen(),
      const RecoveryScreen(),
      const GoalsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center),
            label: 'Workouts',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_outline),
            selectedIcon: Icon(Icons.favorite),
            label: 'Recovery',
          ),
          NavigationDestination(
            icon: Icon(Icons.flag_outlined),
            selectedIcon: Icon(Icons.flag),
            label: 'Goals',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}