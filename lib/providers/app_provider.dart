import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/user_profile.dart';
import '../models/training_plan.dart';
import '../models/daily_log.dart';
import '../models/meal_record.dart';
import '../services/database_service.dart';
import '../services/ai_service.dart';
import '../services/vision_service.dart';
import '../utils/formulas.dart';
import '../utils/constants.dart';

class AppProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  final Uuid _uuid = const Uuid();

  // State
  UserProfile? _profile;
  TrainingPlan? _activePlan;
  DailyLog? _todayLog;
  List<MealRecord> _todayMeals = [];
  List<Supplement> _supplements = [];
  bool _isLoading = false;
  String? _error;
  int _streakDays = 0;

  // Getters
  UserProfile? get profile => _profile;
  TrainingPlan? get activePlan => _activePlan;
  DailyLog? get todayLog => _todayLog;
  List<MealRecord> get todayMeals => _todayMeals;
  List<Supplement> get supplements => _supplements;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get streakDays => _streakDays;
  String? get apiKey => _profile?.apiKey;
  bool get hasProfile => _profile != null;
  bool get hasPlan => _activePlan != null;

  // Computed
  TrainingDay? get todayTrainingDay {
    if (_activePlan == null) return null;
    final dow = DateTime.now().weekday; // 1=Mon
    try {
      return _activePlan!.trainingDays.firstWhere((d) => d.dayOfWeek == dow);
    } catch (_) {
      return null;
    }
  }

  Map<String, double> get todayNutrition {
    double cal = 0, protein = 0, carbs = 0, fat = 0;
    for (final m in _todayMeals) {
      cal += m.totalCalories ?? 0;
      protein += m.totalProtein ?? 0;
      carbs += m.totalCarbs ?? 0;
      fat += m.totalFat ?? 0;
    }
    return {'calories': cal, 'protein': protein, 'carbs': carbs, 'fat': fat};
  }

  double get todayWaterProgress {
    if (_todayLog == null || _profile == null) return 0;
    final target = FormulaService.waterIntakeLiter(
        _profile!.weight, _profile!.activityLevel);
    return target > 0 ? _todayLog!.waterIntake / target : 0;
  }

  // ===================== Init =====================

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();
    try {
      _profile = await _db.getUserProfile();
      if (_profile != null) {
        await _loadUserData();
      }
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadUserData() async {
    if (_profile == null) return;
    AIService.setApiKey(_profile!.apiKey);
    VisionService.setApiKey(_profile!.doubaoApiKey);
    final uid = _profile!.id;

    _activePlan = await _db.getActivePlan(uid);
    _todayLog = await _db.getDailyLog(uid, DateTime.now());
    _todayMeals = await _db.getMealRecords(uid, DateTime.now());
    _supplements = await _db.getSupplements(uid);
    _streakDays = await _db.getStreakDays(uid);

    // Load latest measurements
    final m = await _db.getLatestMeasurements(uid);
    if (m != null) {
      _profile = _profile!.copyWith(latestMeasurements: m);
    }
  }

  // ===================== Profile =====================

  Future<void> saveProfile(UserProfile profile) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _db.saveUserProfile(profile);
      _profile = profile;
      _error = null;
      await _loadUserData();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> updateProfile(UserProfile profile) async {
    await _db.updateUserProfile(profile);
    _profile = profile;
    AIService.setApiKey(profile.apiKey);
    VisionService.setApiKey(profile.doubaoApiKey);
    notifyListeners();
  }

  Future<void> saveMeasurements(BodyMeasurements m) async {
    await _db.saveMeasurements(m);
    _profile = _profile!.copyWith(latestMeasurements: m);
    await _db.updateUserProfile(_profile!);
    notifyListeners();
  }

  // ===================== Training Plan =====================

  Future<String?> generatePlan() async {
    if (_profile == null) return '请先完善个人资料';
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final raw = await AIService.generateTrainingPlan(_profile!);
      final json = _extractJson(raw);
      final data = jsonDecode(json);

      // Deactivate old plans
      await _db.deactivateAllPlans(_profile!.id);

      // Parse plan
      final planId = _uuid.v4();
      final plan = TrainingPlan(
        id: planId,
        userId: _profile!.id,
        name: data['plan_name'] ?? '训练计划',
        goal: data['goal'] ?? '',
        weeks: data['weeks'] ?? 4,
        daysPerWeek: data['days_per_week'] ?? 3,
        aiGeneratedRaw: raw,
        createdAt: DateTime.now(),
        trainingDays: (data['training_days'] as List?)?.map((d) {
              final dayId = _uuid.v4();
              final exercises = (d['exercises'] as List?)?.map((e) {
                    return PlannedExercise(
                      id: _uuid.v4(),
                      trainingDayId: dayId,
                      name: e['name'] ?? '',
                      sets: e['sets'] ?? 3,
                      reps: e['reps']?.toString() ?? '8-12',
                      restSeconds: e['rest_seconds'] ?? 60,
                      notes: e['notes'],
                      muscleGroup: e['muscle_group'] ?? '',
                      orderIndex:
                          (d['exercises'] as List).indexOf(e),
                    );
                  }).toList() ??
                  [];
              return TrainingDay(
                id: dayId,
                planId: planId,
                dayOfWeek: d['day_of_week'] ?? 1,
                name: d['name'] ?? '训练日',
                exercises: exercises,
              );
            }).toList() ??
            [],
      );

      await _db.saveTrainingPlan(plan);
      _activePlan = plan;
      _error = null;
      return null;
    } catch (e) {
      _error = '生成失败: $e';
      return _error;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ===================== Edit Training Plan =====================

  Future<void> deleteExercise(String exerciseId) async {
    await _db.deleteExercise(exerciseId);
    await _reloadPlan();
  }

  Future<void> addExercise(PlannedExercise exercise) async {
    await _db.insertExercise(exercise);
    await _reloadPlan();
  }

  Future<void> updateExercise(PlannedExercise exercise) async {
    await _db.updateExercise(exercise);
    await _reloadPlan();
  }

  Future<void> reorderExercises(String dayId, List<String> exerciseIds) async {
    await _db.reorderExercises(dayId, exerciseIds);
    await _reloadPlan();
  }

  Future<void> updateTrainingDayName(String dayId, String name) async {
    await _db.updateTrainingDayName(dayId, name);
    await _reloadPlan();
  }

  Future<void> _reloadPlan() async {
    if (_profile == null) return;
    _activePlan = await _db.getActivePlan(_profile!.id);
    notifyListeners();
  }

  /// Public wrapper for screen refresh after editing
  Future<void> reloadPlan() => _reloadPlan();

  // ===================== Daily Check-in =====================

  Future<void> loadTodayLog() async {
    if (_profile == null) return;
    _todayLog = await _db.getDailyLog(_profile!.id, DateTime.now());
    _todayMeals = await _db.getMealRecords(_profile!.id, DateTime.now());
    _streakDays = await _db.getStreakDays(_profile!.id);
    notifyListeners();
  }

  Future<void> saveTodayLog(DailyLog log) async {
    await _db.saveDailyLog(log);
    _todayLog = log;
    _streakDays = await _db.getStreakDays(_profile!.id);
    notifyListeners();
  }

  Future<void> updateWaterIntake(double liters) async {
    if (_profile == null) return;
    final today = DateTime.now();
    var log = _todayLog ??
        DailyLog(
          id: _uuid.v4(),
          userId: _profile!.id,
          date: today,
        );
    log = DailyLog(
      id: log.id,
      userId: log.userId,
      date: log.date,
      trainingCompleted: log.trainingCompleted,
      waterIntake: log.waterIntake + liters,
      sleepHours: log.sleepHours,
      sleepQuality: log.sleepQuality,
      bodyWeight: log.bodyWeight,
      notes: log.notes,
      mood: log.mood,
      exercises: log.exercises,
    );
    await _db.saveDailyLog(log);
    _todayLog = log;
    notifyListeners();
  }

  Future<void> updateSleep(double hours, int quality) async {
    if (_profile == null) return;
    final today = DateTime.now();
    var log = _todayLog ??
        DailyLog(
          id: _uuid.v4(),
          userId: _profile!.id,
          date: today,
        );
    log = DailyLog(
      id: log.id,
      userId: log.userId,
      date: log.date,
      trainingCompleted: log.trainingCompleted,
      waterIntake: log.waterIntake,
      sleepHours: hours,
      sleepQuality: quality,
      bodyWeight: log.bodyWeight,
      notes: log.notes,
      mood: log.mood,
      exercises: log.exercises,
    );
    await _db.saveDailyLog(log);
    _todayLog = log;
    notifyListeners();
  }

  Future<void> completeTraining(List<CompletedExercise> exercises) async {
    if (_profile == null) return;
    final today = DateTime.now();
    var log = _todayLog ??
        DailyLog(
          id: _uuid.v4(),
          userId: _profile!.id,
          date: today,
        );
    log = DailyLog(
      id: log.id,
      userId: log.userId,
      date: log.date,
      trainingCompleted: true,
      waterIntake: log.waterIntake,
      sleepHours: log.sleepHours,
      sleepQuality: log.sleepQuality,
      bodyWeight: log.bodyWeight,
      notes: log.notes,
      mood: log.mood,
      exercises: exercises,
    );
    await _db.saveDailyLog(log);
    _todayLog = log;
    _streakDays = await _db.getStreakDays(_profile!.id);
    notifyListeners();
  }

  // ===================== Meals =====================

  Future<void> addMeal(MealRecord meal) async {
    await _db.saveMealRecord(meal);
    _todayMeals = await _db.getMealRecords(_profile!.id, DateTime.now());
    notifyListeners();
  }

  // ===================== Supplements =====================

  Future<void> loadSupplements() async {
    if (_profile == null) return;
    _supplements = await _db.getSupplements(_profile!.id);
    notifyListeners();
  }

  Future<void> generateSupplementRecommendations() async {
    if (_profile == null) return;
    _isLoading = true;
    notifyListeners();
    try {
      final raw = await AIService.recommendSupplements(_profile!);
      final json = _extractJson(raw);
      final data = jsonDecode(json);

      for (final r in (data['recommendations'] as List? ?? [])) {
        final sup = Supplement(
          id: _uuid.v4(),
          userId: _profile!.id,
          name: r['name'] ?? '',
          dosage: r['dosage'] ?? '',
          frequency: r['frequency'] ?? '每日',
          reason: r['reason'] ?? '',
          isAiRecommended: true,
        );
        await _db.saveSupplement(sup);
      }
      _supplements = await _db.getSupplements(_profile!.id);
      _error = null;
    } catch (e) {
      _error = '补剂推荐失败: $e';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addSupplement(Supplement sup) async {
    await _db.saveSupplement(sup);
    _supplements = await _db.getSupplements(_profile!.id);
    notifyListeners();
  }

  Future<void> removeSupplement(String id) async {
    await _db.deleteSupplement(id);
    _supplements = await _db.getSupplements(_profile!.id);
    notifyListeners();
  }

  // ===================== Summary =====================

  Future<Map<String, dynamic>> getPeriodSummary(
      DateTime start, DateTime end) async {
    if (_profile == null) return {};
    final logs = await _db.getLogsInRange(_profile!.id, start, end);
    final meals = await _db.getMealsInRange(_profile!.id, start, end);

    int trainingDays = logs.where((l) => l.trainingCompleted).length;
    double totalWater = logs.fold(0, (s, l) => s + l.waterIntake);
    double avgSleep =
        logs.isEmpty ? 0 : logs.fold(0.0, (s, l) => s + l.sleepHours) /
            logs.length;
    double totalCal = meals.fold(0.0, (s, m) => s + (m.totalCalories ?? 0));
    double totalProtein =
        meals.fold(0.0, (s, m) => s + (m.totalProtein ?? 0));
    double totalCarbs = meals.fold(0.0, (s, m) => s + (m.totalCarbs ?? 0));
    double totalFat = meals.fold(0.0, (s, m) => s + (m.totalFat ?? 0));

    return {
      'total_days': end.difference(start).inDays + 1,
      'training_days': trainingDays,
      'total_water': totalWater,
      'avg_sleep': avgSleep,
      'total_calories': totalCal,
      'total_protein': totalProtein,
      'total_carbs': totalCarbs,
      'total_fat': totalFat,
    };
  }

  Future<String> generateAISummary(String period) async {
    if (_profile == null) return '';
    DateTime start, end;
    final now = DateTime.now();
    switch (period) {
      case 'daily':
        start = now;
        end = now;
        break;
      case 'weekly':
        start = now.subtract(Duration(days: now.weekday - 1));
        end = start.add(const Duration(days: 6));
        break;
      case 'monthly':
        start = DateTime(now.year, now.month, 1);
        end = DateTime(now.year, now.month + 1, 0);
        break;
      case 'yearly':
        start = DateTime(now.year, 1, 1);
        end = DateTime(now.year, 12, 31);
        break;
      default:
        start = now.subtract(const Duration(days: 7));
        end = now;
    }
    final stats = await getPeriodSummary(start, end);
    return AIService.generateSummary(
      profile: _profile!,
      period: period,
      stats: stats,
    );
  }

  // ===================== Health Report =====================

  Map<String, dynamic> getHealthReport() {
    if (_profile == null) return {};
    return FormulaService.fullReport(_profile!);
  }

  // ===================== Formatters =====================

  String formatGoal() =>
      AppConstants.goalLabels[_profile?.fitnessGoal] ?? '';
  String formatActivity() =>
      AppConstants.activityLabels[_profile?.activityLevel] ?? '';

  // ===================== Helpers =====================

  String _extractJson(String text) {
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start >= 0 && end > start) {
      return text.substring(start, end + 1);
    }
    return text;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
