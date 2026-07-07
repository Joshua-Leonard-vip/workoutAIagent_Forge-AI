import '../models/user_profile.dart';

class AppConstants {
  static const String appName = 'Forge AI';
  static const String deepSeekBaseUrl = 'https://api.deepseek.com/v1';
  static const String deepSeekModel = 'deepseek-chat';

  // 用户需填写自己的 API Key
  static const String deepSeekApiKey = '';

  static const String dbName = 'workout_app.db';
  static const int dbVersion = 1;

  // 肌肉群列表
  static const List<String> muscleGroups = [
    '胸',
    '背',
    '肩',
    '二头肌',
    '三头肌',
    '腿',
    '臀',
    '腹肌',
    '前臂',
    '小腿',
    '全身',
  ];

  // 训练目标
  static const Map<FitnessGoal, String> goalLabels = {
    FitnessGoal.loseFat: '减脂',
    FitnessGoal.buildMuscle: '增肌',
    FitnessGoal.maintain: '保持',
    FitnessGoal.improveEndurance: '提升耐力',
    FitnessGoal.bodyRecomposition: '身体重塑',
  };

  // 活动水平
  static const Map<ActivityLevel, String> activityLabels = {
    ActivityLevel.sedentary: '久坐不动',
    ActivityLevel.light: '轻度活动 (1-2次/周)',
    ActivityLevel.moderate: '中度活动 (3-5次/周)',
    ActivityLevel.active: '活跃 (6-7次/周)',
    ActivityLevel.veryActive: '高强度 (每天2次)',
  };
}
