import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/goal_provider.dart';
import '../../providers/recovery_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/workout_provider.dart';
import '../../widgets/readiness_gauge.dart';
import '../../widgets/sync_status_banner.dart';

class DashboardScreen extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const DashboardScreen({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final sync = context.watch<SyncProvider>();
    final workoutProv = context.watch<WorkoutProvider>();
    final recoveryProv = context.watch<RecoveryProvider>();
    final goalProv = context.watch<GoalProvider>();

    final user = auth.user;
    final todayLog = recoveryProv.todayLog;
    final readinessScore = recoveryProv.currentReadinessScore;
    final recommendation = todayLog?.recommendationLabel ??
        recoveryProv.latestLog?.recommendationLabel ??
        'Log today’s recovery check-in';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hi, ${user?.name.split(' ').first ?? 'Athlete'}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const Text(
              'Today’s PulseSync Overview',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final msg = await sync.syncAll(
            token: auth.token,
            workoutProvider: workoutProv,
            recoveryProvider: recoveryProv,
            goalProvider: goalProv,
          );
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(msg)),
            );
          }
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SyncStatusBanner(
              isOnline: sync.isOnline,
              isSyncing: sync.isSyncing,
              pendingCount: sync.pendingCount,
              onSyncPressed: () async {
                final msg = await sync.syncAll(
                  token: auth.token,
                  workoutProvider: workoutProv,
                  recoveryProvider: recoveryProv,
                  goalProvider: goalProv,
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(msg)),
                  );
                }
              },
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
                child: Column(
                  children: [
                    ReadinessGauge(
                      score: readinessScore,
                      recommendation: recommendation,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => onNavigateTab(2),
                            icon: const Icon(Icons.favorite_outline, size: 18),
                            label: Text(
                              todayLog == null ? 'Check In' : 'Update Check-In',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => onNavigateTab(1),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(0, 42),
                            ),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Workouts'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Weekly Snapshot',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 10),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.28,
              children: [
                _StatTile(
                  icon: Icons.fitness_center_rounded,
                  color: AppTheme.primaryTeal,
                  label: 'Weekly Workouts',
                  value:
                  '${workoutProv.weeklyWorkoutCount} / ${user?.weeklyWorkoutTarget ?? 4}',
                ),
                _StatTile(
                  icon: Icons.timer_outlined,
                  color: AppTheme.accentCoral,
                  label: 'Active Minutes',
                  value: '${workoutProv.weeklyMinutes} min',
                ),
                _StatTile(
                  icon: Icons.water_drop_outlined,
                  color: Colors.blue,
                  label: 'Today’s Water',
                  value:
                  '${todayLog?.waterGlasses ?? 0} / ${user?.dailyWaterTarget ?? 8} glasses',
                ),
                _StatTile(
                  icon: Icons.flag_outlined,
                  color: AppTheme.successGreen,
                  label: 'Active Goals',
                  value: '${goalProv.activeGoalsCount} active',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _StatTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDark,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}