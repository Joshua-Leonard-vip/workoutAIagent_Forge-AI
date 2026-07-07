import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/meal_record.dart';
import '../providers/app_provider.dart';

class SupplementScreen extends StatefulWidget {
  const SupplementScreen({super.key});

  @override
  State<SupplementScreen> createState() => _SupplementScreenState();
}

class _SupplementScreenState extends State<SupplementScreen> {
  final _nameCtrl = TextEditingController();
  final _dosageCtrl = TextEditingController();
  final _frequencyCtrl = TextEditingController(text: '每日');
  final _reasonCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _dosageCtrl.dispose();
    _frequencyCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final supplements = provider.supplements;

    return Scaffold(
      appBar: AppBar(
        title: const Text('补剂管理'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            tooltip: 'AI 推荐补剂',
            onPressed: provider.isLoading ? null : () => _generateRecommendations(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // AI 推荐区域
            Card(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome, color: Theme.of(context).colorScheme.onTertiaryContainer),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('AI 补剂推荐',
                              style: TextStyle(fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.onTertiaryContainer)),
                          const SizedBox(height: 4),
                          Text('根据你的身体数据和训练目标，AI 为你推荐合适的补剂',
                              style: TextStyle(fontSize: 12,
                                  color: Theme.of(context).colorScheme.onTertiaryContainer.withAlpha(180))),
                        ],
                      ),
                    ),
                    FilledButton.tonal(
                      onPressed: () => _generateRecommendations(context),
                      child: const Text('生成推荐'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (provider.isLoading)
              const Center(child: CircularProgressIndicator()),

            // 补剂列表
            Text('我的补剂', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),

            if (supplements.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(Icons.medication, size: 48, color: Colors.grey.shade300),
                      const SizedBox(height: 8),
                      const Text('还没有补剂记录', style: TextStyle(color: Colors.grey)),
                      const SizedBox(height: 4),
                      const Text('点击上方按钮让 AI 为你推荐', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
              ),

            ...supplements.map((s) => Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: s.isAiRecommended ? Colors.purple.shade100 : Colors.grey.shade200,
                  child: Icon(s.isAiRecommended ? Icons.auto_awesome : Icons.medication,
                      size: 18,
                      color: s.isAiRecommended ? Colors.purple : Colors.grey),
                ),
                title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${s.dosage} · ${s.frequency}\n${s.reason}',
                    style: const TextStyle(fontSize: 12)),
                isThreeLine: true,
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => provider.removeSupplement(s.id!),
                ),
              ),
            )),
            const SizedBox(height: 16),

            // 手动添加
            Text('手动添加补剂', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: '补剂名称', isDense: true,
                          prefixIcon: Icon(Icons.medication, size: 20)),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _dosageCtrl,
                            decoration: const InputDecoration(labelText: '用量', isDense: true,
                                hintText: '如：5g'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _frequencyCtrl,
                            decoration: const InputDecoration(labelText: '频率', isDense: true,
                                hintText: '每日'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _reasonCtrl,
                      decoration: const InputDecoration(labelText: '理由（选填）', isDense: true,
                          hintText: '如：增肌期蛋白补充'),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _addSupplement,
                      icon: const Icon(Icons.add),
                      label: const Text('添加'),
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

  void _addSupplement() {
    final name = _nameCtrl.text.trim();
    final dosage = _dosageCtrl.text.trim();
    if (name.isEmpty || dosage.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('请填写名称和用量')));
      return;
    }

    final provider = context.read<AppProvider>();
    final sup = Supplement(
      id: const Uuid().v4(),
      userId: provider.profile!.id,
      name: name,
      dosage: dosage,
      frequency: _frequencyCtrl.text.trim().isEmpty ? '每日' : _frequencyCtrl.text.trim(),
      reason: _reasonCtrl.text.trim(),
    );
    provider.addSupplement(sup);

    _nameCtrl.clear();
    _dosageCtrl.clear();
    _reasonCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ 补剂已添加')));
  }

  void _generateRecommendations(BuildContext context) {
    final provider = context.read<AppProvider>();
    provider.generateSupplementRecommendations().then((_) {
      if (provider.error != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(provider.error!)));
      }
    });
  }
}
