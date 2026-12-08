class FitnessGoalModel {
  final String clientId;
  final String title;
  final String unit;
  final double targetValue;
  final double currentValue;
  final bool isCompleted;
  final DateTime? deadline;
  final DateTime updatedAt;
  final String syncStatus;

  FitnessGoalModel({
    required this.clientId,
    required this.title,
    required this.unit,
    required this.targetValue,
    this.currentValue = 0,
    this.isCompleted = false,
    this.deadline,
    required this.updatedAt,
    this.syncStatus = 'synced',
  });

  double get progressRatio {
    if (targetValue <= 0) return 0;
    return (currentValue / targetValue).clamp(0.0, 1.0);
  }

  factory FitnessGoalModel.fromApiJson(Map<String, dynamic> json) {
    return FitnessGoalModel(
      clientId: json['clientId'] ?? '',
      title: json['title'] ?? '',
      unit: json['unit'] ?? '',
      targetValue: (json['targetValue'] as num?)?.toDouble() ?? 1.0,
      currentValue: (json['currentValue'] as num?)?.toDouble() ?? 0.0,
      isCompleted: json['isCompleted'] == true,
      deadline: json['deadline'] != null
          ? DateTime.parse(json['deadline']).toLocal()
          : null,
      updatedAt: DateTime.parse(json['updatedAt']).toLocal(),
      syncStatus: 'synced',
    );
  }

  Map<String, dynamic> toApiJson() {
    return {
      'clientId': clientId,
      'title': title,
      'unit': unit,
      'targetValue': targetValue,
      'currentValue': currentValue,
      'isCompleted': isCompleted,
      'deadline': deadline?.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory FitnessGoalModel.fromDbMap(Map<String, dynamic> map) {
    return FitnessGoalModel(
      clientId: map['clientId'] as String,
      title: map['title'] as String,
      unit: map['unit'] as String,
      targetValue: (map['targetValue'] as num).toDouble(),
      currentValue: (map['currentValue'] as num).toDouble(),
      isCompleted: (map['isCompleted'] as int) == 1,
      deadline: map['deadline'] != null
          ? DateTime.parse(map['deadline'] as String).toLocal()
          : null,
      updatedAt: DateTime.parse(map['updatedAt'] as String).toLocal(),
      syncStatus: (map['syncStatus'] as String?) ?? 'synced',
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'clientId': clientId,
      'title': title,
      'unit': unit,
      'targetValue': targetValue,
      'currentValue': currentValue,
      'isCompleted': isCompleted ? 1 : 0,
      'deadline': deadline?.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      'syncStatus': syncStatus,
    };
  }

  FitnessGoalModel copyWith({
    String? title,
    String? unit,
    double? targetValue,
    double? currentValue,
    bool? isCompleted,
    DateTime? deadline,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return FitnessGoalModel(
      clientId: clientId,
      title: title ?? this.title,
      unit: unit ?? this.unit,
      targetValue: targetValue ?? this.targetValue,
      currentValue: currentValue ?? this.currentValue,
      isCompleted: isCompleted ?? this.isCompleted,
      deadline: deadline ?? this.deadline,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}