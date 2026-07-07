import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/meal_record.dart';
import 'meal_add_screen.dart';

class MealLogScreen extends StatelessWidget {
  const MealLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final meals = provider.todayMeals;
    final nutrition = provider.todayNutrition;
    final report = provider.getHealthReport();
    final targetCal = (report['tdee'] as num?)?.toDouble() ?? 2000;
    final targetProtein = ((report['macros'] as Map?)?['protein_g'] as num?)?.toDouble() ?? 100;

    return Scaffold(
      appBar: AppBar(
        title: const Text('饮食记录'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const MealAddScreen())),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 今日营养概览
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('今日营养摄入', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 16),
                    _nutritionBar('热量', nutrition['calories'] ?? 0, targetCal, 'kcal', Colors.orange),
                    const SizedBox(height: 8),
                    _nutritionBar('蛋白质', nutrition['protein'] ?? 0, targetProtein, 'g', Colors.red),
                    const SizedBox(height: 8),
                    _nutritionBar('碳水', nutrition['carbs'] ?? 0, (targetCal * 0.5) / 4, 'g', Colors.blue),
                    const SizedBox(height: 8),
                    _nutritionBar('脂肪', nutrition['fat'] ?? 0, (targetCal * 0.25) / 9, 'g', Colors.amber),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 餐次列表
            Text('今日餐次', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),

            if (meals.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(Icons.restaurant, size: 48, color: Colors.grey.shade300),
                      const SizedBox(height: 8),
                      const Text('还没有记录饮食', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
              ),

            ...meals.map((meal) => Card(
              child: ExpansionTile(
                leading: _mealTypeIcon(meal.mealType),
                title: Text(_mealTypeName(meal.mealType)),
                subtitle: Text(
                  '${(meal.totalCalories ?? 0).round()} kcal · '
                  'P:${(meal.totalProtein ?? 0).round()}g · '
                  'C:${(meal.totalCarbs ?? 0).round()}g · '
                  'F:${(meal.totalFat ?? 0).round()}g',
                  style: const TextStyle(fontSize: 12),
                ),
                children: [
                  if (meal.photoPath != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(meal.photoPath!, height: 120, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.broken_image)),
                      ),
                    ),
                  ...meal.foodItems.map((item) => ListTile(
                    dense: true,
                    title: Text(item.name),
                    subtitle: Text('${item.amount.round()}g · ${(item.calories ?? 0).round()}kcal'),
                    trailing: Text('P:${(item.protein ?? 0).round()}g C:${(item.carbs ?? 0).round()}g F:${(item.fat ?? 0).round()}g',
                        style: const TextStyle(fontSize: 11)),
                  )),
                ],
              ),
            )),

            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const MealAddScreen())),
              icon: const Icon(Icons.add_a_photo),
              label: const Text('拍照记录饮食'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nutritionBar(String label, double current, double target, String unit, Color color) {
    final pct = target > 0 ? (current / target).clamp(0.0, 1.5) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13)),
            Text('${current.round()}/${target.round()} $unit',
                style: TextStyle(fontSize: 13, color: pct > 1 ? Colors.red : Colors.grey)),
          ],
        ),
        const SizedBox(height: 2),
        LinearProgressIndicator(
          value: pct.clamp(0.0, 1.0),
          color: color,
          backgroundColor: Colors.grey.shade200,
        ),
      ],
    );
  }

  Icon _mealTypeIcon(MealType type) {
    switch (type) {
      case MealType.breakfast: return const Icon(Icons.wb_sunny, color: Colors.orange);
      case MealType.lunch: return const Icon(Icons.wb_cloudy, color: Colors.blue);
      case MealType.dinner: return const Icon(Icons.nights_stay, color: Colors.indigo);
      case MealType.snack: return const Icon(Icons.cookie, color: Colors.brown);
    }
  }

  String _mealTypeName(MealType type) {
    switch (type) {
      case MealType.breakfast: return '早餐';
      case MealType.lunch: return '午餐';
      case MealType.dinner: return '晚餐';
      case MealType.snack: return '加餐';
    }
  }
}
