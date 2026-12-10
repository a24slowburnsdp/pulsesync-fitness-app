import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/fitness_goal_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/goal_provider.dart';
import '../../providers/recovery_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/weekly_activity_chart.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  Future<void> _openGoalDialog({FitnessGoalModel? existing}) async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'workouts');
    final targetCtrl = TextEditingController(
      text: existing != null ? existing.targetValue.toStringAsFixed(0) : '4',
    );
    final currentCtrl = TextEditingController(
      text: existing != null ? existing.currentValue.toStringAsFixed(0) : '0',
    );
    DateTime? deadline = existing?.deadline;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'New Fitness Goal' : 'Edit Goal'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Goal Title (e.g. Run 20 km)',
                    ),
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: unitCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Unit (e.g. km, workouts, min)',
                    ),
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: currentCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Current'),
                          validator: (v) {
                            final n = double.tryParse(v ?? '');
                            return (n == null || n < 0) ? '>= 0' : null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: targetCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Target'),
                          validator: (v) {
                            final n = double.tryParse(v ?? '');
                            return (n == null || n <= 0) ? '> 0' : null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        deadline == null
                            ? 'No deadline'
                            : 'Due: ${DateFormat('MMM d').format(deadline!)}',
                        style: const TextStyle(fontSize: 13),
                      ),
                      TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: deadline ??
                                DateTime.now().add(const Duration(days: 7)),
                            firstDate: DateTime.now(),
                            lastDate:
                            DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) {
                            setDialogState(() => deadline = picked);
                          }
                        },
                        child: const Text('Pick Deadline'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(80, 40)),
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved != true || !mounted) return;

    final auth = context.read<AuthProvider>();
    final sync = context.read<SyncProvider>();
    final goalProv = context.read<GoalProvider>();

    try {
      final String msg;
      if (existing == null) {
        msg = await goalProv.addGoal(
          token: auth.token,
          isOnline: sync.isOnline,
          title: titleCtrl.text,
          unit: unitCtrl.text,
          targetValue: double.parse(targetCtrl.text),
          currentValue: double.parse(currentCtrl.text),
          deadline: deadline,
        );
      } else {
        msg = await goalProv.updateGoal(
          token: auth.token,
          isOnline: sync.isOnline,
          existing: existing,
          title: titleCtrl.text,
          unit: unitCtrl.text,
          targetValue: double.parse(targetCtrl.text),
          currentValue: double.parse(currentCtrl.text),
          deadline: deadline,
        );
      }
      await sync.refreshPendingQueue();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppTheme.dangerRed),
      );
    }
  }

  Future<void> _deleteGoal(FitnessGoalModel goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Goal'),
        content: Text('Delete "${goal.title}"?'),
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
    final msg = await context.read<GoalProvider>().deleteGoal(
      token: auth.token,
      isOnline: sync.isOnline,
      clientId: goal.clientId,
    );
    await sync.refreshPendingQueue();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final sync = context.watch<SyncProvider>();
    final workoutProv = context.watch<WorkoutProvider>();
    final recoveryProv = context.read<RecoveryProvider>();
    final goalProv = context.watch<GoalProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Goals & Progress')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryTeal,
        foregroundColor: Colors.white,
        onPressed: () => _openGoalDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Goal'),
      ),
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
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
          children: [
            WeeklyActivityChart(points: workoutProv.weeklyActivityPoints),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'My Fitness Goals',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
                Text(
                  '${goalProv.completedGoalsCount}/${goalProv.goals.length} completed',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (goalProv.goals.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No fitness goals yet.\nTap "Add Goal" to set your first target.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textMuted),
                  ),
                ),
              )
            else
              ...goalProv.goals.map((goal) {
                final pct = (goal.progressRatio * 100).round();
                final isSynced = goal.syncStatus == 'synced';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                goal.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Icon(
                              isSynced
                                  ? Icons.cloud_done_outlined
                                  : Icons.cloud_upload_outlined,
                              size: 16,
                              color: isSynced
                                  ? AppTheme.successGreen
                                  : AppTheme.warningAmber,
                            ),
                            PopupMenuButton<String>(
                              onSelected: (v) {
                                if (v == 'edit') {
                                  _openGoalDialog(existing: goal);
                                }
                                if (v == 'delete') _deleteGoal(goal);
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                    value: 'edit', child: Text('Edit')),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete',
                                      style: TextStyle(color: Colors.red)),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: goal.progressRatio,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                          backgroundColor: Colors.grey.shade200,
                          color: goal.isCompleted
                              ? AppTheme.successGreen
                              : AppTheme.primaryTeal,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${goal.currentValue.toStringAsFixed(0)} / ${goal.targetValue.toStringAsFixed(0)} ${goal.unit} ($pct%)',
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            if (!goal.isCompleted)
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final msg = await goalProv.incrementGoalProgress(
                                    token: auth.token,
                                    isOnline: sync.isOnline,
                                    goal: goal,
                                    delta: 1,
                                  );
                                  await sync.refreshPendingQueue();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(msg)),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.add, size: 16),
                                label: const Text('+1'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: Size.zero,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                ),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.successGreen
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Completed',
                                  style: TextStyle(
                                    color: AppTheme.successGreen,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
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