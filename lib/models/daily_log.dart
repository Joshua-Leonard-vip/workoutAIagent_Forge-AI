class SetRecord {
  final String? id;
  final String completedExerciseId;
  final int setNumber;
  final int reps;
  final double weight;

  SetRecord({
    this.id,
    required this.completedExerciseId,
    required this.setNumber,
    required this.reps,
    required this.weight,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'completedExerciseId': completedExerciseId,
        'setNumber': setNumber,
        'reps': reps,
        'weight': weight,
      };

  factory SetRecord.fromMap(Map<String, dynamic> map) => SetRecord(
        id: map['id'],
        completedExerciseId: map['completedExerciseId'],
        setNumber: map['setNumber'],
        reps: map['reps'],
        weight: (map['weight'] as num).toDouble(),
      );
}

class CompletedExercise {
  final String? id;
  final String dailyLogId;
  final String exerciseName;
  final String muscleGroup;
  final List<SetRecord> sets;
  final bool completed;

  CompletedExercise({
    this.id,
    required this.dailyLogId,
    required this.exerciseName,
    this.muscleGroup = '',
    this.sets = const [],
    this.completed = true,
  });

  double get totalVolume =>
      sets.fold(0, (sum, s) => sum + (s.reps * s.weight));

  Map<String, dynamic> toMap() => {
        'id': id,
        'dailyLogId': dailyLogId,
        'exerciseName': exerciseName,
        'muscleGroup': muscleGroup,
        'completed': completed ? 1 : 0,
      };

  factory CompletedExercise.fromMap(Map<String, dynamic> map) =>
      CompletedExercise(
        id: map['id'],
        dailyLogId: map['dailyLogId'],
        exerciseName: map['exerciseName'] ?? '',
        muscleGroup: map['muscleGroup'] ?? '',
        completed: (map['completed'] ?? 1) == 1,
      );
}

class DailyLog {
  final String? id;
  final String userId;
  final DateTime date;
  final bool trainingCompleted;
  final List<CompletedExercise> exercises;
  final double waterIntake; // liters
  final double sleepHours;
  final int sleepQuality; // 1-5
  final double? bodyWeight; // morning weight
  final String? notes;
  final int? mood; // 1-5

  DailyLog({
    this.id,
    required this.userId,
    required this.date,
    this.trainingCompleted = false,
    this.exercises = const [],
    this.waterIntake = 0,
    this.sleepHours = 0,
    this.sleepQuality = 3,
    this.bodyWeight,
    this.notes,
    this.mood,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'date': date.toIso8601String().substring(0, 10),
        'trainingCompleted': trainingCompleted ? 1 : 0,
        'waterIntake': waterIntake,
        'sleepHours': sleepHours,
        'sleepQuality': sleepQuality,
        'bodyWeight': bodyWeight,
        'notes': notes,
        'mood': mood,
      };

  factory DailyLog.fromMap(Map<String, dynamic> map) => DailyLog(
        id: map['id'],
        userId: map['userId'],
        date: DateTime.parse(map['date']),
        trainingCompleted: (map['trainingCompleted'] ?? 0) == 1,
        waterIntake: (map['waterIntake'] as num?)?.toDouble() ?? 0,
        sleepHours: (map['sleepHours'] as num?)?.toDouble() ?? 0,
        sleepQuality: map['sleepQuality'] ?? 3,
        bodyWeight: (map['bodyWeight'] as num?)?.toDouble(),
        notes: map['notes'],
        mood: map['mood'],
      );
}
