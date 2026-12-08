class RecoveryLogModel {
  final String clientId;
  final String dateKey;
  final double sleepHours;
  final int waterGlasses;
  final int energyLevel; // 1 to 5
  final int sorenessLevel; // 1 to 5
  final int readinessScore; // 0 to 100
  final String notes;
  final DateTime updatedAt;
  final String syncStatus; // synced/pending_create/pending_update

  RecoveryLogModel({
    required this.clientId,
    required this.dateKey,
    required this.sleepHours,
    required this.waterGlasses,
    required this.energyLevel,
    required this.sorenessLevel,
    required this.readinessScore,
    this.notes = '',
    required this.updatedAt,
    this.syncStatus = 'synced',
  });

  /// Calculate a readiness score from sleep, hydration, energy, and soreness (0 to 100)
  static int computeReadinessScore({
    required double sleepHours,
    required int waterGlasses,
    required int energyLevel,
    required int sorenessLevel,
    double sleepTarget = 8.0,
    int waterTarget = 8,
  }) {
    final sleepRatio = (sleepHours / sleepTarget).clamp(0.0, 1.0);
    final waterRatio = (waterGlasses / waterTarget).clamp(0.0, 1.0);
    final energyRatio = ((energyLevel - 1) / 4.0).clamp(0.0, 1.0);
    final freshnessRatio = ((5 - sorenessLevel) / 4.0).clamp(0.0, 1.0);

    final score = (sleepRatio * 35) +
        (energyRatio * 30) +
        (freshnessRatio * 20) +
        (waterRatio * 15);
    return score.round().clamp(0, 100);
  }

  String get recommendationLabel {
    if (readinessScore >= 75) return 'Push Hard (High Intensity)';
    if (readinessScore >= 45) return 'Steady Pace (Moderate)';
    return 'Active Recovery (Light Mobility)';
  }

  factory RecoveryLogModel.fromApiJson(Map<String, dynamic> json) {
    return RecoveryLogModel(
      clientId: json['clientId'] ?? '',
      dateKey: json['dateKey'] ?? '',
      sleepHours: (json['sleepHours'] as num?)?.toDouble() ?? 7.0,
      waterGlasses: (json['waterGlasses'] as num?)?.toInt() ?? 0,
      energyLevel: (json['energyLevel'] as num?)?.toInt() ?? 3,
      sorenessLevel: (json['sorenessLevel'] as num?)?.toInt() ?? 2,
      readinessScore: (json['readinessScore'] as num?)?.toInt() ?? 70,
      notes: json['notes'] ?? '',
      updatedAt: DateTime.parse(json['updatedAt']).toLocal(),
      syncStatus: 'synced',
    );
  }

  Map<String, dynamic> toApiJson() {
    return {
      'clientId': clientId,
      'dateKey': dateKey,
      'sleepHours': sleepHours,
      'waterGlasses': waterGlasses,
      'energyLevel': energyLevel,
      'sorenessLevel': sorenessLevel,
      'readinessScore': readinessScore,
      'notes': notes,
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory RecoveryLogModel.fromDbMap(Map<String, dynamic> map) {
    return RecoveryLogModel(
      clientId: map['clientId'] as String,
      dateKey: map['dateKey'] as String,
      sleepHours: (map['sleepHours'] as num).toDouble(),
      waterGlasses: (map['waterGlasses'] as num).toInt(),
      energyLevel: (map['energyLevel'] as num).toInt(),
      sorenessLevel: (map['sorenessLevel'] as num).toInt(),
      readinessScore: (map['readinessScore'] as num).toInt(),
      notes: (map['notes'] as String?) ?? '',
      updatedAt: DateTime.parse(map['updatedAt'] as String).toLocal(),
      syncStatus: (map['syncStatus'] as String?) ?? 'synced',
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'clientId': clientId,
      'dateKey': dateKey,
      'sleepHours': sleepHours,
      'waterGlasses': waterGlasses,
      'energyLevel': energyLevel,
      'sorenessLevel': sorenessLevel,
      'readinessScore': readinessScore,
      'notes': notes,
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      'syncStatus': syncStatus,
    };
  }

  RecoveryLogModel copyWith({
    double? sleepHours,
    int? waterGlasses,
    int? energyLevel,
    int? sorenessLevel,
    int? readinessScore,
    String? notes,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return RecoveryLogModel(
      clientId: clientId,
      dateKey: dateKey,
      sleepHours: sleepHours ?? this.sleepHours,
      waterGlasses: waterGlasses ?? this.waterGlasses,
      energyLevel: energyLevel ?? this.energyLevel,
      sorenessLevel: sorenessLevel ?? this.sorenessLevel,
      readinessScore: readinessScore ?? this.readinessScore,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}