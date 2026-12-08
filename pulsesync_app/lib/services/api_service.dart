import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../core/constants/api_constants.dart';
import '../models/fitness_goal_model.dart';
import '../models/recovery_log_model.dart';
import '../models/user_model.dart';
import '../models/workout_model.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isNetworkError;

  ApiException(
      this.message, {
        this.statusCode,
        this.isNetworkError = false,
      });

  @override
  String toString() => message;
}

class ApiService {
  static const Duration _timeout = Duration(seconds: 35);

  Map<String, String> _headers([String? token]) {
    final headers = {'Content-Type': 'application/json'};
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  dynamic _decodeBody(http.Response response) {
    if (response.body.isEmpty) return {};
    try {
      return jsonDecode(response.body);
    } catch (_) {
      throw ApiException(
        'Invalid server response.',
        statusCode: response.statusCode,
      );
    }
  }

  Future<T> _safeCall<T>(Future<T> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException(
        'No internet connection. Working in offline mode.',
        isNetworkError: true,
      );
    } on TimeoutException {
      throw ApiException(
        'Server took too long to respond. Try again or continue offline.',
        isNetworkError: true,
      );
    } on http.ClientException {
      throw ApiException(
        'Network error while reaching the server.',
        isNetworkError: true,
      );
    } catch (e) {
      throw ApiException('Unexpected error: $e');
    }
  }

  // ==================== AUTH ====================

  Future<({String token, UserModel user})> register({
    required String name,
    required String email,
    required String password,
  }) async {
    return _safeCall(() async {
      final res = await http.post(
        Uri.parse(ApiConstants.register),
        headers: _headers(),
        body: jsonEncode({'name': name, 'email': email, 'password': password}),
      );
      final data = _decodeBody(res);
      if (res.statusCode == 201) {
        return (
        token: data['token'] as String,
        user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
        );
      }
      throw ApiException(
        data['message'] ?? 'Registration failed.',
        statusCode: res.statusCode,
      );
    });
  }

  Future<({String token, UserModel user})> login({
    required String email,
    required String password,
  }) async {
    return _safeCall(() async {
      final res = await http.post(
        Uri.parse(ApiConstants.login),
        headers: _headers(),
        body: jsonEncode({'email': email, 'password': password}),
      );
      final data = _decodeBody(res);
      if (res.statusCode == 200) {
        return (
        token: data['token'] as String,
        user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
        );
      }
      throw ApiException(
        data['message'] ?? 'Invalid login credentials.',
        statusCode: res.statusCode,
      );
    });
  }

  Future<UserModel> updateProfile(
      String token, {
        required String name,
        required int dailyWaterTarget,
        required double dailySleepTarget,
        required int weeklyWorkoutTarget,
      }) async {
    return _safeCall(() async {
      final res = await http.put(
        Uri.parse(ApiConstants.profile),
        headers: _headers(token),
        body: jsonEncode({
          'name': name,
          'dailyWaterTarget': dailyWaterTarget,
          'dailySleepTarget': dailySleepTarget,
          'weeklyWorkoutTarget': weeklyWorkoutTarget,
        }),
      );
      final data = _decodeBody(res);
      if (res.statusCode == 200) {
        return UserModel.fromJson(data['user'] as Map<String, dynamic>);
      }
      throw ApiException(
        data['message'] ?? 'Failed to update profile.',
        statusCode: res.statusCode,
      );
    });
  }

  // ==================== WORKOUTS CRUD ====================

