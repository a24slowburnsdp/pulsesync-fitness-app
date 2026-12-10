import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/workout_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/goal_provider.dart';
import '../../providers/recovery_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/workout_provider.dart';
import '../../widgets/workout_card.dart';
import 'workout_detail_screen.dart';
import 'workout_form_screen.dart';

class WorkoutsScreen extends StatefulWidget {
  const WorkoutsScreen({super.key});

  @override
  State<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends State<WorkoutsScreen> {
  final _searchController = TextEditingController();
  static const List<String> _categories = [
    'All',
    'Strength',
    'Cardio',
    'HIIT',
    'Flexibility',
    'Recovery',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(WorkoutModel workout) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Workout'),
        content: Text('Delete "${workout.title}"?'),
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
    final workoutProv = context.read<WorkoutProvider>();

    final msg = await workoutProv.deleteWorkout(
      token: auth.token,
      isOnline: sync.isOnline,
      clientId: workout.clientId,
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
    final goalProv = context.read<GoalProvider>();

    final items = workoutProv.filteredWorkouts;

    return Scaffold(
      appBar: AppBar(title: const Text('Workouts')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryTeal,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const WorkoutFormScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Log Workout'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: workoutProv.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search workouts by title or notes...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: workoutProv.searchQuery.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    workoutProv.setSearchQuery('');
                  },
                )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final cat = _categories[index];
                final isSelected = workoutProv.selectedCategory == cat;
                return ChoiceChip(
                  label: Text(cat),
                  selected: isSelected,
                  selectedColor: AppTheme.primaryTeal.withValues(alpha: 0.18),
                  onSelected: (_) => workoutProv.setSelectedCategory(cat),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await sync.syncAll(
                  token: auth.token,
                  workoutProvider: workoutProv,
                  recoveryProvider: recoveryProv,
                  goalProvider: goalProv,
                );
              },
              child: workoutProv.isLoading && items.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : items.isEmpty
                  ? ListView(
                padding: const EdgeInsets.all(32),
                children: const [
                  SizedBox(height: 60),
                  Icon(
                    Icons.fitness_center_outlined,
                    size: 56,
                    color: AppTheme.textMuted,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'No workouts found.\nTap "Log Workout" to add your first session.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 15,
                    ),
                  ),
                ],
              )
                  : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                itemCount: items.length,
                itemBuilder: (_, index) {
                  final workout = items[index];
                  return WorkoutCard(
                    workout: workout,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              WorkoutDetailScreen(workout: workout),
                        ),
                      );
                    },
                    onEdit: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              WorkoutFormScreen(workout: workout),
                        ),
                      );
                    },
                    onDelete: () => _confirmDelete(workout),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}