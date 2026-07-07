import 'dart:math';
import '../models/user_profile.dart';

/// 整合医学高级计算公式：营养学 + 健身
class FormulaService {
  // ===================== 基础代谢 =====================

  /// Mifflin-St Jeor 方程 (1990) — 目前最准确的BMR计算公式
  static double bmr(double weightKg, double heightCm, int age, Gender gender) {
    final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
    return gender == Gender.male ? base + 5 : base - 161;
  }

  /// Katch-McArdle 公式 (基于瘦体重，更精准)
  static double bmrKatchMcArdle(double weightKg, double bodyFatPercent) {
    final lbm = weightKg * (1 - bodyFatPercent / 100);
    return 370 + 21.6 * lbm;
  }

  /// Harris-Benedict 修订版 (1984)
  static double bmrHarrisBenedict(
      double weightKg, double heightCm, int age, Gender gender) {
    if (gender == Gender.male) {
      return 88.362 + 13.397 * weightKg + 4.799 * heightCm - 5.677 * age;
    }
    return 447.593 + 9.247 * weightKg + 3.098 * heightCm - 4.330 * age;
  }

  // ===================== TDEE =====================

  static double activityMultiplier(ActivityLevel level) {
    switch (level) {
      case ActivityLevel.sedentary:
        return 1.2;
      case ActivityLevel.light:
        return 1.375;
      case ActivityLevel.moderate:
        return 1.55;
      case ActivityLevel.active:
        return 1.725;
      case ActivityLevel.veryActive:
        return 1.9;
    }
  }

  static double tdee(
      double weightKg, double heightCm, int age, Gender gender,
      ActivityLevel activity, {double? bodyFatPercent}) {
    final base =
        bodyFatPercent != null
            ? bmrKatchMcArdle(weightKg, bodyFatPercent)
            : bmr(weightKg, heightCm, age, gender);
    return base * activityMultiplier(activity);
  }

  // ===================== 体脂率 (美国海军方法) =====================

  /// 男性体脂率 (US Navy)
  static double bodyFatMale(
      double heightCm, double waistCm, double neckCm) {
    return 86.010 * log(waistCm - neckCm) / log(10) -
        70.041 * log(heightCm) / log(10) +
        36.76;
  }

  /// 女性体脂率 (US Navy)
  static double bodyFatFemale(
      double heightCm, double waistCm, double hipCm, double neckCm) {
    return 163.205 * log(waistCm + hipCm - neckCm) / log(10) -
        97.684 * log(heightCm) / log(10) -
        78.387;
  }

  // ===================== BMI =====================
  static double bmi(double weightKg, double heightCm) =>
      weightKg / pow(heightCm / 100, 2);

  static String bmiCategory(double bmi) {
    if (bmi < 18.5) return '偏瘦';
    if (bmi < 24) return '正常';
    if (bmi < 28) return '偏胖';
    if (bmi < 30) return '肥胖';
    return '重度肥胖';
  }

  // ===================== 理想体重 =====================

  /// Hamwi 公式
  static double idealWeightHamwi(double heightCm, Gender gender) {
    final inches = heightCm / 2.54;
    if (gender == Gender.male) {
      return 48.0 + 1.1 * (inches - 60);
    }
    return 45.5 + 0.9 * (inches - 60);
  }

  /// Devine 公式
  static double idealWeightDevine(double heightCm, Gender gender) {
    final inches = heightCm / 2.54;
    if (gender == Gender.male) {
      return 50.0 + 0.9 * (inches - 60);
    }
    return 45.5 + 0.9 * (inches - 60);
  }

  // ===================== 1RM 估算 =====================

  /// Epley 公式
  static double oneRMEpley(double weight, int reps) {
    if (reps == 1) return weight;
    return weight * (1 + reps / 30);
  }

  /// Brzycki 公式
  static double oneRMBrzycki(double weight, int reps) {
    if (reps == 1) return weight;
    return weight * (36 / (37 - reps));
  }

  /// Lombardi 公式
  static double oneRMLombardi(double weight, int reps) {
    if (reps == 1) return weight;
    return weight * pow(reps, 0.10).toDouble();
  }

  // ===================== 宏量营养素 =====================

  /// 按目标返回蛋白质 g/kg 推荐
  static double proteinPerKg(FitnessGoal goal) {
    switch (goal) {
      case FitnessGoal.loseFat:
        return 2.2; // 减脂期高蛋白保留肌肉
      case FitnessGoal.buildMuscle:
        return 2.0; // 增肌
      case FitnessGoal.maintain:
        return 1.6;
      case FitnessGoal.improveEndurance:
        return 1.4;
      case FitnessGoal.bodyRecomposition:
        return 2.2;
    }
  }

