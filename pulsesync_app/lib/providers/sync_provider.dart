import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/fitness_goal_model.dart';
import '../models/recovery_log_model.dart';
import '../models/workout_model.dart';
import '../services/api_service.dart';
import '../services/connectivity_service.dart';
import '../services/local_db_service.dart';
import 'goal_provider.dart';
import 'recovery_provider.dart';
import 'workout_provider.dart';

class SyncProvider extends ChangeNotifier {
  final ConnectivityService _connectivityService;
  final LocalDbService _localDbService;
  final ApiService _apiService;

  SyncProvider(
      this._connectivityService,
      this._localDbService,
      this._apiService,
      );

  bool _isOnline = true;
  bool _isSyncing = false;
  List<SyncQueueItem> _pendingItems = [];
  String? _lastSyncMessage;
  DateTime? _lastSyncedAt;
  StreamSubscription<bool>? _subscription;

  bool get isOnline => _isOnline;
  bool get isSyncing => _isSyncing;
  List<SyncQueueItem> get pendingItems => _pendingItems;
  int get pendingCount => _pendingItems.length;
  String? get lastSyncMessage => _lastSyncMessage;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  Future<void> init({VoidCallback? onBackOnline}) async {
    _isOnline = await _connectivityService.isOnline();
    await refreshPendingQueue();

    await _subscription?.cancel();
    _subscription = _connectivityService.onStatusChanged.listen((online) {
      final wasOffline = !_isOnline;
      _isOnline = online;
      notifyListeners();

      if (wasOffline && online && onBackOnline != null) {
        onBackOnline();
      }
    });
  }

  Future<void> refreshPendingQueue() async {
    _pendingItems = await _localDbService.getSyncQueue();
    notifyListeners();
  }

  /// Push all queued offline changes first and then pull fresh data from server
  Future<String> syncAll({
    required String? token,
    required WorkoutProvider workoutProvider,
    required RecoveryProvider recoveryProvider,
    required GoalProvider goalProvider,
  }) async {
    if (token == null) return 'Not logged in.';
    if (_isSyncing) return 'Sync already in progress.';

    _isOnline = await _connectivityService.isOnline();
    if (!_isOnline) {
      _lastSyncMessage = 'Offline: changes remain safely queued locally.';
      notifyListeners();
      return _lastSyncMessage!;
    }

    _isSyncing = true;
    _lastSyncMessage = null;
    notifyListeners();

    int syncedCount = 0;
    try {
      final queue = await _localDbService.getSyncQueue();

      for (final item in queue) {
        final payload = jsonDecode(item.payloadJson) as Map<String, dynamic>;
        await _processQueueItem(token, item, payload);
        await _localDbService.removeSyncQueueItem(item.id);
        syncedCount++;
      }

      // Pull fresh data from mongoDB with rest api
      await Future.wait([
        workoutProvider.loadWorkouts(token: token, isOnline: true),
        recoveryProvider.loadLogs(token: token, isOnline: true),
        goalProvider.loadGoals(token: token, isOnline: true),
      ]);

      _lastSyncedAt = DateTime.now();
      _lastSyncMessage = syncedCount > 0
          ? 'Synced $syncedCount offline change(s) successfully!'
          : 'Everything is up to date.';
    } on ApiException catch (e) {
      _lastSyncMessage = e.isNetworkError
          ? 'Connection dropped during sync. Remaining changes kept in queue.'
          : 'Sync warning: ${e.message}';
    } finally {
      _pendingItems = await _localDbService.getSyncQueue();
      _isSyncing = false;
      notifyListeners();
    }

    return _lastSyncMessage ?? 'Sync completed.';
  }

  Future<void> _processQueueItem(
      String token,
      SyncQueueItem item,
      Map<String, dynamic> payload,
      ) async {
    if (item.entityType == 'workout') {
      if (item.action == 'create') {
        final model = WorkoutModel.fromApiJson(payload);
        final saved = await _apiService.createWorkout(token, model);
        await _localDbService.upsertWorkout(saved);
      } else if (item.action == 'update') {
        final model = WorkoutModel.fromApiJson(payload);
        try {
          final saved = await _apiService.updateWorkout(token, model);
          await _localDbService.upsertWorkout(saved);
        } on ApiException catch (e) {
          if (e.statusCode == 404) {
            final created = await _apiService.createWorkout(token, model);
            await _localDbService.upsertWorkout(created);
          } else {
            rethrow;
          }
        }
      } else if (item.action == 'delete') {
        await _apiService.deleteWorkout(token, item.clientId);
      }
    } else if (item.entityType == 'recovery') {
      if (item.action == 'create') {
        final model = RecoveryLogModel.fromApiJson(payload);
        final saved = await _apiService.createRecoveryLog(token, model);
        await _localDbService.upsertRecoveryLog(saved);
      } else if (item.action == 'update') {
        final model = RecoveryLogModel.fromApiJson(payload);
        try {
          final saved = await _apiService.updateRecoveryLog(token, model);
          await _localDbService.upsertRecoveryLog(saved);
        } on ApiException catch (e) {
          if (e.statusCode == 404) {
            final created = await _apiService.createRecoveryLog(token, model);
            await _localDbService.upsertRecoveryLog(created);
          } else {
            rethrow;
          }
        }
      } else if (item.action == 'delete') {
        await _apiService.deleteRecoveryLog(token, item.clientId);
      }
    } else if (item.entityType == 'goal') {
      if (item.action == 'create') {
        final model = FitnessGoalModel.fromApiJson(payload);
        final saved = await _apiService.createGoal(token, model);
        await _localDbService.upsertGoal(saved);
      } else if (item.action == 'update') {
        final model = FitnessGoalModel.fromApiJson(payload);
        try {
          final saved = await _apiService.updateGoal(token, model);
          await _localDbService.upsertGoal(saved);
        } on ApiException catch (e) {
          if (e.statusCode == 404) {
            final created = await _apiService.createGoal(token, model);
            await _localDbService.upsertGoal(created);
          } else {
            rethrow;
          }
        }
      } else if (item.action == 'delete') {
        await _apiService.deleteGoal(token, item.clientId);
      }
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}