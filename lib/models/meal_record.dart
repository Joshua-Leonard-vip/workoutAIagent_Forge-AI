enum MealType { breakfast, lunch, dinner, snack }

class FoodItem {
  final String? id;
  final String mealRecordId;
  final String name;
  final double amount; // grams
  final double? calories;
  final double? protein; // grams
  final double? carbs; // grams
  final double? fat; // grams
  final double? fiber; // grams

  FoodItem({
    this.id,
    required this.mealRecordId,
    required this.name,
    required this.amount,
    this.calories,
    this.protein,
    this.carbs,
    this.fat,
    this.fiber,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'mealRecordId': mealRecordId,
        'name': name,
        'amount': amount,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'fiber': fiber,
      };

  factory FoodItem.fromMap(Map<String, dynamic> map) => FoodItem(
        id: map['id'],
        mealRecordId: map['mealRecordId'],
        name: map['name'] ?? '',
        amount: (map['amount'] as num?)?.toDouble() ?? 0,
        calories: (map['calories'] as num?)?.toDouble(),
        protein: (map['protein'] as num?)?.toDouble(),
        carbs: (map['carbs'] as num?)?.toDouble(),
        fat: (map['fat'] as num?)?.toDouble(),
        fiber: (map['fiber'] as num?)?.toDouble(),
      );
}

class MealRecord {
  final String? id;
  final String userId;
  final DateTime date;
  final MealType mealType;
  final String? photoPath;
  final List<FoodItem> foodItems;
  final double? totalCalories;
  final double? totalProtein;
  final double? totalCarbs;
  final double? totalFat;
  final String? aiAnalysisRaw;

  MealRecord({
    this.id,
    required this.userId,
    required this.date,
    required this.mealType,
    this.photoPath,
    this.foodItems = const [],
    this.totalCalories,
    this.totalProtein,
    this.totalCarbs,
    this.totalFat,
    this.aiAnalysisRaw,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'date': date.toIso8601String().substring(0, 10),
        'mealType': mealType.name,
        'photoPath': photoPath,
        'totalCalories': totalCalories,
        'totalProtein': totalProtein,
        'totalCarbs': totalCarbs,
        'totalFat': totalFat,
        'aiAnalysisRaw': aiAnalysisRaw,
      };

  factory MealRecord.fromMap(Map<String, dynamic> map) => MealRecord(
        id: map['id'],
        userId: map['userId'],
        date: DateTime.parse(map['date']),
        mealType: MealType.values.firstWhere((e) => e.name == map['mealType']),
        photoPath: map['photoPath'],
        totalCalories: (map['totalCalories'] as num?)?.toDouble(),
        totalProtein: (map['totalProtein'] as num?)?.toDouble(),
        totalCarbs: (map['totalCarbs'] as num?)?.toDouble(),
        totalFat: (map['totalFat'] as num?)?.toDouble(),
        aiAnalysisRaw: map['aiAnalysisRaw'],
      );
}

class Supplement {
  final String? id;
  final String userId;
  final String name;
  final String dosage;
  final String frequency;
  final String reason;
  final bool isAiRecommended;
  final bool isActive;
  final DateTime createdAt;

  Supplement({
    this.id,
    required this.userId,
    required this.name,
    required this.dosage,
    this.frequency = '每日',
    this.reason = '',
    this.isAiRecommended = false,
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'name': name,
        'dosage': dosage,
        'frequency': frequency,
        'reason': reason,
        'isAiRecommended': isAiRecommended ? 1 : 0,
        'isActive': isActive ? 1 : 0,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Supplement.fromMap(Map<String, dynamic> map) => Supplement(
        id: map['id'],
        userId: map['userId'],
        name: map['name'] ?? '',
        dosage: map['dosage'] ?? '',
        frequency: map['frequency'] ?? '每日',
        reason: map['reason'] ?? '',
        isAiRecommended: (map['isAiRecommended'] ?? 0) == 1,
        isActive: (map['isActive'] ?? 1) == 1,
        createdAt: DateTime.parse(map['createdAt']),
      );
}
