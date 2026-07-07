import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/training_plan.dart';
import '../../providers/app_provider.dart';
import 'daily_checkin_screen.dart';
import 'training_day_editor.dart';

class TrainingPlanScreen extends StatelessWidget {
  const TrainingPlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final plan = provider.activePlan;
    final todayTraining = provider.todayTrainingDay;

    return Scaffold(
      appBar: AppBar(
        title: const Text('训练计划'),
        centerTitle: true,
        actions: [
          if (plan != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => _regenerate(context),
            ),
        ],
      ),
      body: _buildBody(context, provider, plan, todayTraining),
    );
  }

  Widget _buildBody(BuildContext context, AppProvider provider,
      TrainingPlan? plan, TrainingDay? todayTraining) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (plan == null) {
      return _buildNoPlan(context);
    }
    return _buildPlan(context, provider, plan, todayTraining);
  }

  Widget _buildNoPlan(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.fitness_center, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text('还没有训练计划', style: TextStyle(fontSize: 18, color: Colors.grey)),
            const SizedBox(height: 8),
            const Text('AI 会根据你的身体数据\n自动生成个性化训练计划', textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => _regenerate(context),
              icon: const Icon(Icons.auto_awesome),
              label: const Text('AI 生成训练计划'),
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlan(BuildContext context, AppProvider provider,
      TrainingPlan plan, TrainingDay? todayTraining) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Plan header
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(plan.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onPrimaryContainer)),
                  const SizedBox(height: 4),
                  Text('${plan.weeks}周计划 · 每周${plan.daysPerWeek}天 · 目标：${plan.goal}',
                      style: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer.withAlpha(180))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Today's training
          if (todayTraining != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('📅 今日训练', style: Theme.of(context).textTheme.titleMedium),
                        Chip(
                          label: Text(
                            provider.todayLog?.trainingCompleted == true ? '已完成' : '待完成',
                            style: const TextStyle(fontSize: 12),
                          ),
                          backgroundColor: provider.todayLog?.trainingCompleted == true
                              ? Colors.green.shade100 : Colors.orange.shade100,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(todayTraining.name, style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 12),
                    ...todayTraining.exercises.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 6, height: 6,
                            decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text('${e.name}  ${e.sets}×${e.reps}')),
                          Chip(label: Text(e.muscleGroup, style: const TextStyle(fontSize: 10)),
                              padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                        ],
                      ),
                    )),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => const DailyCheckinScreen())),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('开始训练打卡'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // All training days
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('全部训练日', style: Theme.of(context).textTheme.titleMedium),
              Text('${plan.trainingDays.length}天/周 · 点击展开可编辑',
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 8),
          ...plan.trainingDays.map((day) => Card(
            child: ExpansionTile(
              leading: CircleAvatar(
                radius: 16,
                child: Text('${day.dayOfWeek}', style: const TextStyle(fontSize: 12)),
              ),
              title: Text(day.name),
              subtitle: Text('${day.exercises.length} 个动作',
                  style: Theme.of(context).textTheme.bodySmall),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, size: 18),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => TrainingDayEditor(trainingDay: day)),
                      );
                      // Refresh after edit
                      if (context.mounted) {
                        context.read<AppProvider>().reloadPlan();
                      }
                    },
                    tooltip: '编辑此训练日',
                  ),
                  const SizedBox(width: 4),
                ],
              ),
              children: day.exercises.map((e) => ListTile(
                dense: true,
                leading: Text('${e.orderIndex + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                title: Text(e.name),
                subtitle: Text('${e.sets}组 × ${e.reps} · 休息${e.restSeconds}s'),
                trailing: Chip(label: Text(e.muscleGroup, style: const TextStyle(fontSize: 10)),
                    padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
              )).toList(),
            ),
          )),
        ],
      ),
    );
  }

  void _regenerate(BuildContext context) {
    final provider = context.read<AppProvider>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('生成训练计划'),
        content: const Text('AI 将根据你的身体数据和目标生成新的训练计划，旧的计划会被替换。继续？'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final err = await provider.generatePlan();
              if (err != null && context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(err)));
              }
            },
            child: const Text('生成'),
          ),
        ],
      ),
    );
  }
}
