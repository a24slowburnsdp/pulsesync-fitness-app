class UserModel {
  final String id;
  final String name;
  final String email;
  final int dailyWaterTarget;
  final double dailySleepTarget;
  final int weeklyWorkoutTarget;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.dailyWaterTarget = 8,
    this.dailySleepTarget = 8.0,
    this.weeklyWorkoutTarget = 4,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      dailyWaterTarget: (json['dailyWaterTarget'] as num?)?.toInt() ?? 8,
      dailySleepTarget: (json['dailySleepTarget'] as num?)?.toDouble() ?? 8.0,
      weeklyWorkoutTarget: (json['weeklyWorkoutTarget'] as num?)?.toInt() ?? 4,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'dailyWaterTarget': dailyWaterTarget,
      'dailySleepTarget': dailySleepTarget,
      'weeklyWorkoutTarget': weeklyWorkoutTarget,
    };
  }

  UserModel copyWith({
    String? name,
    int? dailyWaterTarget,
    double? dailySleepTarget,
    int? weeklyWorkoutTarget,
  }) {
    return UserModel(
      id: id,
      name: name ?? this.name,
      email: email,
      dailyWaterTarget: dailyWaterTarget ?? this.dailyWaterTarget,
      dailySleepTarget: dailySleepTarget ?? this.dailySleepTarget,
      weeklyWorkoutTarget: weeklyWorkoutTarget ?? this.weeklyWorkoutTarget,
    );
  }
}