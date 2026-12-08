class ApiConstants {
  static const String baseUrl = 'https://pulsesync-api-8edh.onrender.com/api';

  // Auth endpoints
  static const String register = '$baseUrl/auth/register';
  static const String login = '$baseUrl/auth/login';
  static const String me = '$baseUrl/auth/me';
  static const String profile = '$baseUrl/auth/profile';

  // CRUD resource endpoints
  static const String workouts = '$baseUrl/workouts';
  static const String recovery = '$baseUrl/recovery';
  static const String goals = '$baseUrl/goals';
  static const String health = '$baseUrl/health';
}