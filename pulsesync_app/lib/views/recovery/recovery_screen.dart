import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/recovery_log_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/goal_provider.dart';
import '../../providers/recovery_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/api_service.dart';

class RecoveryScreen extends StatefulWidget {
  const RecoveryScreen({super.key});

  @override
  State<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen> {
  double _sleepHours = 7.5;
  int _waterGlasses = 6;
  int _energyLevel = 3;
  int _sorenessLevel = 2;
  final _notesController = TextEditingController();
  DateTime? _lastSyncedLogUpdatedAt;
  bool _isSaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final today = context.watch<RecoveryProvider>().todayLog;
    if (today != null && _lastSyncedLogUpdatedAt != today.updatedAt) {
      _sleepHours = today.sleepHours;
      _waterGlasses = today.waterGlasses;
      _energyLevel = today.energyLevel;
      _sorenessLevel = today.sorenessLevel;
      _notesController.text = today.notes;
      _lastSyncedLogUpdatedAt = today.updatedAt;
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveToday() async {
    setState(() => _isSaving = true);
    final auth = context.read<AuthProvider>();
    final sync = context.read<SyncProvider>();
    final recoveryProv = context.read<RecoveryProvider>();
    final user = auth.user;

    try {
      final msg = await recoveryProv.saveRecoveryCheckIn(
        token: auth.token,
        isOnline: sync.isOnline,
        dateKey: recoveryProv.todayDateKey,
        sleepHours: _sleepHours,
        waterGlasses: _waterGlasses,
        energyLevel: _energyLevel,
        sorenessLevel: _sorenessLevel,
        notes: _notesController.text,
        sleepTarget: user?.dailySleepTarget ?? 8.0,
        waterTarget: user?.dailyWaterTarget ?? 8,
      );
      await sync.refreshPendingQueue();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppTheme.dangerRed),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _editHistoryLog(RecoveryLogModel log) async {
    double sleep = log.sleepHours;
    int water = log.waterGlasses;
    int energy = log.energyLevel;
    int soreness = log.sorenessLevel;
    final notesCtrl = TextEditingController(text: log.notes);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Edit Check-In (${log.dateKey})'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sleep: ${sleep.toStringAsFixed(1)} hrs'),
                Slider(
                  value: sleep,
                  min: 0,
                  max: 14,
                  divisions: 28,
                  onChanged: (v) => setDialogState(() => sleep = v),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Water: $water glasses'),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: water > 0
                              ? () => setDialogState(() => water--)
                              : null,
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: water < 25
                              ? () => setDialogState(() => water++)
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Energy: $energy / 5'),
                Slider(
                  value: energy.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  onChanged: (v) => setDialogState(() => energy = v.round()),
                ),
                Text('Soreness: $soreness / 5'),
                Slider(
                  value: soreness.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  onChanged: (v) => setDialogState(() => soreness = v.round()),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(80, 40)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    final auth = context.read<AuthProvider>();
    final sync = context.read<SyncProvider>();
    final recoveryProv = context.read<RecoveryProvider>();
    final user = auth.user;

    final score = RecoveryLogModel.computeReadinessScore(
      sleepHours: sleep,
      waterGlasses: water,
      energyLevel: energy,
      sorenessLevel: soreness,
      sleepTarget: user?.dailySleepTarget ?? 8.0,
      waterTarget: user?.dailyWaterTarget ?? 8,
    );

    final msg = await recoveryProv.updateLog(
      token: auth.token,
      isOnline: sync.isOnline,
      existing: log,
      sleepHours: sleep,
      waterGlasses: water,
      energyLevel: energy,
      sorenessLevel: soreness,
      readinessScore: score,
      notes: notesCtrl.text,
    );
    await sync.refreshPendingQueue();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _deleteLog(RecoveryLogModel log) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Recovery Log'),
        content: Text('Delete check-in for ${log.dateKey}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.dangerRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final auth = context.read<AuthProvider>();
    final sync = context.read<SyncProvider>();
    final msg = await context.read<RecoveryProvider>().deleteLog(
      token: auth.token,
      isOnline: sync.isOnline,
      clientId: log.clientId,
    );
    await sync.refreshPendingQueue();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final sync = context.watch<SyncProvider>();
    final recoveryProv = context.watch<RecoveryProvider>();
    final workoutProv = context.read<WorkoutProvider>();
    final goalProv = context.read<GoalProvider>();

    final user = auth.user;
    final previewScore = RecoveryLogModel.computeReadinessScore(
      sleepHours: _sleepHours,
      waterGlasses: _waterGlasses,
      energyLevel: _energyLevel,
      sorenessLevel: _sorenessLevel,
      sleepTarget: user?.dailySleepTarget ?? 8.0,
      waterTarget: user?.dailyWaterTarget ?? 8,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Recovery & Hydration')),
      body: RefreshIndicator(
        onRefresh: () async {
          await sync.syncAll(
            token: auth.token,
            workoutProvider: workoutProv,
            recoveryProvider: recoveryProv,
            goalProvider: goalProv,
          );
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Today’s Check-In',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              DateFormat('EEEE, MMM d').format(DateTime.now()),
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryTeal.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Readiness: $previewScore%',
                            style: const TextStyle(
                              color: AppTheme.primaryTeal,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Sleep Duration',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        Text('${_sleepHours.toStringAsFixed(1)} hrs',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryTeal)),
                      ],
                    ),
                    Slider(
                      value: _sleepHours,
                      min: 0,
                      max: 14,
                      divisions: 28,
                      activeColor: AppTheme.primaryTeal,
                      onChanged: (v) => setState(() => _sleepHours = v),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Water Intake',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        Row(
                          children: [
                            IconButton(
                              onPressed: _waterGlasses > 0
                                  ? () => setState(() => _waterGlasses--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Text(
                              '$_waterGlasses glasses',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Colors.blue,
                              ),
                            ),
                            IconButton(
                              onPressed: _waterGlasses < 25
                                  ? () => setState(() => _waterGlasses++)
                                  : null,
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text('Energy Level (1 = Exhausted, 5 = Energized)',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(5, (i) {
                        final level = i + 1;
                        return ChoiceChip(
                          label: Text('$level'),
                          selected: _energyLevel == level,
                          selectedColor:
                          AppTheme.successGreen.withValues(alpha: 0.2),
                          onSelected: (_) =>
                              setState(() => _energyLevel = level),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                    const Text('Muscle Soreness (1 = Fresh, 5 = Very Sore)',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(5, (i) {
                        final level = i + 1;
                        return ChoiceChip(
                          label: Text('$level'),
                          selected: _sorenessLevel == level,
                          selectedColor:
                          AppTheme.accentCoral.withValues(alpha: 0.2),
                          onSelected: (_) =>
                              setState(() => _sorenessLevel = level),
                        );
                      }),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _notesController,
                      decoration: const InputDecoration(
                        labelText: 'How does your body feel today? (Optional)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _saveToday,
                      child: _isSaving
                          ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                          : Text(recoveryProv.todayLog == null
                          ? 'Save Today’s Check-In'
                          : 'Update Today’s Check-In'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Check-In History',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            if (recoveryProv.logs.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No recovery check-ins logged yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textMuted),
                  ),
                ),
              )
            else
              ...recoveryProv.logs.map((log) {
                final isSynced = log.syncStatus == 'synced';
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                      AppTheme.primaryTeal.withValues(alpha: 0.14),
                      child: Text(
                        '${log.readinessScore}',
                        style: const TextStyle(
                          color: AppTheme.primaryTeal,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    title: Row(
                      children: [
                        Text(
                          log.dateKey,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          isSynced
                              ? Icons.cloud_done_outlined
                              : Icons.cloud_upload_outlined,
                          size: 15,
                          color: isSynced
                              ? AppTheme.successGreen
                              : AppTheme.warningAmber,
                        ),
                      ],
                    ),
                    subtitle: Text(
                      '${log.sleepHours.toStringAsFixed(1)}h sleep • ${log.waterGlasses} water • Energy ${log.energyLevel}/5 • Soreness ${log.sorenessLevel}/5',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'edit') _editHistoryLog(log);
                        if (v == 'delete') _deleteLog(log);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete',
                              style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}