import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/fitness_goal_model.dart';
import '../services/api_service.dart';
import '../services/local_db_service.dart';

class GoalProvider extends ChangeNotifier {
  final ApiService _apiService;
  final LocalDbService _localDbService;
  final Uuid _uuid = const Uuid();

  GoalProvider(this._apiService, this._localDbService);

  List<FitnessGoalModel> _goals = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<FitnessGoalModel> get goals => _goals;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get activeGoalsCount => _goals.where((g) => !g.isCompleted).length;
  int get completedGoalsCount => _goals.where((g) => g.isCompleted).length;

  void clearLocalState() {
    _goals = [];
    notifyListeners();
  }

  Future<void> loadGoals({
    required String? token,
    required bool isOnline,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _goals = await _localDbService.getGoals();
    notifyListeners();

    if (isOnline && token != null) {
      try {
        final remote = await _apiService.getGoals(token);
        await _localDbService.mergeRemoteGoals(remote);
        _goals = await _localDbService.getGoals();
      } on ApiException catch (e) {
        _errorMessage = e.message;
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<String> addGoal({
    required String? token,
    required bool isOnline,
    required String title,
    required String unit,
    required double targetValue,
    double currentValue = 0,
    DateTime? deadline,
  }) async {
    final completed = currentValue >= targetValue;
    final newGoal = FitnessGoalModel(
      clientId: _uuid.v4(),
      title: title.trim(),
      unit: unit.trim(),
      targetValue: targetValue,
      currentValue: currentValue,
      isCompleted: completed,
      deadline: deadline,
      updatedAt: DateTime.now(),
      syncStatus: 'pending_create',
    );

    if (isOnline && token != null) {
      try {
        final created = await _apiService.createGoal(token, newGoal);
        await _localDbService.upsertGoal(created);
        _goals = await _localDbService.getGoals();
        notifyListeners();
        return 'Goal created & synced!';
      } on ApiException catch (e) {
        if (!e.isNetworkError) rethrow;
      }
    }

    await _localDbService.upsertGoal(newGoal);
    await _localDbService.enqueueOperation(
      entityType: 'goal',
      action: 'create',
      clientId: newGoal.clientId,
      payload: newGoal.toApiJson(),
    );
    _goals = await _localDbService.getGoals();
    notifyListeners();
    return 'Goal saved offline. Will sync when online.';
  }

  Future<String> updateGoal({
    required String? token,
    required bool isOnline,
    required FitnessGoalModel existing,
    required String title,
    required String unit,
    required double targetValue,
    required double currentValue,
    DateTime? deadline,
  }) async {
    final completed = currentValue >= targetValue;
    final updated = existing.copyWith(
      title: title.trim(),
      unit: unit.trim(),
      targetValue: targetValue,
      currentValue: currentValue,
      isCompleted: completed,
      deadline: deadline,
      updatedAt: DateTime.now(),
      syncStatus: existing.syncStatus == 'pending_create'
          ? 'pending_create'
          : 'pending_update',
    );

    if (isOnline && token != null && existing.syncStatus != 'pending_create') {
      try {
        final saved = await _apiService.updateGoal(token, updated);
        await _localDbService.upsertGoal(saved);
        _goals = await _localDbService.getGoals();
        notifyListeners();
        return 'Goal updated & synced!';
      } on ApiException catch (e) {
        if (!e.isNetworkError) rethrow;
      }
    }

    await _localDbService.upsertGoal(updated);
    await _localDbService.enqueueOperation(
      entityType: 'goal',
      action: existing.syncStatus == 'pending_create' ? 'create' : 'update',
      clientId: updated.clientId,
      payload: updated.toApiJson(),
    );
    _goals = await _localDbService.getGoals();
    notifyListeners();
    return 'Updated offline. Will sync when online.';
  }

  Future<String> incrementGoalProgress({
    required String? token,
    required bool isOnline,
    required FitnessGoalModel goal,
    required double delta,
  }) async {
    final nextValue = (goal.currentValue + delta).clamp(0.0, goal.targetValue * 2);
    return updateGoal(
      token: token,
      isOnline: isOnline,
      existing: goal,
      title: goal.title,
      unit: goal.unit,
      targetValue: goal.targetValue,
      currentValue: nextValue,
      deadline: goal.deadline,
    );
  }

  Future<String> deleteGoal({
    required String? token,
    required bool isOnline,
    required String clientId,
  }) async {
    await _localDbService.deleteGoalLocal(clientId);
    _goals = await _localDbService.getGoals();
    notifyListeners();

    if (isOnline && token != null) {
      try {
        await _apiService.deleteGoal(token, clientId);
        return 'Goal deleted.';
      } on ApiException catch (e) {
        if (!e.isNetworkError) rethrow;
      }
    }

    await _localDbService.enqueueOperation(
      entityType: 'goal',
      action: 'delete',
      clientId: clientId,
    );
    return 'Deleted offline. Server will update when online.';
  }
}