import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/recovery_log_model.dart';
import '../services/api_service.dart';
import '../services/local_db_service.dart';

class RecoveryProvider extends ChangeNotifier {
  final ApiService _apiService;
  final LocalDbService _localDbService;
  final Uuid _uuid = const Uuid();

  RecoveryProvider(this._apiService, this._localDbService);

  List<RecoveryLogModel> _logs = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<RecoveryLogModel> get logs => _logs;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String get todayDateKey => DateFormat('yyyy-MM-dd').format(DateTime.now());

  RecoveryLogModel? get todayLog {
    final key = todayDateKey;
    for (final log in _logs) {
      if (log.dateKey == key) return log;
    }
    return null;
  }

  RecoveryLogModel? get latestLog => _logs.isNotEmpty ? _logs.first : null;

  int get currentReadinessScore =>
      todayLog?.readinessScore ?? latestLog?.readinessScore ?? 0;

  void clearLocalState() {
    _logs = [];
    notifyListeners();
  }

  Future<void> loadLogs({
    required String? token,
    required bool isOnline,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _logs = await _localDbService.getRecoveryLogs();
    notifyListeners();

    if (isOnline && token != null) {
      try {
        final remote = await _apiService.getRecoveryLogs(token);
        await _localDbService.mergeRemoteRecoveryLogs(remote);
        _logs = await _localDbService.getRecoveryLogs();
      } on ApiException catch (e) {
        _errorMessage = e.message;
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Create a check-in for [dateKey] or update it if one already exists for that day
  Future<String> saveRecoveryCheckIn({
    required String? token,
    required bool isOnline,
    required String dateKey,
    required double sleepHours,
    required int waterGlasses,
    required int energyLevel,
    required int sorenessLevel,
    required String notes,
    double sleepTarget = 8.0,
    int waterTarget = 8,
  }) async {
    final score = RecoveryLogModel.computeReadinessScore(
      sleepHours: sleepHours,
      waterGlasses: waterGlasses,
      energyLevel: energyLevel,
      sorenessLevel: sorenessLevel,
      sleepTarget: sleepTarget,
      waterTarget: waterTarget,
    );

    RecoveryLogModel? existingForDay;
    for (final item in _logs) {
      if (item.dateKey == dateKey) {
        existingForDay = item;
        break;
      }
    }

    if (existingForDay != null) {
      return updateLog(
        token: token,
        isOnline: isOnline,
        existing: existingForDay,
        sleepHours: sleepHours,
        waterGlasses: waterGlasses,
        energyLevel: energyLevel,
        sorenessLevel: sorenessLevel,
        readinessScore: score,
        notes: notes,
      );
    }

    final newLog = RecoveryLogModel(
      clientId: _uuid.v4(),
      dateKey: dateKey,
      sleepHours: sleepHours,
      waterGlasses: waterGlasses,
      energyLevel: energyLevel,
      sorenessLevel: sorenessLevel,
      readinessScore: score,
      notes: notes.trim(),
      updatedAt: DateTime.now(),
      syncStatus: 'pending_create',
    );

    if (isOnline && token != null) {
      try {
        final created = await _apiService.createRecoveryLog(token, newLog);
        await _localDbService.upsertRecoveryLog(created);
        _logs = await _localDbService.getRecoveryLogs();
        notifyListeners();
        return 'Recovery check-in saved & synced!';
      } on ApiException catch (e) {
        if (!e.isNetworkError) rethrow;
      }
    }

    await _localDbService.upsertRecoveryLog(newLog);
    await _localDbService.enqueueOperation(
      entityType: 'recovery',
      action: 'create',
      clientId: newLog.clientId,
      payload: newLog.toApiJson(),
    );
    _logs = await _localDbService.getRecoveryLogs();
    notifyListeners();
    return 'Saved offline. Will sync when online.';
  }

  Future<String> updateLog({
    required String? token,
    required bool isOnline,
    required RecoveryLogModel existing,
    required double sleepHours,
    required int waterGlasses,
    required int energyLevel,
    required int sorenessLevel,
    required int readinessScore,
    required String notes,
  }) async {
    final updated = existing.copyWith(
      sleepHours: sleepHours,
      waterGlasses: waterGlasses,
      energyLevel: energyLevel,
      sorenessLevel: sorenessLevel,
      readinessScore: readinessScore,
      notes: notes.trim(),
      updatedAt: DateTime.now(),
      syncStatus: existing.syncStatus == 'pending_create'
          ? 'pending_create'
          : 'pending_update',
    );

    if (isOnline && token != null && existing.syncStatus != 'pending_create') {
      try {
        final saved = await _apiService.updateRecoveryLog(token, updated);
        await _localDbService.upsertRecoveryLog(saved);
        _logs = await _localDbService.getRecoveryLogs();
        notifyListeners();
        return 'Recovery check-in updated & synced!';
      } on ApiException catch (e) {
        if (!e.isNetworkError) rethrow;
      }
    }

    await _localDbService.upsertRecoveryLog(updated);
    await _localDbService.enqueueOperation(
      entityType: 'recovery',
      action: existing.syncStatus == 'pending_create' ? 'create' : 'update',
      clientId: updated.clientId,
      payload: updated.toApiJson(),
    );
    _logs = await _localDbService.getRecoveryLogs();
    notifyListeners();
    return 'Updated offline. Will sync when online.';
  }

  Future<String> deleteLog({
    required String? token,
    required bool isOnline,
    required String clientId,
  }) async {
    await _localDbService.deleteRecoveryLogLocal(clientId);
    _logs = await _localDbService.getRecoveryLogs();
    notifyListeners();

    if (isOnline && token != null) {
      try {
        await _apiService.deleteRecoveryLog(token, clientId);
        return 'Recovery log deleted.';
      } on ApiException catch (e) {
        if (!e.isNetworkError) rethrow;
      }
    }

    await _localDbService.enqueueOperation(
      entityType: 'recovery',
      action: 'delete',
      clientId: clientId,
    );
    return 'Deleted offline. Server will update when online.';
  }
}