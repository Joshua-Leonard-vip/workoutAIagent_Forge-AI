class PlannedExercise {
  final String? id;
  final String trainingDayId;
  final String name;
  final int sets;
  final String reps;
  final int restSeconds;
  final String? notes;
  final String muscleGroup;
  final int orderIndex;

  PlannedExercise({
    this.id,
    required this.trainingDayId,
    required this.name,
    required this.sets,
    required this.reps,
    this.restSeconds = 60,
    this.notes,
    required this.muscleGroup,
    required this.orderIndex,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'trainingDayId': trainingDayId,
        'name': name,
        'sets': sets,
        'reps': reps,
        'restSeconds': restSeconds,
        'notes': notes,
        'muscleGroup': muscleGroup,
        'orderIndex': orderIndex,
      };

  factory PlannedExercise.fromMap(Map<String, dynamic> map) => PlannedExercise(
        id: map['id'],
        trainingDayId: map['trainingDayId'],
        name: map['name'],
        sets: map['sets'],
        reps: map['reps'] ?? '8-12',
        restSeconds: map['restSeconds'] ?? 60,
        notes: map['notes'],
        muscleGroup: map['muscleGroup'] ?? '',
        orderIndex: map['orderIndex'] ?? 0,
      );
}

class TrainingDay {
  final String? id;
  final String planId;
  final int dayOfWeek; // 1=Mon, 7=Sun
  final String name;
  final List<PlannedExercise> exercises;

  TrainingDay({
    this.id,
    required this.planId,
    required this.dayOfWeek,
    required this.name,
    this.exercises = const [],
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'planId': planId,
        'dayOfWeek': dayOfWeek,
        'name': name,
      };
}

class TrainingPlan {
  final String? id;
  final String userId;
  final String name;
  final String goal;
  final int weeks;
  final int daysPerWeek;
  final List<TrainingDay> trainingDays;
  final String? aiGeneratedRaw;
  final DateTime createdAt;
  final bool isActive;

  TrainingPlan({
    this.id,
    required this.userId,
    required this.name,
    required this.goal,
    required this.weeks,
    required this.daysPerWeek,
    this.trainingDays = const [],
    this.aiGeneratedRaw,
    required this.createdAt,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'name': name,
        'goal': goal,
        'weeks': weeks,
        'daysPerWeek': daysPerWeek,
        'aiGeneratedRaw': aiGeneratedRaw,
        'createdAt': createdAt.toIso8601String(),
        'isActive': isActive ? 1 : 0,
      };

  factory TrainingPlan.fromMap(Map<String, dynamic> map) => TrainingPlan(
        id: map['id'],
        userId: map['userId'],
        name: map['name'] ?? '',
        goal: map['goal'] ?? '',
        weeks: map['weeks'] ?? 4,
        daysPerWeek: map['daysPerWeek'] ?? 3,
        aiGeneratedRaw: map['aiGeneratedRaw'],
        createdAt: DateTime.parse(map['createdAt']),
        isActive: (map['isActive'] ?? 1) == 1,
      );
}