  /// 按目标返回脂肪 g/kg 推荐
  static double fatPerKg(FitnessGoal goal) {
    switch (goal) {
      case FitnessGoal.loseFat:
        return 0.8;
      case FitnessGoal.buildMuscle:
        return 1.0;
      case FitnessGoal.maintain:
        return 0.9;
      case FitnessGoal.improveEndurance:
        return 1.0;
      case FitnessGoal.bodyRecomposition:
        return 0.9;
    }
  }

  /// 宏量营养素分配
  static Map<String, double> macroSplit(
      double tdee, double weightKg, FitnessGoal goal) {
    final proteinG = weightKg * proteinPerKg(goal);
    final fatG = weightKg * fatPerKg(goal);
    final proteinCal = proteinG * 4;
    final fatCal = fatG * 9;
    final carbCal = tdee - proteinCal - fatCal;
    final carbG = carbCal / 4;

    return {
      'calories': tdee,
      'protein_g': proteinG,
      'protein_pct': (proteinCal / tdee * 100),
      'fat_g': fatG,
      'fat_pct': (fatCal / tdee * 100),
      'carbs_g': carbG,
      'carbs_pct': (carbCal / tdee * 100),
    };
  }

  // ===================== 水分 =====================

  /// 每日饮水推荐 (L)
  static double waterIntakeLiter(double weightKg, ActivityLevel activity) {
    final base = weightKg * 0.033;
    final extra = activityMultiplier(activity) > 1.55 ? 0.5 : 0;
    return base + extra;
  }

  // ===================== 心率 =====================

  /// 最大心率 (Tanaka 公式)
  static int maxHeartRate(int age) => (208 - 0.7 * age).round();

  /// 目标心率区间 (Karvonen 公式)
  static Map<String, int> targetHeartRateZone(
      int age, int restingHR, double intensity) {
    final maxHR = maxHeartRate(age);
    final hrr = maxHR - restingHR;
    final target = (hrr * intensity + restingHR).round();
    return {'max': maxHR, 'target': target, 'resting': restingHR};
  }

  // ===================== FFMI (去脂体重指数) =====================
  static double ffmi(double weightKg, double bodyFatPercent, double heightCm) {
    final lbm = weightKg * (1 - bodyFatPercent / 100);
    final heightM = heightCm / 100;
    return lbm / (heightM * heightM) + 6.1 * (1.8 - heightM);
  }

  static String ffmiInterpretation(double ffmi, Gender gender) {
    if (gender == Gender.male) {
      if (ffmi < 18) return '低于平均';
      if (ffmi < 20) return '平均';
      if (ffmi < 22) return '高于平均';
      if (ffmi < 24) return '优秀';
      if (ffmi < 26) return '疑似用药上限';
      return '超出自然上限';
    }
    if (ffmi < 14) return '低于平均';
    if (ffmi < 16) return '平均';
    if (ffmi < 18) return '高于平均';
    if (ffmi < 20) return '优秀';
    return '顶尖水平';
  }

  // ===================== 腰臀比 =====================
  static double waistHipRatio(double waistCm, double hipCm) =>
      hipCm > 0 ? waistCm / hipCm : 0;

  static String whrRisk(double whr, Gender gender) {
    final threshold = gender == Gender.male ? 0.9 : 0.85;
    if (whr > threshold) return '心血管风险偏高';
    return '正常';
  }

  // ===================== 综合报告 =====================
  static Map<String, dynamic> fullReport(UserProfile profile) {
    final bmiVal = bmi(profile.weight, profile.height);
    final bmrVal = bmr(profile.weight, profile.height, profile.age, profile.gender);
    final tdeeVal = tdee(profile.weight, profile.height, profile.age,
        profile.gender, profile.activityLevel);
    final macros = macroSplit(tdeeVal, profile.weight, profile.fitnessGoal);
    final water = waterIntakeLiter(profile.weight, profile.activityLevel);

    double? bf;
    if (profile.latestMeasurements != null) {
      final m = profile.latestMeasurements!;
      if (m.waist != null && m.neck != null) {
        if (profile.gender == Gender.male) {
          bf = bodyFatMale(profile.height, m.waist!, m.neck!);
        } else if (m.hip != null) {
          bf = bodyFatFemale(profile.height, m.waist!, m.hip!, m.neck!);
        }
      }
    }

    return {
      'bmi': bmiVal,
      'bmiCategory': bmiCategory(bmiVal),
      'bmr': bmrVal,
      'tdee': tdeeVal,
      'macros': macros,
      'water': water,
      'bodyFat': bf,
      'idealWeight': idealWeightDevine(profile.height, profile.gender),
      'ffmi': bf != null
          ? ffmi(profile.weight, bf, profile.height)
          : null,
    };
  }
}
