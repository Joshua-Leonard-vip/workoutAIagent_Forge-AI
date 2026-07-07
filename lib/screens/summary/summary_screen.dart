import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/app_provider.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  String _period = 'weekly'; // daily, weekly, monthly, yearly
  Map<String, dynamic>? _stats;
  String? _aiSummary;
  bool _loadingAI = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadStats());
  }

  Future<void> _loadStats() async {
    final provider = context.read<AppProvider>();
    DateTime start, end;
    final now = DateTime.now();

    switch (_period) {
      case 'daily':
        start = now; end = now;
        break;
      case 'weekly':
        start = now.subtract(Duration(days: now.weekday - 1));
        end = start.add(const Duration(days: 6));
        break;
      case 'monthly':
        start = DateTime(now.year, now.month, 1);
        end = DateTime(now.year, now.month + 1, 0);
        break;
      case 'yearly':
        start = DateTime(now.year, 1, 1);
        end = DateTime(now.year, 12, 31);
        break;
      default:
        start = now.subtract(const Duration(days: 7));
        end = now;
    }

    final stats = await provider.getPeriodSummary(start, end);
    setState(() => _stats = stats);
  }

  Future<void> _generateAISummary() async {
    setState(() => _loadingAI = true);
    try {
      final provider = context.read<AppProvider>();
      final summary = await provider.generateAISummary(_period);
      setState(() => _aiSummary = summary);
    } catch (_) {}
    setState(() => _loadingAI = false);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final report = provider.getHealthReport();

    return Scaffold(
      appBar: AppBar(
        title: const Text('数据总结'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 周期选择
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'daily', label: Text('日')),
                ButtonSegment(value: 'weekly', label: Text('周')),
                ButtonSegment(value: 'monthly', label: Text('月')),
                ButtonSegment(value: 'yearly', label: Text('年')),
              ],
              selected: {_period},
              onSelectionChanged: (s) {
                setState(() {
                  _period = s.first;
                  _aiSummary = null;
                });
                _loadStats();
              },
            ),
            const SizedBox(height: 16),

            // 统计卡片
            if (_stats != null) ...[
              Row(
                children: [
                  _statBox('训练天数', '${_stats!['training_days']}/${_stats!['total_days']}', Icons.fitness_center, Colors.green),
                  const SizedBox(width: 8),
                  _statBox('平均睡眠', '${(_stats!['avg_sleep'] as num).toStringAsFixed(1)}h', Icons.bedtime, Colors.indigo),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _statBox('饮水总量', '${(_stats!['total_water'] as num).toStringAsFixed(1)}L', Icons.water_drop, Colors.blue),
                  const SizedBox(width: 8),
                  _statBox('总热量', '${(_stats!['total_calories'] as num).round()}kcal', Icons.local_fire_department, Colors.orange),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _statBox('蛋白质', '${(_stats!['total_protein'] as num).round()}g', Icons.egg, Colors.red),
                  const SizedBox(width: 8),
                  _statBox('碳水', '${(_stats!['total_carbs'] as num).round()}g', Icons.grain, Colors.amber),
                ],
              ),
            ],

            const SizedBox(height: 16),

            // 身体数据趋势图
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('身体数据概览', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 180,
                      child: _stats != null && (_stats!['total_calories'] as num) > 0
                          ? PieChart(
                              PieChartData(
                                sections: [
                                  PieChartSectionData(
                                    value: (_stats!['total_protein'] as num).toDouble() * 4,
                                    title: '蛋白质',
                                    color: Colors.red, radius: 40, titleStyle: const TextStyle(fontSize: 11, color: Colors.white),
                                  ),
                                  PieChartSectionData(
                                    value: (_stats!['total_carbs'] as num).toDouble() * 4,
                                    title: '碳水',
                                    color: Colors.blue, radius: 40, titleStyle: const TextStyle(fontSize: 11, color: Colors.white),
                                  ),
                                  PieChartSectionData(
                                    value: (_stats!['total_fat'] as num).toDouble() * 9,
                                    title: '脂肪',
                                    color: Colors.amber, radius: 40, titleStyle: const TextStyle(fontSize: 11, color: Colors.white),
                                  ),
                                ],
                              ),
                            )
                          : const Center(child: Text('暂无数据')),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 身体报告
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('身体数据报告', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    _reportRow('BMI', '${(report['bmi'] as num?)?.toStringAsFixed(1) ?? '--'}', report['bmiCategory'] ?? ''),
                    _reportRow('BMR', '${(report['bmr'] as num?)?.round() ?? '--'} kcal', '基础代谢'),
                    _reportRow('TDEE', '${(report['tdee'] as num?)?.round() ?? '--'} kcal', '每日消耗'),
                    if (report['bodyFat'] != null)
                      _reportRow('体脂率', '${(report['bodyFat'] as num).toStringAsFixed(1)}%', 'US Navy公式'),
                    if (report['ffmi'] != null)
                      _reportRow('FFMI', '${(report['ffmi'] as num).toStringAsFixed(2)}', '去脂体重指数'),
                    _reportRow('理想体重', '${(report['idealWeight'] as num?)?.toStringAsFixed(1) ?? '--'} kg', 'Devine公式'),
                    const SizedBox(height: 8),
                    Text(
                      '每日饮水推荐: ${(report['water'] as num?)?.toStringAsFixed(1) ?? '--'} L',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // AI 总结
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('AI ${_periodLabel()}总结', style: Theme.of(context).textTheme.titleMedium),
                        TextButton.icon(
                          onPressed: _loadingAI ? null : _generateAISummary,
                          icon: const Icon(Icons.auto_awesome, size: 18),
                          label: const Text('生成'),
                        ),
                      ],
                    ),
                    if (_loadingAI)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    if (_aiSummary != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(_aiSummary!, style: const TextStyle(fontSize: 14, height: 1.6)),
                      ),
                    if (_aiSummary == null && !_loadingAI)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('点击「生成」让AI分析你的数据', style: TextStyle(color: Colors.grey)),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _statBox(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reportRow(String label, String value, String sub) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Row(
            children: [
              Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              Text(sub, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ],
      ),
    );
  }

  String _periodLabel() {
    switch (_period) {
      case 'daily': return '日';
      case 'weekly': return '周';
      case 'monthly': return '月';
      case 'yearly': return '年';
      default: return '';
    }
  }
}
