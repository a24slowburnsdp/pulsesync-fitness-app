import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/goal_provider.dart';
import '../../providers/recovery_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/workout_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _waterCtrl;
  late TextEditingController _sleepCtrl;
  late TextEditingController _workoutCtrl;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _nameCtrl = TextEditingController(text: user?.name ?? '');
    _waterCtrl = TextEditingController(
      text: (user?.dailyWaterTarget ?? 8).toString(),
    );
    _sleepCtrl = TextEditingController(
      text: (user?.dailySleepTarget ?? 8.0).toString(),
    );
    _workoutCtrl = TextEditingController(
      text: (user?.weeklyWorkoutTarget ?? 4).toString(),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _waterCtrl.dispose();
    _sleepCtrl.dispose();
    _workoutCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveTargets() async {
    if (!_formKey.currentState!.validate()) return;
    final sync = context.read<SyncProvider>();
    if (!sync.isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connect to the internet to update your profile targets.'),
        ),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    final ok = await auth.updateProfile(
      name: _nameCtrl.text,
      dailyWaterTarget: int.parse(_waterCtrl.text),
      dailySleepTarget: double.parse(_sleepCtrl.text),
      weeklyWorkoutTarget: int.parse(_workoutCtrl.text),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Profile & daily targets updated.'
              : (auth.errorMessage ?? 'Update failed.'),
        ),
        backgroundColor: ok ? AppTheme.successGreen : AppTheme.dangerRed,
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final pending = context.read<SyncProvider>().pendingCount;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Out'),
        content: Text(
          pending > 0
              ? 'You still have $pending unsynced offline changes. Logging out clears local offline cache. Continue?'
              : 'Are you sure you want to log out?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.dangerRed),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    context.read<WorkoutProvider>().clearLocalState();
    context.read<RecoveryProvider>().clearLocalState();
    context.read<GoalProvider>().clearLocalState();
    await context.read<AuthProvider>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final sync = context.watch<SyncProvider>();
    final workoutProv = context.read<WorkoutProvider>();
    final recoveryProv = context.read<RecoveryProvider>();
    final goalProv = context.read<GoalProvider>();

    final user = auth.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Sync')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                radius: 26,
                backgroundColor: AppTheme.primaryTeal.withValues(alpha: 0.15),
                child: Text(
                  (user?.name.isNotEmpty ?? false)
                      ? user!.name[0].toUpperCase()
                      : 'P',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryTeal,
                  ),
                ),
              ),
              title: Text(
                user?.name ?? 'Athlete',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
              ),
              subtitle: Text(user?.email ?? ''),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Personal Targets',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Display Name'),
                      validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _waterCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Water (glasses)',
                            ),
                            validator: (v) =>
                            (int.tryParse(v ?? '') ?? 0) > 0 ? null : '> 0',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _sleepCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Sleep (hrs)',
                            ),
                            validator: (v) =>
                            (double.tryParse(v ?? '') ?? 0) > 0
                                ? null
                                : '> 0',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _workoutCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Weekly Workout Target',
                      ),
                      validator: (v) =>
                      (int.tryParse(v ?? '') ?? 0) > 0 ? null : '> 0',
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: auth.isLoading ? null : _saveTargets,
                      child: const Text('Save Targets'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Offline Sync Queue',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Chip(
                        label: Text(sync.isOnline ? 'Online' : 'Offline'),
                        backgroundColor: (sync.isOnline
                            ? AppTheme.successGreen
                            : AppTheme.warningAmber)
                            .withValues(alpha: 0.15),
                      ),
                    ],
                  ),
                  if (sync.lastSyncedAt != null)
                    Text(
                      'Last synced: ${DateFormat('MMM d, h:mm a').format(sync.lastSyncedAt!)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  const SizedBox(height: 10),
                  if (sync.pendingItems.isEmpty)
                    const Text(
                      'Queue is empty. All local records are synced with the server.',
                      style: TextStyle(color: AppTheme.textMuted),
                    )
                  else
                    ...sync.pendingItems.map(
                          (item) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.pending_actions,
                            color: AppTheme.warningAmber),
                        title: Text(
                          '${item.entityType.toUpperCase()} • ${item.action.toUpperCase()}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text('ID: ${item.clientId.substring(0, 8)}...'),
                      ),
                    ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: sync.isSyncing
                        ? null
                        : () async {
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
                    icon: const Icon(Icons.sync),
                    label: Text(sync.isSyncing ? 'Syncing...' : 'Force Sync Now'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _confirmLogout,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.dangerRed,
              side: const BorderSide(color: AppTheme.dangerRed),
              minimumSize: const Size(double.infinity, 48),
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Log Out'),
          ),
        ],
      ),
    );
  }
}