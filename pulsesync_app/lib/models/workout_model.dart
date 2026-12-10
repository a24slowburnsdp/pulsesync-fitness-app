import 'dart:convert';

class ExerciseItem {
  final String name;
  final int sets;
  final int reps;
  final bool isCompleted;

  ExerciseItem({
    required this.name,
    this.sets = 3,
    this.reps = 10,
    this.isCompleted = false,
  });

  factory ExerciseItem.fromJson(Map<String, dynamic> json) {
    return ExerciseItem(
      name: json['name'] ?? '',
      sets: (json['sets'] as num?)?.toInt() ?? 3,
      reps: (json['reps'] as num?)?.toInt() ?? 10,
      isCompleted: json['isCompleted'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'sets': sets,
      'reps': reps,
      'isCompleted': isCompleted,
    };
  }
  ExerciseItem copyWith({bool? isCompleted}) {
    return ExerciseItem(
      name: name,
      sets: sets,
      reps: reps,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class WorkoutModel {
  final String clientId;
  final String title;
  final String category; // strength / cardio / flexibility / HIIT / recovery
  final int durationMinutes;
  final int caloriesBurned;
  final String intensity; // low / moderate / high
  final List<ExerciseItem> exercises;
  final String notes;
  final DateTime performedAt;
  final DateTime updatedAt;
  final String syncStatus; // synced / pending_create / pending_update

  WorkoutModel({
    required this.clientId,
    required this.title,
    required this.category,
    required this.durationMinutes,
    this.caloriesBurned = 0,
    this.intensity = 'Moderate',
    this.exercises = const [],
    this.notes = '',
    required this.performedAt,
    required this.updatedAt,
    this.syncStatus = 'synced',
  });

  factory WorkoutModel.fromApiJson(Map<String, dynamic> json) {
    final rawExercises = json['exercises'] as List<dynamic>? ?? [];
    return WorkoutModel(
      clientId: json['clientId'] ?? '',
      title: json['title'] ?? '',
      category: json['category'] ?? 'Strength',
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 30,
      caloriesBurned: (json['caloriesBurned'] as num?)?.toInt() ?? 0,
      intensity: json['intensity'] ?? 'Moderate',
      exercises: rawExercises
          .map((e) => ExerciseItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      notes: json['notes'] ?? '',
      performedAt: DateTime.parse(json['performedAt']).toLocal(),
      updatedAt: DateTime.parse(json['updatedAt']).toLocal(),
      syncStatus: 'synced',
    );
  }

  Map<String, dynamic> toApiJson() {
    return {
      'clientId': clientId,
      'title': title,
      'category': category,
      'durationMinutes': durationMinutes,
      'caloriesBurned': caloriesBurned,
      'intensity': intensity,
      'exercises': exercises.map((e) => e.toJson()).toList(),
      'notes': notes,
      'performedAt': performedAt.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory WorkoutModel.fromDbMap(Map<String, dynamic> map) {
    final decodedExercises = jsonDecode(map['exercisesJson'] ?? '[]') as List<dynamic>;
    return WorkoutModel(
      clientId: map['clientId'] as String,
      title: map['title'] as String,
      category: map['category'] as String,
      durationMinutes: (map['durationMinutes'] as num).toInt(),
      caloriesBurned: (map['caloriesBurned'] as num).toInt(),
      intensity: map['intensity'] as String,
      exercises: decodedExercises
          .map((e) => ExerciseItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      notes: (map['notes'] as String?) ?? '',
      performedAt: DateTime.parse(map['performedAt'] as String).toLocal(),
      updatedAt: DateTime.parse(map['updatedAt'] as String).toLocal(),
      syncStatus: (map['syncStatus'] as String?) ?? 'synced',
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'clientId': clientId,
      'title': title,
      'category': category,
      'durationMinutes': durationMinutes,
      'caloriesBurned': caloriesBurned,
      'intensity': intensity,
      'exercisesJson': jsonEncode(exercises.map((e) => e.toJson()).toList()),
      'notes': notes,
      'performedAt': performedAt.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      'syncStatus': syncStatus,
    };
  }

  WorkoutModel copyWith({
    String? title,
    String? category,
    int? durationMinutes,
    int? caloriesBurned,
    String? intensity,
    List<ExerciseItem>? exercises,
    String? notes,
    DateTime? performedAt,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return WorkoutModel(
      clientId: clientId,
      title: title ?? this.title,
      category: category ?? this.category,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      caloriesBurned: caloriesBurned ?? this.caloriesBurned,
      intensity: intensity ?? this.intensity,
      exercises: exercises ?? this.exercises,
      notes: notes ?? this.notes,
      performedAt: performedAt ?? this.performedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}