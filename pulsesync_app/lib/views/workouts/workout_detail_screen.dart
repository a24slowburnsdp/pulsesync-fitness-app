import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/workout_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/workout_model.dart';
import 'workout_form_screen.dart';

class WorkoutDetailScreen extends StatefulWidget {
  final WorkoutModel workout;

  const WorkoutDetailScreen({super.key, required this.workout});

  @override
  State<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

class _WorkoutDetailScreenState extends State<WorkoutDetailScreen> {
  int _selectedPresetSeconds = 60;
  int _remainingSeconds = 60;
  bool _isRunning = false;
  Timer? _timer;
  //late List<bool> _completedExercises;

  // @override
  // void initState() {
  //   super.initState();
  //   _completedExercises =
  //   List<bool>.filled(widget.workout.exercises.length, false);
  // }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _setPreset(int seconds) {
    _timer?.cancel();
    setState(() {
      _selectedPresetSeconds = seconds;
      _remainingSeconds = seconds;
      _isRunning = false;
    });
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
      return;
    }

    if (_remainingSeconds == 0) {
      _remainingSeconds = _selectedPresetSeconds;
    }

    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _isRunning = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Rest interval complete. Ready for next set.')),
          );
        }
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  String _formatClock(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _toggleExercise(
      WorkoutModel workout,
      int index,
      bool completed,
      ) async {
    final updatedExercises = List<ExerciseItem>.from(workout.exercises);
    updatedExercises[index] =
        updatedExercises[index].copyWith(isCompleted: completed);

    final auth = context.read<AuthProvider>();
    final sync = context.read<SyncProvider>();
    final workoutProv = context.read<WorkoutProvider>();

    await workoutProv.updateWorkout(
      token: auth.token,
      isOnline: sync.isOnline,
      existing: workout,
      title: workout.title,
      category: workout.category,
      durationMinutes: workout.durationMinutes,
      caloriesBurned: workout.caloriesBurned,
      intensity: workout.intensity,
      exercises: updatedExercises,
      notes: workout.notes,
      performedAt: workout.performedAt,
    );
    await sync.refreshPendingQueue();
  }

  @override
  Widget build(BuildContext context) {
    final workouts = context.watch<WorkoutProvider>().workouts;
    final w = workouts.firstWhere(
          (item) => item.clientId == widget.workout.clientId,
      orElse: () => widget.workout,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout Session'),
        actions: [
          IconButton(
            tooltip: 'Edit Workout',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => WorkoutFormScreen(workout: w),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    w.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    DateFormat('EEEE, MMM d • h:mm a').format(w.performedAt),
                    style: const TextStyle(color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _InfoBadge(label: 'Category', value: w.category),
                      _InfoBadge(
                          label: 'Duration', value: '${w.durationMinutes} min'),
                      _InfoBadge(
                          label: 'Burned', value: '${w.caloriesBurned} kcal'),
                      _InfoBadge(label: 'Intensity', value: w.intensity),
                    ],
                  ),
                  if (w.notes.isNotEmpty) ...[
                    const Divider(height: 24),
                    Text(
                      w.notes,
                      style: const TextStyle(color: AppTheme.textDark),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Live Rest / Interval Timer',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Icon(Icons.timer_outlined, color: AppTheme.primaryTeal),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _formatClock(_remainingSeconds),
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.w800,
                      color: _isRunning
                          ? AppTheme.accentCoral
                          : AppTheme.primaryTeal,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [30, 60, 90].map((sec) {
                      return ChoiceChip(
                        label: Text('${sec}s'),
                        selected: _selectedPresetSeconds == sec,
                        onSelected: (_) => _setPreset(sec),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _setPreset(_selectedPresetSeconds),
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _toggleTimer,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                          ),
                          icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                          label: Text(_isRunning ? 'Pause' : 'Start'),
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
            'Exercise Checklist',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 8),
          if (w.exercises.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No specific exercises attached to this workout.',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
              ),
            )
          else
            ...List.generate(w.exercises.length, (i) {
              final ex = w.exercises[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: CheckboxListTile(
                  activeColor: AppTheme.primaryTeal,
                  value: ex.isCompleted,
                  onChanged: (val) => _toggleExercise(w, i, val ?? false),
                  title: Text(
                    ex.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration: ex.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  subtitle: Text('${ex.sets} sets × ${ex.reps} reps'),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  final String label;
  final String value;

  const _InfoBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
        ),
      ],
    );
  }
}