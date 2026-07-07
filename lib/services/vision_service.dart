import 'dart:convert';
import 'package:http/http.dart' as http;

/// 豆包 (火山引擎方舟) 多模态 API — 用于食物照片分析
class VisionService {
  static const _baseUrl = 'https://ark.cn-beijing.volces.com/api/v3';
  static const _model = 'doubao-seed-1-8-251228';
  static String? _apiKey;

  static void setApiKey(String? key) {
    _apiKey = key;
  }

  static String get _effectiveKey {
    final key = _apiKey;
    if (key == null || key.isEmpty) throw Exception('请先设置豆包 API Key');
    return key;
  }

  /// 分析食物照片，返回营养成分 JSON
  static Future<Map<String, dynamic>> analyzeFoodPhoto(String base64Image) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_effectiveKey',
      },
      body: jsonEncode({
        'model': _model,
        'messages': [
          {
            'role': 'user',
            'content': [
              {
                'type': 'image_url',
                'image_url': {
                  'url': 'data:image/jpeg;base64,$base64Image',
                },
              },
              {
                'type': 'text',
                'text': '''你是一位专业的营养师。请分析这张食物照片，识别其中的食物并估算营养成分。
必须以严格的 JSON 格式返回，不要包含任何其他文字：

{
  "food_items": [
    {
      "name": "食物名称",
      "amount_g": 200,
      "calories": 250,
      "protein_g": 20,
      "carbs_g": 30,
      "fat_g": 10
    }
  ],
  "total": {
    "calories": 250,
    "protein_g": 20,
    "carbs_g": 30,
    "fat_g": 10
  },
  "analysis": "简短营养评价",
  "suggestions": "饮食建议"
}

请根据图片中食物的份量合理估算。''',
              },
            ],
          }
        ],
        'temperature': 0.3,
        'max_tokens': 2048,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final text = data['choices'][0]['message']['content'] as String;
      return jsonDecode(_extractJson(text));
    } else {
      throw Exception('豆包 API 错误: ${response.statusCode} ${response.body}');
    }
  }

  static String _extractJson(String text) {
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start >= 0 && end > start) {
      return text.substring(start, end + 1);
    }
    return text;
  }
}