  Future<List<WorkoutModel>> getWorkouts(String token) async {
    return _safeCall(() async {
      final res = await http.get(
        Uri.parse(ApiConstants.workouts),
        headers: _headers(token),
      );
      final data = _decodeBody(res);
      if (res.statusCode == 200 && data is List) {
        return data
            .map((e) => WorkoutModel.fromApiJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      throw ApiException(
        (data is Map ? data['message'] : null) ?? 'Failed to load workouts.',
        statusCode: res.statusCode,
      );
    });
  }

  Future<WorkoutModel> createWorkout(String token, WorkoutModel workout) async {
    return _safeCall(() async {
      final res = await http.post(
        Uri.parse(ApiConstants.workouts),
        headers: _headers(token),
        body: jsonEncode(workout.toApiJson()),
      );
      final data = _decodeBody(res);
      if (res.statusCode == 200 || res.statusCode == 201) {
        return WorkoutModel.fromApiJson(Map<String, dynamic>.from(data));
      }
      throw ApiException(
        data['message'] ?? 'Failed to create workout.',
        statusCode: res.statusCode,
      );
    });
  }

  Future<WorkoutModel> updateWorkout(String token, WorkoutModel workout) async {
    return _safeCall(() async {
      final res = await http.put(
        Uri.parse('${ApiConstants.workouts}/${workout.clientId}'),
        headers: _headers(token),
        body: jsonEncode(workout.toApiJson()),
      );
      final data = _decodeBody(res);
      if (res.statusCode == 200) {
        return WorkoutModel.fromApiJson(Map<String, dynamic>.from(data));
      }
      throw ApiException(
        data['message'] ?? 'Failed to update workout.',
        statusCode: res.statusCode,
      );
    });
  }

  Future<void> deleteWorkout(String token, String clientId) async {
    return _safeCall(() async {
      final res = await http.delete(
        Uri.parse('${ApiConstants.workouts}/$clientId'),
        headers: _headers(token),
      );
      if (res.statusCode == 200) return;
      final data = _decodeBody(res);
      throw ApiException(
        data['message'] ?? 'Failed to delete workout.',
        statusCode: res.statusCode,
      );
    });
  }

  // ==================== RECOVERY LOGS CRUD ====================

  Future<List<RecoveryLogModel>> getRecoveryLogs(String token) async {
    return _safeCall(() async {
      final res = await http.get(
        Uri.parse(ApiConstants.recovery),
        headers: _headers(token),
      );
      final data = _decodeBody(res);
      if (res.statusCode == 200 && data is List) {
        return data
            .map((e) => RecoveryLogModel.fromApiJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      throw ApiException(
        (data is Map ? data['message'] : null) ?? 'Failed to load recovery logs.',
        statusCode: res.statusCode,
      );
    });
  }

  Future<RecoveryLogModel> createRecoveryLog(
      String token,
      RecoveryLogModel log,
      ) async {
    return _safeCall(() async {
      final res = await http.post(
        Uri.parse(ApiConstants.recovery),
        headers: _headers(token),
        body: jsonEncode(log.toApiJson()),
      );
      final data = _decodeBody(res);
      if (res.statusCode == 200 || res.statusCode == 201) {
        return RecoveryLogModel.fromApiJson(Map<String, dynamic>.from(data));
      }
      throw ApiException(
        data['message'] ?? 'Failed to create recovery log.',
        statusCode: res.statusCode,
      );
    });
  }

  Future<RecoveryLogModel> updateRecoveryLog(
      String token,
      RecoveryLogModel log,
      ) async {
    return _safeCall(() async {
      final res = await http.put(
        Uri.parse('${ApiConstants.recovery}/${log.clientId}'),
        headers: _headers(token),
        body: jsonEncode(log.toApiJson()),
      );
      final data = _decodeBody(res);
      if (res.statusCode == 200) {
        return RecoveryLogModel.fromApiJson(Map<String, dynamic>.from(data));
      }
      throw ApiException(
        data['message'] ?? 'Failed to update recovery log.',
        statusCode: res.statusCode,
      );
    });
  }

  Future<void> deleteRecoveryLog(String token, String clientId) async {
    return _safeCall(() async {
      final res = await http.delete(
        Uri.parse('${ApiConstants.recovery}/$clientId'),
        headers: _headers(token),
      );
      if (res.statusCode == 200) return;
      final data = _decodeBody(res);
      throw ApiException(
        data['message'] ?? 'Failed to delete recovery log.',
        statusCode: res.statusCode,
      );
    });
  }

  // ==================== GOALS CRUD ====================

  Future<List<FitnessGoalModel>> getGoals(String token) async {
    return _safeCall(() async {
      final res = await http.get(
        Uri.parse(ApiConstants.goals),
        headers: _headers(token),
      );
      final data = _decodeBody(res);
      if (res.statusCode == 200 && data is List) {
        return data
            .map((e) => FitnessGoalModel.fromApiJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      throw ApiException(
        (data is Map ? data['message'] : null) ?? 'Failed to load goals.',
        statusCode: res.statusCode,
      );
    });
  }

  Future<FitnessGoalModel> createGoal(
      String token,
      FitnessGoalModel goal,
      ) async {
    return _safeCall(() async {
      final res = await http.post(
        Uri.parse(ApiConstants.goals),
        headers: _headers(token),
        body: jsonEncode(goal.toApiJson()),
      );
      final data = _decodeBody(res);
      if (res.statusCode == 200 || res.statusCode == 201) {
        return FitnessGoalModel.fromApiJson(Map<String, dynamic>.from(data));
      }
      throw ApiException(
        data['message'] ?? 'Failed to create goal.',
        statusCode: res.statusCode,
      );
    });
  }

  Future<FitnessGoalModel> updateGoal(
      String token,
      FitnessGoalModel goal,
      ) async {
    return _safeCall(() async {
      final res = await http.put(
        Uri.parse('${ApiConstants.goals}/${goal.clientId}'),
        headers: _headers(token),
        body: jsonEncode(goal.toApiJson()),
      );
      final data = _decodeBody(res);
      if (res.statusCode == 200) {
        return FitnessGoalModel.fromApiJson(Map<String, dynamic>.from(data));
      }
      throw ApiException(
        data['message'] ?? 'Failed to update goal.',
        statusCode: res.statusCode,
      );
    });
  }

  Future<void> deleteGoal(String token, String clientId) async {
    return _safeCall(() async {
      final res = await http.delete(
        Uri.parse('${ApiConstants.goals}/$clientId'),
        headers: _headers(token),
      );
      if (res.statusCode == 200) return;
      final data = _decodeBody(res);
      throw ApiException(
        data['message'] ?? 'Failed to delete goal.',
        statusCode: res.statusCode,
      );
    });
  }
}