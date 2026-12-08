import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/fitness_goal_model.dart';
import '../models/recovery_log_model.dart';
import '../models/workout_model.dart';

class SyncQueueItem {
  final int id;
  final String entityType; // workout/recovery/goal
  final String action; // create/update/delete
  final String clientId;
  final String payloadJson;
  final DateTime createdAt;

  SyncQueueItem({
    required this.id,
    required this.entityType,
    required this.action,
    required this.clientId,
    required this.payloadJson,
    required this.createdAt,
  });

  factory SyncQueueItem.fromMap(Map<String, dynamic> map) {
    return SyncQueueItem(
      id: map['id'] as int,
      entityType: map['entityType'] as String,
      action: map['action'] as String,
      clientId: map['clientId'] as String,
      payloadJson: map['payloadJson'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}

class LocalDbService {
  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'pulsesync.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE workouts (
            clientId TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            category TEXT NOT NULL,
            durationMinutes INTEGER NOT NULL,
            caloriesBurned INTEGER NOT NULL,
            intensity TEXT NOT NULL,
            exercisesJson TEXT NOT NULL,
            notes TEXT NOT NULL,
            performedAt TEXT NOT NULL,
            updatedAt TEXT NOT NULL,
            syncStatus TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE recovery_logs (
            clientId TEXT PRIMARY KEY,
            dateKey TEXT NOT NULL,
            sleepHours REAL NOT NULL,
            waterGlasses INTEGER NOT NULL,
            energyLevel INTEGER NOT NULL,
            sorenessLevel INTEGER NOT NULL,
            readinessScore INTEGER NOT NULL,
            notes TEXT NOT NULL,
            updatedAt TEXT NOT NULL,
            syncStatus TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE fitness_goals (
            clientId TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            unit TEXT NOT NULL,
            targetValue REAL NOT NULL,
            currentValue REAL NOT NULL,
            isCompleted INTEGER NOT NULL,
            deadline TEXT,
            updatedAt TEXT NOT NULL,
            syncStatus TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE sync_queue (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            entityType TEXT NOT NULL,
            action TEXT NOT NULL,
            clientId TEXT NOT NULL,
            payloadJson TEXT NOT NULL,
            createdAt TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // ==================== WORKOUTS ====================

  Future<List<WorkoutModel>> getWorkouts() async {
    final db = await database;
    final rows = await db.query('workouts', orderBy: 'performedAt DESC');
    return rows.map(WorkoutModel.fromDbMap).toList();
  }

  Future<void> upsertWorkout(WorkoutModel workout) async {
    final db = await database;
    await db.insert(
      'workouts',
      workout.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteWorkoutLocal(String clientId) async {
    final db = await database;
    await db.delete('workouts', where: 'clientId = ?', whereArgs: [clientId]);
  }

  Future<void> mergeRemoteWorkouts(List<WorkoutModel> remoteList) async {
    final db = await database;
    final pendingIds = await _getPendingClientIds('workout');
    await db.transaction((txn) async {
      await txn.delete('workouts', where: "syncStatus = 'synced'");
      for (final item in remoteList) {
        if (!pendingIds.contains(item.clientId)) {
          await txn.insert(
            'workouts',
            item.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  // ==================== RECOVERY LOGS ====================

  Future<List<RecoveryLogModel>> getRecoveryLogs() async {
    final db = await database;
    final rows = await db.query('recovery_logs', orderBy: 'dateKey DESC');
    return rows.map(RecoveryLogModel.fromDbMap).toList();
  }

  Future<void> upsertRecoveryLog(RecoveryLogModel log) async {
    final db = await database;
    await db.insert(
      'recovery_logs',
      log.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteRecoveryLogLocal(String clientId) async {
    final db = await database;
    await db.delete('recovery_logs', where: 'clientId = ?', whereArgs: [clientId]);
  }

  Future<void> mergeRemoteRecoveryLogs(List<RecoveryLogModel> remoteList) async {
    final db = await database;
    final pendingIds = await _getPendingClientIds('recovery');
    await db.transaction((txn) async {
      await txn.delete('recovery_logs', where: "syncStatus = 'synced'");
      for (final item in remoteList) {
        if (!pendingIds.contains(item.clientId)) {
          await txn.insert(
            'recovery_logs',
            item.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  // ==================== FITNESS GOALS ====================

  Future<List<FitnessGoalModel>> getGoals() async {
    final db = await database;
    final rows = await db.query('fitness_goals', orderBy: 'updatedAt DESC');
    return rows.map(FitnessGoalModel.fromDbMap).toList();
  }

  Future<void> upsertGoal(FitnessGoalModel goal) async {
    final db = await database;
    await db.insert(
      'fitness_goals',
      goal.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteGoalLocal(String clientId) async {
    final db = await database;
    await db.delete('fitness_goals', where: 'clientId = ?', whereArgs: [clientId]);
  }

  Future<void> mergeRemoteGoals(List<FitnessGoalModel> remoteList) async {
    final db = await database;
    final pendingIds = await _getPendingClientIds('goal');
    await db.transaction((txn) async {
      await txn.delete('fitness_goals', where: "syncStatus = 'synced'");
      for (final item in remoteList) {
        if (!pendingIds.contains(item.clientId)) {
          await txn.insert(
            'fitness_goals',
            item.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  // ==================== SYNC QUEUE ====================

  Future<Set<String>> _getPendingClientIds(String entityType) async {
    final db = await database;
    final rows = await db.query(
      'sync_queue',
      columns: ['clientId'],
      where: 'entityType = ?',
      whereArgs: [entityType],
    );
    return rows.map((r) => r['clientId'] as String).toSet();
  }

  Future<void> enqueueOperation({
    required String entityType,
    required String action,
    required String clientId,
    Map<String, dynamic>? payload,
  }) async {
    final db = await database;
    final existing = await db.query(
      'sync_queue',
      where: 'entityType = ? AND clientId = ?',
      whereArgs: [entityType, clientId],
    );

    final encodedPayload = jsonEncode(payload ?? {});

    if (action == 'delete') {
      final hadPendingCreate = existing.any((e) => e['action'] == 'create');
      await db.delete(
        'sync_queue',
        where: 'entityType = ? AND clientId = ?',
        whereArgs: [entityType, clientId],
      );
      // If it was created offline and never sent to server, then no delete request needed
      if (!hadPendingCreate) {
        await db.insert('sync_queue', {
          'entityType': entityType,
          'action': 'delete',
          'clientId': clientId,
          'payloadJson': '{}',
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        });
      }
      return;
    }

    if (action == 'update' && existing.isNotEmpty) {
      // Update the existing queued create or update payload in place
      final rowId = existing.first['id'] as int;
      await db.update(
        'sync_queue',
        {
          'payloadJson': encodedPayload,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [rowId],
      );
      return;
    }

    await db.insert('sync_queue', {
      'entityType': entityType,
      'action': action,
      'clientId': clientId,
      'payloadJson': encodedPayload,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<List<SyncQueueItem>> getSyncQueue() async {
    final db = await database;
    final rows = await db.query('sync_queue', orderBy: 'id ASC');
    return rows.map(SyncQueueItem.fromMap).toList();
  }

  Future<int> getPendingSyncCount() async {
    final db = await database;
    final res = await db.rawQuery('SELECT COUNT(*) as cnt FROM sync_queue');
    return Sqflite.firstIntValue(res) ?? 0;
  }

  Future<void> removeSyncQueueItem(int id) async {
    final db = await database;
    await db.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('workouts');
    await db.delete('recovery_logs');
    await db.delete('fitness_goals');
    await db.delete('sync_queue');
  }
}