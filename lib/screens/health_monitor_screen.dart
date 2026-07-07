import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../utils/formulas.dart';
import 'supplement_screen.dart';

class HealthMonitorScreen extends StatefulWidget {
  const HealthMonitorScreen({super.key});

  @override
  State<HealthMonitorScreen> createState() => _HealthMonitorScreenState();
}

class _HealthMonitorScreenState extends State<HealthMonitorScreen> {
  final _sleepHoursCtrl = TextEditingController(text: '7.5');
  final _weightCtrl = TextEditingController();

  @override
  void dispose() {
    _sleepHoursCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final profile = provider.profile;
    final todayLog = provider.todayLog;
    final report = provider.getHealthReport();
    if (profile == null) return const SizedBox();

    final waterTarget = FormulaService.waterIntakeLiter(profile.weight, profile.activityLevel);
    final waterPct = waterTarget > 0 ? (todayLog?.waterIntake ?? 0) / waterTarget : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('健康监测'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 饮水追踪
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('💧 饮水追踪', style: Theme.of(context).textTheme.titleMedium),
                        Text('${(todayLog?.waterIntake ?? 0).toStringAsFixed(1)} / ${waterTarget.toStringAsFixed(1)} L',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: waterPct.clamp(0.0, 1.0),
                        minHeight: 20,
                        backgroundColor: Colors.blue.shade50,
                        valueColor: AlwaysStoppedAnimation(
                          waterPct >= 1.0 ? Colors.green : Colors.blue,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      waterPct >= 1.0 ? '✅ 今日饮水达标！' : '还需 ${((waterTarget - (todayLog?.waterIntake ?? 0))).toStringAsFixed(1)}L',
                      style: TextStyle(fontSize: 12, color: waterPct >= 1.0 ? Colors.green : Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _waterBtn(provider, 0.2, '200ml'),
                        _waterBtn(provider, 0.3, '300ml'),
                        _waterBtn(provider, 0.5, '500ml'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 睡眠记录
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('😴 睡眠记录', style: Theme.of(context).textTheme.titleMedium),
                        Text(
                          todayLog?.sleepHours != null && todayLog!.sleepHours > 0
                              ? '${todayLog.sleepHours}h'
                              : '未记录',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _sleepHoursCtrl,
                            decoration: const InputDecoration(
                              labelText: '睡眠时长 (小时)', isDense: true,
                              prefixIcon: Icon(Icons.bedtime, size: 20),
                            ),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('睡眠质量', style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (i) => IconButton(
                        icon: Icon(
                          i < (todayLog?.sleepQuality ?? 3) ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 36,
                        ),
                        onPressed: () {
                          final hours = double.tryParse(_sleepHoursCtrl.text) ?? (todayLog?.sleepHours ?? 7.5);
                          provider.updateSleep(hours, i + 1);
                        },
                      )),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 体重记录
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('⚖️ 体重记录', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      '当前: ${profile.weight}kg · 目标: ${profile.targetWeight?.toStringAsFixed(1) ?? '未设定'}kg',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _weightCtrl,
                            decoration: const InputDecoration(
                              labelText: '今日体重 (kg)', isDense: true,
                              prefixIcon: Icon(Icons.monitor_weight, size: 20),
                            ),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(onPressed: _updateWeight, child: const Text('更新')),
                      ],
                    ),
                    if (profile.targetWeight != null && profile.weight > profile.targetWeight!) ...[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: (1 - (profile.weight - profile.targetWeight!) /
                            (profile.weight - profile.targetWeight!).abs().clamp(1, 50)).clamp(0.0, 1.0),
                        color: Colors.green,
                      ),
                      const SizedBox(height: 4),
                      Text('距离目标还有 ${(profile.weight - profile.targetWeight!).toStringAsFixed(1)}kg',
                          style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 身体数据报告（使用公式计算）
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('📊 身体数据报告（医学公式）', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    _formulaRow('基础代谢 (Mifflin-St Jeor)', '${(report['bmr'] as num?)?.round() ?? '--'} kcal'),
                    _formulaRow('每日消耗 (TDEE)', '${(report['tdee'] as num?)?.round() ?? '--'} kcal'),
                    _formulaRow('BMI 指数', '${(report['bmi'] as num?)?.toStringAsFixed(1) ?? '--'} (${report['bmiCategory'] ?? '--'})'),
                    if (report['bodyFat'] != null)
                      _formulaRow('体脂率 (US Navy)', '${(report['bodyFat'] as num).toStringAsFixed(1)}%'),
                    if (report['ffmi'] != null)
                      _formulaRow('FFMI 指数', '${(report['ffmi'] as num).toStringAsFixed(2)}'),
                    _formulaRow('理想体重 (Devine)', '${(report['idealWeight'] as num?)?.toStringAsFixed(1) ?? '--'} kg'),
                    const Divider(),
                    Text(
                      FormulaService.bmiCategory(report['bmi'] as double? ?? 0) == '正常'
                          ? '✅ 身体状况良好，继续保持！'
                          : '💡 建议关注饮食和训练，逐步改善体成分',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 补剂入口
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Colors.purple,
                  child: Icon(Icons.medication, color: Colors.white),
                ),
                title: const Text('补剂管理'),
                subtitle: Text(
                  provider.supplements.isEmpty ? '暂无补剂' : '${provider.supplements.length} 种补剂',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const SupplementScreen())),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _waterBtn(AppProvider provider, double amount, String label) {
    return OutlinedButton(
      onPressed: () => provider.updateWaterIntake(amount),
      child: Text(label),
    );
  }

  Widget _formulaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  void _updateWeight() {
    final weight = double.tryParse(_weightCtrl.text);
    if (weight == null || weight <= 0) return;

    final provider = context.read<AppProvider>();
    final profile = provider.profile!;
    final updated = profile.copyWith(weight: weight);
    provider.updateProfile(updated);
    _weightCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ 体重已更新')));
  }
}
