import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/meal_record.dart';
import '../../providers/app_provider.dart';
import '../../services/ai_service.dart';
import '../../services/vision_service.dart';

class MealAddScreen extends StatefulWidget {
  const MealAddScreen({super.key});

  @override
  State<MealAddScreen> createState() => _MealAddScreenState();
}

class _MealAddScreenState extends State<MealAddScreen> {
  MealType _mealType = MealType.lunch;
  final _descCtrl = TextEditingController();
  final _customNameCtrl = TextEditingController();
  final _customAmountCtrl = TextEditingController(text: '200');

  List<FoodItem> _items = [];
  bool _isAnalyzing = false;
  String? _photoPath;

  @override
  void dispose() {
    _descCtrl.dispose();
    _customNameCtrl.dispose();
    _customAmountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('记录饮食'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 餐类选择
            Text('餐类', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<MealType>(
              segments: const [
                ButtonSegment(value: MealType.breakfast, label: Text('早餐'), icon: Icon(Icons.wb_sunny, size: 18)),
                ButtonSegment(value: MealType.lunch, label: Text('午餐'), icon: Icon(Icons.wb_cloudy, size: 18)),
                ButtonSegment(value: MealType.dinner, label: Text('晚餐'), icon: Icon(Icons.nights_stay, size: 18)),
                ButtonSegment(value: MealType.snack, label: Text('加餐'), icon: Icon(Icons.cookie, size: 18)),
              ],
              selected: {_mealType},
              onSelectionChanged: (s) => setState(() => _mealType = s.first),
            ),
            const SizedBox(height: 16),

            // 拍照（视觉记录）
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.camera_alt, size: 24, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text('拍照分析（豆包 AI）', style: Theme.of(context).textTheme.titleSmall),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('拍照后自动用豆包多模态 AI 识别食物并分析营养成分（需填写豆包 API Key）',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _takePhoto,
                          icon: const Icon(Icons.camera_alt),
                          label: const Text('拍照'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _pickGallery,
                          icon: const Icon(Icons.photo_library),
                          label: const Text('相册'),
                        ),
                      ],
                    ),
                    if (_photoPath != null) ...[
                      const SizedBox(height: 12),
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(File(_photoPath!), height: 150, width: double.infinity, fit: BoxFit.cover),
                          ),
                          Positioned(
                            top: 4, right: 4,
                            child: IconButton.filled(
                              icon: const Icon(Icons.close, size: 16),
                              onPressed: () => setState(() => _photoPath = null),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 文字描述 + AI 分析（核心功能）
            Card(
              color: Theme.of(context).colorScheme.primaryContainer.withAlpha(30),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.auto_awesome, size: 18, color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 6),
                        Text('AI 智能分析', style: Theme.of(context).textTheme.titleSmall),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _descCtrl,
                      decoration: const InputDecoration(
                        hintText: '描述你吃了什么，带上份量\n例如：一碗米饭约200g、鸡胸肉150g、西兰花100g、橄榄油5ml',
                        prefixIcon: Icon(Icons.edit_note),
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 4,
                      minLines: 3,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _descCtrl.text.trim().isEmpty ? null : _analyzeDescription,
                        icon: const Icon(Icons.auto_awesome),
                        label: const Text('AI 分析营养成分'),
                        style: FilledButton.styleFrom(padding: const EdgeInsets.all(14)),
                      ),
                    ),
                    if (_isAnalyzing) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(),
                      const SizedBox(height: 8),
                      const Text('AI 正在分析食物...', textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 13)),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 手动快速添加
            Text('或者快速手动添加', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _customNameCtrl,
                    decoration: const InputDecoration(
                      hintText: '食物名称', isDense: true,
                      prefixIcon: Icon(Icons.fastfood, size: 20),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 100,
                  child: TextField(
                    controller: _customAmountCtrl,
                    decoration: const InputDecoration(hintText: '克数', isDense: true, suffixText: 'g'),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _addCustomFood,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),

            // 已添加的食物列表
            if (_items.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('已添加食物 (${_items.length}种)', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ..._items.map((item) => ListTile(
                      dense: true,
                      leading: const Icon(Icons.restaurant, size: 20),
                      title: Text(item.name),
                      subtitle: Text('${item.amount.round()}g · ${(item.calories ?? 0).round()} kcal'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => setState(() => _items.remove(item)),
                      ),
                    )),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _total('热量', _items.fold(0.0, (s, i) => s + (i.calories ?? 0)), 'kcal'),
                          _total('蛋白质', _items.fold(0.0, (s, i) => s + (i.protein ?? 0)), 'g'),
                          _total('碳水', _items.fold(0.0, (s, i) => s + (i.carbs ?? 0)), 'g'),
                          _total('脂肪', _items.fold(0.0, (s, i) => s + (i.fat ?? 0)), 'g'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _items.isEmpty ? null : () => _saveMeal(provider),
              icon: const Icon(Icons.save),
              label: Text('保存记录 (${_items.length} 种食物)'),
              style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ========== 拍照 + 豆包分析 ==========

  Future<void> _takePhoto() async {
    try {
      final picker = ImagePicker();
      final photo = await picker.pickImage(source: ImageSource.camera, imageQuality: 80);
      if (photo != null) {
        setState(() => _photoPath = photo.path);
        await _analyzePhoto(photo);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('拍照失败: $e')));
      }
    }
  }

  Future<void> _pickGallery() async {
    try {
      final picker = ImagePicker();
      final photo = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (photo != null) {
        setState(() => _photoPath = photo.path);
        await _analyzePhoto(photo);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('选择失败: $e')));
      }
    }
  }

  Future<void> _analyzePhoto(XFile photo) async {
    setState(() => _isAnalyzing = true);
    try {
      final bytes = await photo.readAsBytes();
      final base64 = base64Encode(bytes);
      final result = await VisionService.analyzeFoodPhoto(base64);
      _parseAnalysis(result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('豆包分析失败: $e\n请改用下方文字描述')));
      }
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  // ========== AI 文字分析 ==========

  Future<void> _analyzeDescription() async {
    final desc = _descCtrl.text.trim();
    if (desc.isEmpty) return;

    setState(() => _isAnalyzing = true);
    try {
      final result = await AIService.analyzeFoodDescription(desc);
      _parseAnalysis(result);
      _descCtrl.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('分析失败: $e\n请检查网络或重试')));
      }
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  void _parseAnalysis(Map<String, dynamic> result) {
    final items = (result['food_items'] as List?)?.map((f) {
      return FoodItem(
        id: const Uuid().v4(),
        mealRecordId: '',
        name: f['name'] ?? f['food_name'] ?? '未知食物',
        amount: (f['amount_g'] as num?)?.toDouble() ?? (f['amount'] as num?)?.toDouble() ?? 100,
        calories: (f['calories'] as num?)?.toDouble(),
        protein: (f['protein_g'] as num?)?.toDouble() ?? (f['protein'] as num?)?.toDouble(),
        carbs: (f['carbs_g'] as num?)?.toDouble() ?? (f['carbs'] as num?)?.toDouble(),
        fat: (f['fat_g'] as num?)?.toDouble() ?? (f['fat'] as num?)?.toDouble(),
        fiber: (f['fiber_g'] as num?)?.toDouble(),
      );
    }).toList() ?? [];

    if (items.isEmpty && result['total'] != null) {
      // If no individual items but has total, create one entry
      final total = result['total'];
      items.add(FoodItem(
        id: const Uuid().v4(),
        mealRecordId: '',
        name: _descCtrl.text.trim().isNotEmpty ? _descCtrl.text.trim().substring(0, 20) : '一餐',
        amount: 300,
        calories: (total['calories'] as num?)?.toDouble(),
        protein: (total['protein_g'] as num?)?.toDouble() ?? (total['protein'] as num?)?.toDouble(),
        carbs: (total['carbs_g'] as num?)?.toDouble() ?? (total['carbs'] as num?)?.toDouble(),
        fat: (total['fat_g'] as num?)?.toDouble() ?? (total['fat'] as num?)?.toDouble(),
      ));
    }

    setState(() {
      _items.addAll(items);
    });
  }

  // ========== 手动添加 ==========

  void _addCustomFood() {
    final name = _customNameCtrl.text.trim();
    final amount = double.tryParse(_customAmountCtrl.text) ?? 0;
    if (name.isEmpty || amount <= 0) return;

    setState(() => _isAnalyzing = true);
    AIService.analyzeFoodDescription('${amount}g $name').then((result) {
      final items = (result['food_items'] as List?)?.map((f) {
        return FoodItem(
          id: const Uuid().v4(),
          mealRecordId: '',
          name: f['name'] ?? name,
          amount: amount,
          calories: (f['calories'] as num?)?.toDouble(),
          protein: (f['protein_g'] as num?)?.toDouble() ?? (f['protein'] as num?)?.toDouble(),
          carbs: (f['carbs_g'] as num?)?.toDouble() ?? (f['carbs'] as num?)?.toDouble(),
          fat: (f['fat_g'] as num?)?.toDouble() ?? (f['fat'] as num?)?.toDouble(),
        );
      }).toList() ?? [];

      if (mounted) {
        if (items.isNotEmpty) {
          setState(() {
            _items.addAll(items);
            _customNameCtrl.clear();
            _isAnalyzing = false;
          });
        } else {
          // fallback with generic estimation
          setState(() {
            _items.add(FoodItem(
              id: const Uuid().v4(), mealRecordId: '',
              name: name, amount: amount,
              calories: amount * 1.5, protein: amount * 0.1,
              carbs: amount * 0.15, fat: amount * 0.05,
            ));
            _customNameCtrl.clear();
            _isAnalyzing = false;
          });
        }
      }
    }).catchError((_) {
      if (mounted) {
        setState(() {
          _items.add(FoodItem(
            id: const Uuid().v4(), mealRecordId: '',
            name: name, amount: amount,
            calories: amount * 1.5, protein: amount * 0.1,
            carbs: amount * 0.15, fat: amount * 0.05,
          ));
          _customNameCtrl.clear();
          _isAnalyzing = false;
        });
      }
    });
  }

  // ========== 保存 ==========

  void _saveMeal(AppProvider provider) {
    final totalCal = _items.fold(0.0, (s, i) => s + (i.calories ?? 0));
    final totalProtein = _items.fold(0.0, (s, i) => s + (i.protein ?? 0));
    final totalCarbs = _items.fold(0.0, (s, i) => s + (i.carbs ?? 0));
    final totalFat = _items.fold(0.0, (s, i) => s + (i.fat ?? 0));

    final meal = MealRecord(
      id: const Uuid().v4(),
      userId: provider.profile!.id,
      date: DateTime.now(),
      mealType: _mealType,
      photoPath: _photoPath,
      totalCalories: totalCal,
      totalProtein: totalProtein,
      totalCarbs: totalCarbs,
      totalFat: totalFat,
      foodItems: _items,
    );

    provider.addMeal(meal);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ 饮食记录已保存'), duration: Duration(seconds: 1)),
    );
    Navigator.pop(context);
  }

  Widget _total(String label, double value, String unit) {
    return Column(
      children: [
        Text('${value.round()} $unit', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}
