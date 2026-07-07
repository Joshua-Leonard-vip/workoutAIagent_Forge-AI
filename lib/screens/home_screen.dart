import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../widgets/forge_logo.dart';
import 'profile_screen.dart';
import 'training/daily_checkin_screen.dart';
import 'diet/meal_add_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final profile = provider.profile;
    if (profile == null) return const SizedBox();

    final report = provider.getHealthReport();
    final nutrition = provider.todayNutrition;
    final todayTraining = provider.todayTrainingDay;

    return Scaffold(
      appBar: AppBar(
        title: const ForgeLogo(size: 28),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ProfileScreen())),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 欢迎 + 连续打卡
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Text(
                        profile.name.isNotEmpty ? profile.name[0].toUpperCase() : '?',
                        style: TextStyle(
                          fontSize: 24,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('你好，${profile.name}', style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 4),
                          Text(
                            '🔥 连续打卡 ${provider.streakDays} 天',
                            style: TextStyle(color: Colors.orange.shade700, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        Text('BMI', style: Theme.of(context).textTheme.labelSmall),
                        Text(
                          (report['bmi'] as num?)?.toStringAsFixed(1) ?? '--',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(report['bmiCategory'] ?? '', style: Theme.of(context).textTheme.labelSmall),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 今日概览卡片
            Row(
              children: [
                _StatCard(icon: Icons.local_fire_department, label: 'TDEE', value: '${(report['tdee'] as num?)?.round() ?? '--'} kcal', color: Colors.orange),
                const SizedBox(width: 8),
                _StatCard(icon: Icons.water_drop, label: '目标饮水', value: '${(report['water'] as num?)?.toStringAsFixed(1) ?? '--'} L', color: Colors.blue),
                const SizedBox(width: 8),
                _StatCard(icon: Icons.egg, label: '蛋白质', value: '${((report['macros'] as Map?)?['protein_g'] as num?)?.round() ?? '--'}g', color: Colors.red),
              ],
            ),
            const SizedBox(height: 16),

            // 今日训练
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('今日训练', style: Theme.of(context).textTheme.titleMedium),
                        if (provider.todayLog?.trainingCompleted == true)
                          const Chip(label: Text('✅ 已完成'), backgroundColor: Colors.green),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (todayTraining != null) ...[
                      Text(todayTraining.name, style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text('${todayTraining.exercises.length} 个动作',
                          style: Theme.of(context).textTheme.bodySmall),
                    ] else
                      const Text('今天没有训练安排', style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => const DailyCheckinScreen())),
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(provider.todayLog?.trainingCompleted == true ? '查看记录' : '去打卡'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 今日饮食
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('今日饮食', style: Theme.of(context).textTheme.titleMedium),
                        Text('${nutrition['calories']?.round() ?? 0} kcal',
                            style: Theme.of(context).textTheme.titleSmall),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: (report['tdee'] as num?) != null && (report['tdee'] as num) > 0
                          ? ((nutrition['calories'] ?? 0) / (report['tdee'] as num)).clamp(0.0, 1.0)
                          : 0,
                      backgroundColor: Colors.grey.shade200,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _macroText('蛋白质', nutrition['protein'] ?? 0, Colors.red),
                        _macroText('碳水', nutrition['carbs'] ?? 0, Colors.orange),
                        _macroText('脂肪', nutrition['fat'] ?? 0, Colors.amber),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => const MealAddScreen())),
                      icon: const Icon(Icons.add_a_photo),
                      label: const Text('记录饮食'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 饮水 + 睡眠
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          const Icon(Icons.water_drop, color: Colors.blue),
                          const Text('饮水'),
                          Text('${provider.todayLog?.waterIntake.toStringAsFixed(1) ?? '0.0'} / ${(report['water'] as num?)?.toStringAsFixed(1) ?? '--'} L',
                              style: Theme.of(context).textTheme.bodySmall),
                          TextButton(
                            onPressed: () => provider.updateWaterIntake(0.3),
                            child: const Text('+300ml'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          const Icon(Icons.bedtime, color: Colors.indigo),
                          const Text('睡眠'),
                          Text('${provider.todayLog?.sleepHours.toStringAsFixed(1) ?? '--'} h',
                              style: Theme.of(context).textTheme.bodySmall),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(5, (i) => Icon(
                              Icons.star,
                              size: 16,
                              color: i < (provider.todayLog?.sleepQuality ?? 3) ? Colors.amber : Colors.grey.shade300,
                            )),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _macroText(String label, double value, Color color) {
    return Column(
      children: [
        Text('${value.round()}g', style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Text(label, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ),
      ),
    );
  }
}
