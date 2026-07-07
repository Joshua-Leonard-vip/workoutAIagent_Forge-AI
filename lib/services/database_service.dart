import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/user_profile.dart';
import '../models/training_plan.dart';
import '../models/daily_log.dart';
import '../models/meal_record.dart';

class DatabaseService {
  static Database? _db;
  static DatabaseService? _instance;

  DatabaseService._();

  factory DatabaseService() {
    _instance ??= DatabaseService._();
    return _instance!;
  }

  Future<Database> get database async {
    _db ??= await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'workout_app.db');
    return openDatabase(path, version: 3, onCreate: _onCreate, onUpgrade: _onUpgrade);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE user_profiles (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        gender TEXT NOT NULL,
        birthDate TEXT NOT NULL,
        height REAL NOT NULL,
        weight REAL NOT NULL,
        targetWeight REAL,
        fitnessGoal TEXT NOT NULL,
        activityLevel TEXT NOT NULL,
        apiKey TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE body_measurements (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        date TEXT NOT NULL,
        neck REAL, shoulders REAL, chest REAL,
        bicepLeft REAL, bicepRight REAL,
        forearmLeft REAL, forearmRight REAL,
        waist REAL, hip REAL,
        thighLeft REAL, thighRight REAL,
        calfLeft REAL, calfRight REAL,
        FOREIGN KEY (userId) REFERENCES user_profiles(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE training_plans (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        name TEXT NOT NULL,
        goal TEXT NOT NULL,
        weeks INTEGER NOT NULL,
        daysPerWeek INTEGER NOT NULL,
        aiGeneratedRaw TEXT,
        createdAt TEXT NOT NULL,
        isActive INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (userId) REFERENCES user_profiles(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE training_days (
        id TEXT PRIMARY KEY,
        planId TEXT NOT NULL,
        dayOfWeek INTEGER NOT NULL,
        name TEXT NOT NULL,
        FOREIGN KEY (planId) REFERENCES training_plans(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE planned_exercises (
        id TEXT PRIMARY KEY,
        trainingDayId TEXT NOT NULL,
        name TEXT NOT NULL,
        sets INTEGER NOT NULL,
        reps TEXT NOT NULL,
        restSeconds INTEGER DEFAULT 60,
        notes TEXT,
        muscleGroup TEXT NOT NULL,
        orderIndex INTEGER NOT NULL,
        FOREIGN KEY (trainingDayId) REFERENCES training_days(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE daily_logs (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        date TEXT NOT NULL,
        trainingCompleted INTEGER DEFAULT 0,
        waterIntake REAL DEFAULT 0,
        sleepHours REAL DEFAULT 0,
        sleepQuality INTEGER DEFAULT 3,
        bodyWeight REAL,
        notes TEXT,
        mood INTEGER,
        UNIQUE(userId, date)
      )
    ''');

    await db.execute('''
      CREATE TABLE completed_exercises (
        id TEXT PRIMARY KEY,
        dailyLogId TEXT NOT NULL,
        exerciseName TEXT NOT NULL,
        muscleGroup TEXT DEFAULT '',
        completed INTEGER DEFAULT 1,
        FOREIGN KEY (dailyLogId) REFERENCES daily_logs(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE set_records (
        id TEXT PRIMARY KEY,
        completedExerciseId TEXT NOT NULL,
        setNumber INTEGER NOT NULL,
        reps INTEGER NOT NULL,
        weight REAL NOT NULL,
        FOREIGN KEY (completedExerciseId) REFERENCES completed_exercises(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE meal_records (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        date TEXT NOT NULL,
        mealType TEXT NOT NULL,
        photoPath TEXT,
        totalCalories REAL,
        totalProtein REAL,
        totalCarbs REAL,
        totalFat REAL,
        aiAnalysisRaw TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE food_items (
        id TEXT PRIMARY KEY,
        mealRecordId TEXT NOT NULL,
        name TEXT NOT NULL,
        amount REAL NOT NULL,
        calories REAL,
        protein REAL,
        carbs REAL,
        fat REAL,
        fiber REAL,
        FOREIGN KEY (mealRecordId) REFERENCES meal_records(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE supplements (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        name TEXT NOT NULL,
        dosage TEXT NOT NULL,
        frequency TEXT DEFAULT '每日',
        reason TEXT DEFAULT '',
        isAiRecommended INTEGER DEFAULT 0,
        isActive INTEGER DEFAULT 1,
        createdAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE user_profiles ADD COLUMN apiKey TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE user_profiles ADD COLUMN doubaoApiKey TEXT');
    }
  }

  // ===================== User Profile =====================

  Future<UserProfile?> getUserProfile() async {
    final db = await database;
    final maps = await db.query('user_profiles', limit: 1);
    if (maps.isEmpty) return null;
    return UserProfile.fromMap(maps.first);
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    final db = await database;
    await db.insert('user_profiles', profile.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateUserProfile(UserProfile profile) async {
    final db = await database;
    await db.update('user_profiles', profile.toMap(),
        where: 'id = ?', whereArgs: [profile.id]);
  }

  // ===================== Body Measurements =====================

  Future<void> saveMeasurements(BodyMeasurements m) async {
    final db = await database;
    await db.insert('body_measurements', m.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<BodyMeasurements>> getMeasurementHistory(String userId) async {
    final db = await database;
    final maps = await db.query('body_measurements',
        where: 'userId = ?',
        whereArgs: [userId],
        orderBy: 'date DESC');
    return maps.map((m) => BodyMeasurements.fromMap(m)).toList();
  }

  Future<BodyMeasurements?> getLatestMeasurements(String userId) async {
    final db = await database;
    final maps = await db.query('body_measurements',
        where: 'userId = ?',
        whereArgs: [userId],
        orderBy: 'date DESC',
        limit: 1);
    if (maps.isEmpty) return null;
    return BodyMeasurements.fromMap(maps.first);
  }

  // ===================== Training Plans =====================

  Future<void> saveTrainingPlan(TrainingPlan plan) async {
    final db = await database;
    await db.insert('training_plans', plan.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    for (final day in plan.trainingDays) {
      await db.insert('training_days', day.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
      for (final ex in day.exercises) {
        await db.insert('planned_exercises', ex.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
  }

  Future<void> deactivateAllPlans(String userId) async {
    final db = await database;
    await db.update('training_plans', {'isActive': 0},
        where: 'userId = ?', whereArgs: [userId]);
  }

  // ===================== Edit Training Day =====================

  Future<void> updateTrainingDayName(String dayId, String newName) async {
    final db = await database;
    await db.update('training_days', {'name': newName},
        where: 'id = ?', whereArgs: [dayId]);
  }

  Future<void> deleteExercise(String exerciseId) async {
    final db = await database;
    await db.delete('planned_exercises', where: 'id = ?', whereArgs: [exerciseId]);
    await db.delete('set_records', where: 'completedExerciseId = ?', whereArgs: [exerciseId]);
  }

  Future<String> insertExercise(PlannedExercise ex) async {
    final db = await database;
    return await db.insert('planned_exercises', ex.toMap()) as String;
  }

  Future<void> updateExercise(PlannedExercise ex) async {
    final db = await database;
    await db.update('planned_exercises', ex.toMap(),
        where: 'id = ?', whereArgs: [ex.id]);
  }

  Future<void> reorderExercises(String trainingDayId, List<String> exerciseIds) async {
    final db = await database;
    for (int i = 0; i < exerciseIds.length; i++) {
      await db.update('planned_exercises', {'orderIndex': i},
          where: 'id = ?', whereArgs: [exerciseIds[i]]);
    }
  }

  Future<TrainingPlan?> getActivePlan(String userId) async {
    final db = await database;
    final maps = await db.query('training_plans',
        where: 'userId = ? AND isActive = 1',
        whereArgs: [userId],
        limit: 1);
    if (maps.isEmpty) return null;

    final planMap = maps.first;
    final dayMaps = await db.query('training_days',
        where: 'planId = ?', whereArgs: [planMap['id']], orderBy: 'dayOfWeek');

    final trainingDays = <TrainingDay>[];
    for (final dm in dayMaps) {
      final exMaps = await db.query('planned_exercises',
          where: 'trainingDayId = ?',
          whereArgs: [dm['id']],
          orderBy: 'orderIndex');
      final exercises =
          exMaps.map((e) => PlannedExercise.fromMap(e)).toList();
      trainingDays.add(TrainingDay(
        id: dm['id'] as String?,
        planId: dm['planId'] as String,
        dayOfWeek: dm['dayOfWeek'] as int,
        name: dm['name'] as String,
        exercises: exercises,
      ));
    }

    return TrainingPlan(
      id: planMap['id'] as String?,
      userId: planMap['userId'] as String,
      name: planMap['name'] as String,
      goal: planMap['goal'] as String,
      weeks: planMap['weeks'] as int,
      daysPerWeek: planMap['daysPerWeek'] as int,
      aiGeneratedRaw: planMap['aiGeneratedRaw'] as String?,
      createdAt: DateTime.parse(planMap['createdAt'] as String),
      isActive: planMap['isActive'] == 1,
      trainingDays: trainingDays,
    );
  }

  // ===================== Daily Logs =====================

  Future<DailyLog?> getDailyLog(String userId, DateTime date) async {
    final db = await database;
    final dateStr = date.toIso8601String().substring(0, 10);
    final maps = await db.query('daily_logs',
        where: 'userId = ? AND date = ?',
        whereArgs: [userId, dateStr],
        limit: 1);
    if (maps.isEmpty) return null;

    final log = DailyLog.fromMap(maps.first);
    if (log.id != null) {
      final exMaps = await db.query('completed_exercises',
          where: 'dailyLogId = ?', whereArgs: [log.id]);
      final exercises = <CompletedExercise>[];
      for (final em in exMaps) {
        final setMaps = await db.query('set_records',
            where: 'completedExerciseId = ?',
            whereArgs: [em['id']],
            orderBy: 'setNumber');
        final sets = setMaps.map((s) => SetRecord.fromMap(s)).toList();
        exercises.add(CompletedExercise(
          id: em['id'] as String?,
          dailyLogId: em['dailyLogId'] as String,
          exerciseName: em['exerciseName'] as String,
          muscleGroup: em['muscleGroup'] as String,
          completed: em['completed'] == 1,
          sets: sets,
        ));
      }
      return DailyLog(
        id: log.id,
        userId: log.userId,
        date: log.date,
        trainingCompleted: log.trainingCompleted,
        waterIntake: log.waterIntake,
        sleepHours: log.sleepHours,
        sleepQuality: log.sleepQuality,
        bodyWeight: log.bodyWeight,
        notes: log.notes,
        mood: log.mood,
        exercises: exercises,
      );
    }
    return log;
  }

  Future<void> saveDailyLog(DailyLog log) async {
    final db = await database;
    await db.insert('daily_logs', log.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);

    if (log.id != null) {
      // delete old exercises and re-save
      await db.delete('completed_exercises',
          where: 'dailyLogId = ?', whereArgs: [log.id]);
      for (final ex in log.exercises) {
        await db.insert('completed_exercises', ex.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
        for (final s in ex.sets) {
          await db.insert('set_records', s.toMap(),
              conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    }
  }

  // Save just the daily log record, exercises handled separately
  Future<String> upsertDailyLogBase(DailyLog log) async {
    final db = await database;
    final dateStr = log.date.toIso8601String().substring(0, 10);
    final existing = await db.query('daily_logs',
        where: 'userId = ? AND date = ?',
        whereArgs: [log.userId, dateStr]);
    if (existing.isNotEmpty) {
      await db.update('daily_logs', log.toMap(),
          where: 'id = ?', whereArgs: [existing.first['id']]);
      return existing.first['id'] as String;
    } else {
      return await db.insert('daily_logs', log.toMap()) as String;
    }
  }

  Future<void> saveCompletedExercise(CompletedExercise ex) async {
    final db = await database;
    await db.insert('completed_exercises', ex.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    for (final s in ex.sets) {
      await db.insert('set_records', s.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<int> getStreakDays(String userId) async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT date FROM daily_logs
      WHERE userId = ? AND trainingCompleted = 1
      ORDER BY date DESC
    ''', [userId]);

    if (maps.isEmpty) return 0;

    int streak = 0;
    DateTime checkDate = DateTime.now().subtract(const Duration(days: 1));
    // Check if today is included
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final todayDone = maps.any((m) => m['date'] == todayStr);

    final dates =
        maps.map((m) => DateTime.parse(m['date'] as String)).toList();
    dates.sort((a, b) => b.compareTo(a));

    if (todayDone) {
      streak = 1;
      checkDate = DateTime.now();
    }

    for (final d in dates) {
      final diff = checkDate.difference(d).inDays;
      if (diff == 0) continue;
      if (diff == 1) {
        streak++;
        checkDate = d;
      } else {
        break;
      }
    }
    return streak;
  }

  // ===================== Meal Records =====================

  Future<void> saveMealRecord(MealRecord meal) async {
    final db = await database;
    await db.insert('meal_records', meal.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    if (meal.id != null) {
      await db.delete('food_items',
          where: 'mealRecordId = ?', whereArgs: [meal.id]);
      for (final item in meal.foodItems) {
        await db.insert('food_items', item.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
  }

  Future<List<MealRecord>> getMealRecords(
      String userId, DateTime date) async {
    final db = await database;
    final dateStr = date.toIso8601String().substring(0, 10);
    final maps = await db.query('meal_records',
        where: 'userId = ? AND date = ?',
        whereArgs: [userId, dateStr],
        orderBy: 'mealType');
    final meals = <MealRecord>[];
    for (final m in maps) {
      final items = await db.query('food_items',
          where: 'mealRecordId = ?', whereArgs: [m['id']]);
      meals.add(MealRecord(
        id: m['id'] as String?,
        userId: m['userId'] as String,
        date: DateTime.parse(m['date'] as String),
        mealType:
            MealType.values.firstWhere((e) => e.name == m['mealType']),
        photoPath: m['photoPath'] as String?,
        totalCalories: (m['totalCalories'] as num?)?.toDouble(),
        totalProtein: (m['totalProtein'] as num?)?.toDouble(),
        totalCarbs: (m['totalCarbs'] as num?)?.toDouble(),
        totalFat: (m['totalFat'] as num?)?.toDouble(),
        aiAnalysisRaw: m['aiAnalysisRaw'] as String?,
        foodItems: items.map((i) => FoodItem.fromMap(i)).toList(),
      ));
    }
    return meals;
  }

  Future<Map<String, double>> getDailyNutrition(
      String userId, DateTime date) async {
    final meals = await getMealRecords(userId, date);
    double cal = 0, protein = 0, carbs = 0, fat = 0;
    for (final m in meals) {
      cal += m.totalCalories ?? 0;
      protein += m.totalProtein ?? 0;
      carbs += m.totalCarbs ?? 0;
      fat += m.totalFat ?? 0;
    }
    return {'calories': cal, 'protein': protein, 'carbs': carbs, 'fat': fat};
  }

  // ===================== Supplements =====================

  Future<void> saveSupplement(Supplement sup) async {
    final db = await database;
    await db.insert('supplements', sup.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Supplement>> getSupplements(String userId) async {
    final db = await database;
    final maps = await db.query('supplements',
        where: 'userId = ? AND isActive = 1',
        whereArgs: [userId],
        orderBy: 'createdAt DESC');
    return maps.map((m) => Supplement.fromMap(m)).toList();
  }

  Future<void> deleteSupplement(String id) async {
    final db = await database;
    await db.update('supplements', {'isActive': 0},
        where: 'id = ?', whereArgs: [id]);
  }

  // ===================== Aggregation =====================

  Future<List<DailyLog>> getLogsInRange(
      String userId, DateTime start, DateTime end) async {
    final db = await database;
    final maps = await db.query('daily_logs',
        where: 'userId = ? AND date >= ? AND date <= ?',
        whereArgs: [
          userId,
          start.toIso8601String().substring(0, 10),
          end.toIso8601String().substring(0, 10)
        ],
        orderBy: 'date ASC');
    return maps.map((m) => DailyLog.fromMap(m)).toList();
  }

  Future<List<MealRecord>> getMealsInRange(
      String userId, DateTime start, DateTime end) async {
    final db = await database;
    final maps = await db.query('meal_records',
        where: 'userId = ? AND date >= ? AND date <= ?',
        whereArgs: [
          userId,
          start.toIso8601String().substring(0, 10),
          end.toIso8601String().substring(0, 10)
        ],
        orderBy: 'date ASC, mealType ASC');
    final meals = <MealRecord>[];
    for (final m in maps) {
      final items = await db.query('food_items',
          where: 'mealRecordId = ?', whereArgs: [m['id']]);
      meals.add(MealRecord(
        id: m['id'] as String?,
        userId: m['userId'] as String,
        date: DateTime.parse(m['date'] as String),
        mealType:
            MealType.values.firstWhere((e) => e.name == m['mealType']),
        photoPath: m['photoPath'] as String?,
        totalCalories: (m['totalCalories'] as num?)?.toDouble(),
        totalProtein: (m['totalProtein'] as num?)?.toDouble(),
        totalCarbs: (m['totalCarbs'] as num?)?.toDouble(),
        totalFat: (m['totalFat'] as num?)?.toDouble(),
        foodItems: items.map((i) => FoodItem.fromMap(i)).toList(),
      ));
    }
    return meals;
  }
}
