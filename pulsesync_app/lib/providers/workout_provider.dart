import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/workout_model.dart';
import '../services/api_service.dart';
import '../services/local_db_service.dart';

class DailyActivityPoint {
  final String dayLabel;
  final int minutes;

  DailyActivityPoint({required this.dayLabel, required this.minutes});
}

class WorkoutProvider extends ChangeNotifier {
  final ApiService _apiService;
  final LocalDbService _localDbService;
  final Uuid _uuid = const Uuid();

  WorkoutProvider(this._apiService, this._localDbService);

  List<WorkoutModel> _workouts = [];
  bool _isLoading = false;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String? _errorMessage;

  List<WorkoutModel> get workouts => _workouts;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  String? get errorMessage => _errorMessage;

  List<WorkoutModel> get filteredWorkouts {
    return _workouts.where((w) {
      final matchesCategory =
          _selectedCategory == 'All' || w.category == _selectedCategory;
      final q = _searchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          w.title.toLowerCase().contains(q) ||
          w.notes.toLowerCase().contains(q) ||
          w.category.toLowerCase().contains(q);
      return matchesCategory && matchesSearch;
    }).toList();
  }

  List<WorkoutModel> get _last7DaysWorkouts {
    final cutoff = DateTime.now().subtract(const Duration(days: 6));
    final startOfWindow = DateTime(cutoff.year, cutoff.month, cutoff.day);
    return _workouts
        .where((w) => !w.performedAt.isBefore(startOfWindow))
        .toList();
  }

  int get weeklyWorkoutCount => _last7DaysWorkouts.length;

  int get weeklyMinutes =>
      _last7DaysWorkouts.fold(0, (sum, w) => sum + w.durationMinutes);

  int get weeklyCalories =>
      _last7DaysWorkouts.fold(0, (sum, w) => sum + w.caloriesBurned);

  /// Build 7 day bar chart data
  List<DailyActivityPoint> get weeklyActivityPoints {
    final now = DateTime.now();
    final List<DailyActivityPoint> points = [];

    for (int i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final mins = _workouts
          .where((w) =>
      w.performedAt.year == day.year &&
          w.performedAt.month == day.month &&
          w.performedAt.day == day.day)
          .fold(0, (sum, w) => sum + w.durationMinutes);

      points.add(DailyActivityPoint(
        dayLabel: DateFormat('E').format(day),
        minutes: mins,
      ));
    }
    return points;
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void clearLocalState() {
    _workouts = [];
    _searchQuery = '';
    _selectedCategory = 'All';
    notifyListeners();
  }

  Future<void> loadWorkouts({
    required String? token,
    required bool isOnline,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    // Always load SQLite cache first for instant UI
    _workouts = await _localDbService.getWorkouts();
    notifyListeners();

    // If online, then fetch latest from REST API and merge
    if (isOnline && token != null) {
      try {
        final remote = await _apiService.getWorkouts(token);
        await _localDbService.mergeRemoteWorkouts(remote);
        _workouts = await _localDbService.getWorkouts();
      } on ApiException catch (e) {
        _errorMessage = e.message;
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Return a status string (synced or offline)
  Future<String> addWorkout({
    required String? token,
    required bool isOnline,
    required String title,
    required String category,
    required int durationMinutes,
    required int caloriesBurned,
    required String intensity,
    required List<ExerciseItem> exercises,
    required String notes,
    required DateTime performedAt,
  }) async {
    final now = DateTime.now();
    final newWorkout = WorkoutModel(
      clientId: _uuid.v4(),
      title: title.trim(),
      category: category,
      durationMinutes: durationMinutes,
      caloriesBurned: caloriesBurned,
      intensity: intensity,
      exercises: exercises,
      notes: notes.trim(),
      performedAt: performedAt,
      updatedAt: now,
      syncStatus: 'pending_create',
    );

    if (isOnline && token != null) {
      try {
        final created = await _apiService.createWorkout(token, newWorkout);
        await _localDbService.upsertWorkout(created);
        _workouts = await _localDbService.getWorkouts();
        notifyListeners();
        return 'Workout saved and synced!';
      } on ApiException catch (e) {
        if (!e.isNetworkError) rethrow;
      }
    }

    // Offline fallback. Save locally and queue for later sync
    await _localDbService.upsertWorkout(newWorkout);
    await _localDbService.enqueueOperation(
      entityType: 'workout',
      action: 'create',
      clientId: newWorkout.clientId,
      payload: newWorkout.toApiJson(),
    );
    _workouts = await _localDbService.getWorkouts();
    notifyListeners();
    return 'Saved offline. Will sync automatically when online.';
  }

  Future<String> updateWorkout({
    required String? token,
    required bool isOnline,
    required WorkoutModel existing,
    required String title,
    required String category,
    required int durationMinutes,
    required int caloriesBurned,
    required String intensity,
    required List<ExerciseItem> exercises,
    required String notes,
    required DateTime performedAt,
  }) async {
    final updated = existing.copyWith(
      title: title.trim(),
      category: category,
      durationMinutes: durationMinutes,
      caloriesBurned: caloriesBurned,
      intensity: intensity,
      exercises: exercises,
      notes: notes.trim(),
      performedAt: performedAt,
      updatedAt: DateTime.now(),
      syncStatus: existing.syncStatus == 'pending_create'
          ? 'pending_create'
          : 'pending_update',
    );

    if (isOnline && token != null && existing.syncStatus != 'pending_create') {
      try {
        final saved = await _apiService.updateWorkout(token, updated);
        await _localDbService.upsertWorkout(saved);
        _workouts = await _localDbService.getWorkouts();
        notifyListeners();
        return 'Workout updated and synced!';
      } on ApiException catch (e) {
        if (!e.isNetworkError) rethrow;
      }
    }

    await _localDbService.upsertWorkout(updated);
    await _localDbService.enqueueOperation(
      entityType: 'workout',
      action: existing.syncStatus == 'pending_create' ? 'create' : 'update',
      clientId: updated.clientId,
      payload: updated.toApiJson(),
    );
    _workouts = await _localDbService.getWorkouts();
    notifyListeners();
    return 'Updated offline. Will sync when online.';
  }

  Future<String> deleteWorkout({
    required String? token,
    required bool isOnline,
    required String clientId,
  }) async {
    await _localDbService.deleteWorkoutLocal(clientId);
    _workouts = await _localDbService.getWorkouts();
    notifyListeners();

    if (isOnline && token != null) {
      try {
        await _apiService.deleteWorkout(token, clientId);
        return 'Workout deleted.';
      } on ApiException catch (e) {
        if (!e.isNetworkError) rethrow;
      }
    }

    await _localDbService.enqueueOperation(
      entityType: 'workout',
      action: 'delete',
      clientId: clientId,
    );
    return 'Deleted offline. Server will update when online.';
  }
}