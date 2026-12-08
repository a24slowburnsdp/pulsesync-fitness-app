import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/local_db_service.dart';
import '../services/storage_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _apiService;
  final StorageService _storageService;
  final LocalDbService _localDbService;

  AuthProvider(
      this._apiService,
      this._storageService,
      this._localDbService,
      );

  UserModel? _user;
  String? _token;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  UserModel? get user => _user;
  String? get token => _token;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _token != null && _user != null;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Restore saved session
  Future<void> tryAutoLogin() async {
    _token = await _storageService.getToken();
    _user = await _storageService.getUser();
    _isInitialized = true;
    notifyListeners();
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _apiService.login(email: email, password: password);
      _token = result.token;
      _user = result.user;
      await _storageService.saveAuth(result.token, result.user);
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _apiService.register(
        name: name,
        email: email,
        password: password,
      );
      _token = result.token;
      _user = result.user;
      await _storageService.saveAuth(result.token, result.user);
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProfile({
    required String name,
    required int dailyWaterTarget,
    required double dailySleepTarget,
    required int weeklyWorkoutTarget,
  }) async {
    if (_token == null) return false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _apiService.updateProfile(
        _token!,
        name: name,
        dailyWaterTarget: dailyWaterTarget,
        dailySleepTarget: dailySleepTarget,
        weeklyWorkoutTarget: weeklyWorkoutTarget,
      );
      _user = updated;
      await _storageService.saveUser(updated);
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _token = null;
    _user = null;
    _errorMessage = null;
    await _storageService.clearAuth();
    await _localDbService.clearAllData();
    notifyListeners();
  }
}