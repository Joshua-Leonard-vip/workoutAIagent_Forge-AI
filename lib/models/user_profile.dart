enum Gender { male, female }

enum FitnessGoal { loseFat, buildMuscle, maintain, improveEndurance, bodyRecomposition }

enum ActivityLevel { sedentary, light, moderate, active, veryActive }

class BodyMeasurements {
  final String? id;
  final String userId;
  final DateTime date;
  final double? neck;
  final double? shoulders;
  final double? chest;
  final double? bicepLeft;
  final double? bicepRight;
  final double? forearmLeft;
  final double? forearmRight;
  final double? waist;
  final double? hip;
  final double? thighLeft;
  final double? thighRight;
  final double? calfLeft;
  final double? calfRight;

  BodyMeasurements({
    this.id,
    required this.userId,
    required this.date,
    this.neck,
    this.shoulders,
    this.chest,
    this.bicepLeft,
    this.bicepRight,
    this.forearmLeft,
    this.forearmRight,
    this.waist,
    this.hip,
    this.thighLeft,
    this.thighRight,
    this.calfLeft,
    this.calfRight,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'date': date.toIso8601String(),
        'neck': neck,
        'shoulders': shoulders,
        'chest': chest,
        'bicepLeft': bicepLeft,
        'bicepRight': bicepRight,
        'forearmLeft': forearmLeft,
        'forearmRight': forearmRight,
        'waist': waist,
        'hip': hip,
        'thighLeft': thighLeft,
        'thighRight': thighRight,
        'calfLeft': calfLeft,
        'calfRight': calfRight,
      };

  factory BodyMeasurements.fromMap(Map<String, dynamic> map) => BodyMeasurements(
        id: map['id'],
        userId: map['userId'],
        date: DateTime.parse(map['date']),
        neck: map['neck'],
        shoulders: map['shoulders'],
        chest: map['chest'],
        bicepLeft: map['bicepLeft'],
        bicepRight: map['bicepRight'],
        forearmLeft: map['forearmLeft'],
        forearmRight: map['forearmRight'],
        waist: map['waist'],
        hip: map['hip'],
        thighLeft: map['thighLeft'],
        thighRight: map['thighRight'],
        calfLeft: map['calfLeft'],
        calfRight: map['calfRight'],
      );
}

class UserProfile {
  final String id;
  final String name;
  final Gender gender;
  final DateTime birthDate;
  final double height; // cm
  final double weight; // kg
  final double? targetWeight;
  final FitnessGoal fitnessGoal;
  final ActivityLevel activityLevel;
  final BodyMeasurements? latestMeasurements;
  final String? apiKey;
  final String? doubaoApiKey;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile({
    required this.id,
    required this.name,
    required this.gender,
    required this.birthDate,
    required this.height,
    required this.weight,
    this.targetWeight,
    required this.fitnessGoal,
    required this.activityLevel,
    this.latestMeasurements,
    this.apiKey,
    this.doubaoApiKey,
    required this.createdAt,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? createdAt;

  int get age {
    final now = DateTime.now();
    int age = now.year - birthDate.year;
    if (now.month < birthDate.month ||
        (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'gender': gender.name,
        'birthDate': birthDate.toIso8601String(),
        'height': height,
        'weight': weight,
        'targetWeight': targetWeight,
        'fitnessGoal': fitnessGoal.name,
        'activityLevel': activityLevel.name,
        'apiKey': apiKey,
        'doubaoApiKey': doubaoApiKey,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
        id: map['id'],
        name: map['name'] ?? '',
        gender: Gender.values.firstWhere((e) => e.name == map['gender']),
        birthDate: DateTime.parse(map['birthDate']),
        height: (map['height'] as num).toDouble(),
        weight: (map['weight'] as num).toDouble(),
        targetWeight: map['targetWeight'] != null
            ? (map['targetWeight'] as num).toDouble()
            : null,
        fitnessGoal:
            FitnessGoal.values.firstWhere((e) => e.name == map['fitnessGoal']),
        activityLevel: ActivityLevel.values
            .firstWhere((e) => e.name == map['activityLevel']),
        apiKey: map['apiKey'] as String?,
        doubaoApiKey: map['doubaoApiKey'] as String?,
        createdAt: DateTime.parse(map['createdAt']),
        updatedAt: map['updatedAt'] != null
            ? DateTime.parse(map['updatedAt'])
            : null,
      );

  UserProfile copyWith({
    String? name,
    Gender? gender,
    DateTime? birthDate,
    double? height,
    double? weight,
    double? targetWeight,
    FitnessGoal? fitnessGoal,
    ActivityLevel? activityLevel,
    BodyMeasurements? latestMeasurements,
    String? apiKey,
    String? doubaoApiKey,
  }) =>
      UserProfile(
        id: id,
        name: name ?? this.name,
        gender: gender ?? this.gender,
        birthDate: birthDate ?? this.birthDate,
        height: height ?? this.height,
        weight: weight ?? this.weight,
        targetWeight: targetWeight ?? this.targetWeight,
        fitnessGoal: fitnessGoal ?? this.fitnessGoal,
        activityLevel: activityLevel ?? this.activityLevel,
        latestMeasurements: latestMeasurements ?? this.latestMeasurements,
        apiKey: apiKey ?? this.apiKey,
        doubaoApiKey: doubaoApiKey ?? this.doubaoApiKey,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );
}
