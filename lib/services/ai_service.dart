import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';
import '../models/user_profile.dart';

class AIService {
  static const _baseUrl = AppConstants.deepSeekBaseUrl;
  static const _model = AppConstants.deepSeekModel;
  static String? _userApiKey;

  /// 设置用户自己的 API Key，为 null 则使用内置 Key
  static void setApiKey(String? key) {
    _userApiKey = key;
  }

  static String get _effectiveKey {
    final key = _userApiKey ?? AppConstants.deepSeekApiKey;
    if (key.isEmpty) throw Exception('请先设置 API Key');
    return key;
  }

  static Future<String> _callAPI({
    required String systemPrompt,
    required String userPrompt,
    double temperature = 0.7,
    int maxTokens = 4096,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_effectiveKey',
      },
      body: jsonEncode({
        'model': _model,
        'messages': [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userPrompt},
        ],
        'temperature': temperature,
        'max_tokens': maxTokens,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices'][0]['message']['content'] as String;
    } else {
      throw Exception('API Error: ${response.statusCode} - ${response.body}');
    }
  }

  // ===================== 生成训练计划 =====================

  static Future<String> generateTrainingPlan(UserProfile profile) async {
    final systemPrompt = '''
你是一位顶级的健身教练和运动科学专家。根据用户的身体数据和目标，生成一份详细的训练计划。
你必须以严格的 JSON 格式返回，不要包含任何其他文字。

返回格式：
{
  "plan_name": "计划名称",
  "goal": "训练目标概述",
  "weeks": 4,
  "days_per_week": 4,
  "notes": "总体说明",
  "training_days": [
    {
      "day_of_week": 1,
      "name": "周一：胸+三头",
      "exercises": [
        {
          "name": "杠铃卧推",
          "sets": 4,
          "reps": "8-12",
          "rest_seconds": 90,
          "muscle_group": "胸",
          "notes": "控制离心收缩"
        }
      ]
    }
  ]
}

注意事项：
- day_of_week: 1=周一, 2=周二...7=周日
- 根据用户的训练频率(days_per_week)合理分配训练日
- 每个训练日5-7个动作
- 包含复合动作和孤立动作
- 给出具体的组数、次数和休息时间
- 针对用户的健身目标调整训练风格
''';

    final userPrompt = '''
用户数据：
- 性别：${profile.gender == Gender.male ? '男' : '女'}
- 年龄：${profile.age}岁
- 身高：${profile.height}cm
- 体重：${profile.weight}kg
- 训练目标：${AppConstants.goalLabels[profile.fitnessGoal]}
- 活动水平：${AppConstants.activityLabels[profile.activityLevel]}
- 目标体重：${profile.targetWeight ?? '未设定'}
${profile.latestMeasurements != null ? '''
- 身体围度：
  - 胸围：${profile.latestMeasurements!.chest ?? '未测量'}cm
  - 腰围：${profile.latestMeasurements!.waist ?? '未测量'}cm
  - 臂围(左)：${profile.latestMeasurements!.bicepLeft ?? '未测量'}cm
  - 臀围：${profile.latestMeasurements!.hip ?? '未测量'}cm
  - 大腿(左)：${profile.latestMeasurements!.thighLeft ?? '未测量'}cm
''' : ''}

请根据以上信息生成个性化的训练计划。
''';

    return _callAPI(systemPrompt: systemPrompt, userPrompt: userPrompt);
  }

  // ===================== 补剂推荐 =====================

  static Future<String> recommendSupplements(UserProfile profile) async {
    final systemPrompt = '''
你是一位运动营养和补剂专家。根据用户的身体数据、训练目标和饮食情况，推荐合适的补剂。
以 JSON 格式返回，不要包含任何其他文字。

返回格式：
{
  "recommendations": [
    {
      "name": "补剂名称",
      "dosage": "用量",
      "frequency": "使用频率",
      "reason": "推荐理由",
      "priority": "高/中/低"
    }
  ],
  "summary": "总体补剂建议"
}
''';

    final userPrompt = '''
用户：
- 性别：${profile.gender == Gender.male ? '男' : '女'}
- 年龄：${profile.age}岁
- 体重：${profile.weight}kg
- 目标：${AppConstants.goalLabels[profile.fitnessGoal]}
- 活动水平：${AppConstants.activityLabels[profile.activityLevel]}

请推荐合适的运动补剂。
''';

    return _callAPI(systemPrompt: systemPrompt, userPrompt: userPrompt);
  }

  // ===================== 总结生成 =====================

  static Future<String> generateSummary({
    required UserProfile profile,
    required String period, // daily, weekly, monthly, yearly
    required Map<String, dynamic> stats,
  }) async {
    final systemPrompt = '''
你是健身和营养数据分析师。根据用户提供的训练和饮食数据，生成一份${period}总结报告。
用中文输出，重点：
1. 训练完成度
2. 营养摄入分析
3. 进步与不足
4. 下周/下月建议
不要用 JSON，用自然的文字总结。
''';

    final userPrompt = '''
用户概况：
- 身高：${profile.height}cm，体重：${profile.weight}kg
- 目标：${AppConstants.goalLabels[profile.fitnessGoal]}
- 目标体重：${profile.targetWeight ?? '未设定'}

${period}数据：
${jsonEncode(stats)}

请生成一份人性化的${period}总结。
''';

    return _callAPI(
      systemPrompt: systemPrompt,
      userPrompt: userPrompt,
      maxTokens: 2048,
    );
  }

  // ===================== 食物名称分析 =====================

  static Future<Map<String, dynamic>> analyzeFoodDescription(
      String description) async {
    final systemPrompt = '''
你是营养分析师。根据用户描述的食物名称和大致分量，估算营养成分。
以 JSON 格式返回：
{
  "food_items": [
    {"name": "食物名", "amount_g": 200, "calories": 250, "protein_g": 20, "carbs_g": 30, "fat_g": 10}
  ],
  "total": {"calories": 250, "protein_g": 20, "carbs_g": 30, "fat_g": 10}
}
''';

    final result = await _callAPI(
      systemPrompt: systemPrompt,
      userPrompt: '分析食物：$description',
      maxTokens: 1024,
    );
    return jsonDecode(_extractJson(result));
  }

  // ===================== 辅助 =====================

  static String _extractJson(String text) {
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start >= 0 && end > start) {
      return text.substring(start, end + 1);
    }
    return text;
  }
}
