import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/daily_log.dart';
import '../../models/training_plan.dart';
import '../../providers/app_provider.dart';

class DailyCheckinScreen extends StatefulWidget {
  const DailyCheckinScreen({super.key});

  @override
  State<DailyCheckinScreen> createState() => _DailyCheckinScreenState();
}

class _DailyCheckinScreenState extends State<DailyCheckinScreen> {
  final Map<String, List<SetRecord>> _exerciseSets = {};
  final Map<String, bool> _exerciseDone = {};
  final _weightCtrl = TextEditingController(text: '20');
  final _repsCtrl = TextEditingController(text: '10');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<AppProvider>();
      final day = provider.todayTrainingDay;
      if (day != null) {
        setState(() {
          for (final ex in day.exercises) {
            _exerciseSets[ex.name] = [];
            _exerciseDone[ex.name] = false;
          }
        });
        // Load existing
        if (provider.todayLog?.exercises != null) {
          for (final ce in provider.todayLog!.exercises) {
            _exerciseSets[ce.exerciseName] = ce.sets;
            _exerciseDone[ce.exerciseName] = ce.completed;
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _repsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final day = provider.todayTrainingDay;

    return Scaffold(
      appBar: AppBar(
        title: Text(day?.name ?? '训练打卡'),
        centerTitle: true,
      ),
      body: day == null
          ? const Center(child: Text('今天没有训练安排'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...day.exercises.map((ex) => _buildExerciseCard(ex)),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () => _completeCheckin(provider),
                    icon: const Icon(Icons.check_circle),
                    label: const Text('完成打卡'),
                    style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildExerciseCard(PlannedExercise ex) {
    final sets = _exerciseSets[ex.name] ?? [];
    final done = _exerciseDone[ex.name] ?? false;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Checkbox(
                  value: done,
                  onChanged: (v) => setState(() => _exerciseDone[ex.name] = v ?? false),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ex.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Text('目标: ${ex.sets}组 × ${ex.reps} · 休息${ex.restSeconds}s',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                    ],
                  ),
                ),
                Chip(label: Text(ex.muscleGroup, style: const TextStyle(fontSize: 10)),
                    padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
              ],
            ),
            const Divider(),
            // Set records
            ...sets.asMap().entries.map((entry) {
              final i = entry.key;
              final s = entry.value;
              return ListTile(
                dense: true,
                leading: Text('第${s.setNumber}组', style: const TextStyle(fontWeight: FontWeight.bold)),
                title: Text('${s.reps}次 × ${s.weight}kg'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  onPressed: () {
                    setState(() {
                      sets.removeAt(i);
                    });
                  },
                ),
              );
            }),
            // Add set
            Row(
              children: [
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: _weightCtrl,
                    decoration: const InputDecoration(labelText: '重量kg', isDense: true),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: _repsCtrl,
                    decoration: const InputDecoration(labelText: '次数', isDense: true),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () {
                    final w = double.tryParse(_weightCtrl.text) ?? 0;
                    final r = int.tryParse(_repsCtrl.text) ?? 0;
                    if (w > 0 && r > 0) {
                      setState(() {
                        sets.add(SetRecord(
                          id: const Uuid().v4(),
                          completedExerciseId: ex.name,
                          setNumber: sets.length + 1,
                          reps: r,
                          weight: w,
                        ));
                      });
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('添加'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _completeCheckin(AppProvider provider) {
    final exercises = _exerciseSets.entries
        .where((e) => e.value.isNotEmpty)
        .map((e) => CompletedExercise(
              id: const Uuid().v4(),
              dailyLogId: '',
              exerciseName: e.key,
              muscleGroup: '',
              completed: _exerciseDone[e.key] ?? true,
              sets: e.value,
            ))
        .toList();

    provider.completeTraining(exercises);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ 训练打卡完成！'), duration: Duration(seconds: 1)),
    );
    Navigator.pop(context);
  }
}
