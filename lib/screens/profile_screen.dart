import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/user_profile.dart';
import '../providers/app_provider.dart';

class ProfileScreen extends StatefulWidget {
  final bool isSetup;
  const ProfileScreen({super.key, this.isSetup = false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _apiKeyCtrl = TextEditingController();
  final _doubaoKeyCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _targetWeightCtrl = TextEditingController();

  // Measurements
  final _neckCtrl = TextEditingController();
  final _shouldersCtrl = TextEditingController();
  final _chestCtrl = TextEditingController();
  final _bicepLCtrl = TextEditingController();
  final _bicepRCtrl = TextEditingController();
  final _waistCtrl = TextEditingController();
  final _hipCtrl = TextEditingController();
  final _thighLCtrl = TextEditingController();
  final _thighRCtrl = TextEditingController();
  final _calfLCtrl = TextEditingController();
  final _calfRCtrl = TextEditingController();

  Gender _gender = Gender.male;
  FitnessGoal _goal = FitnessGoal.buildMuscle;
  ActivityLevel _activity = ActivityLevel.moderate;
  DateTime _birthDate = DateTime(2000);
  bool _showMeasurements = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final profile = context.read<AppProvider>().profile;
      if (profile != null && !widget.isSetup) {
        _populate(profile);
      }
    });
  }

  void _populate(UserProfile p) {
    _nameCtrl.text = p.name;
    _apiKeyCtrl.text = p.apiKey ?? '';
    _doubaoKeyCtrl.text = p.doubaoApiKey ?? '';
    _heightCtrl.text = p.height.toString();
    _weightCtrl.text = p.weight.toString();
    _targetWeightCtrl.text = p.targetWeight?.toString() ?? '';
    _gender = p.gender;
    _goal = p.fitnessGoal;
    _activity = p.activityLevel;
    _birthDate = p.birthDate;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _apiKeyCtrl.dispose();
    _doubaoKeyCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _targetWeightCtrl.dispose();
    _neckCtrl.dispose();
    _shouldersCtrl.dispose();
    _chestCtrl.dispose();
    _bicepLCtrl.dispose();
    _bicepRCtrl.dispose();
    _waistCtrl.dispose();
    _hipCtrl.dispose();
    _thighLCtrl.dispose();
    _thighRCtrl.dispose();
    _calfLCtrl.dispose();
    _calfRCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final isEdit = !widget.isSetup && provider.hasProfile;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? '编辑个人资料' : '创建个人资料'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 性别选择
              Text('性别', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              SegmentedButton<Gender>(
                segments: const [
                  ButtonSegment(value: Gender.male, label: Text('男 ♂'), icon: Icon(Icons.male)),
                  ButtonSegment(value: Gender.female, label: Text('女 ♀'), icon: Icon(Icons.female)),
                ],
                selected: {_gender},
                onSelectionChanged: (s) => setState(() => _gender = s.first),
              ),
              const SizedBox(height: 16),

              // 基本信息
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: '姓名 / 昵称', prefixIcon: Icon(Icons.person)),
                validator: (v) => (v == null || v.isEmpty) ? '请输入姓名' : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _apiKeyCtrl,
                decoration: const InputDecoration(
                  labelText: 'DeepSeek API Key *必填',
                  hintText: 'sk-... 从 platform.deepseek.com 获取',
                  prefixIcon: Icon(Icons.key),
                ),
                obscureText: true,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return '请填写 API Key';
                  if (!v.trim().startsWith('sk-')) return 'API Key 格式不正确，应以 sk- 开头';
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _doubaoKeyCtrl,
                decoration: const InputDecoration(
                  labelText: '豆包 API Key（食物拍照识别）',
                  hintText: '从火山引擎方舟获取，留空则无拍照分析',
                  prefixIcon: Icon(Icons.image_search),
                ),
                obscureText: true,
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _heightCtrl,
                      decoration: const InputDecoration(labelText: '身高 (cm)', prefixIcon: Icon(Icons.height)),
                      keyboardType: TextInputType.number,
                      validator: (v) => (v == null || v.isEmpty) ? '必填' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _weightCtrl,
                      decoration: const InputDecoration(labelText: '体重 (kg)', prefixIcon: Icon(Icons.monitor_weight)),
                      keyboardType: TextInputType.number,
                      validator: (v) => (v == null || v.isEmpty) ? '必填' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _targetWeightCtrl,
                decoration: const InputDecoration(labelText: '目标体重 (kg, 选填)', prefixIcon: Icon(Icons.flag)),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),

              // 出生日期
              InkWell(
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _birthDate,
                    firstDate: DateTime(1940),
                    lastDate: DateTime.now(),
                  );
                  if (d != null) setState(() => _birthDate = d);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: '出生日期', prefixIcon: Icon(Icons.calendar_today)),
                  child: Text(
                    '${_birthDate.year}-${_birthDate.month.toString().padLeft(2, '0')}-${_birthDate.day.toString().padLeft(2, '0')}',
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 训练目标
              Text('训练目标', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: FitnessGoal.values.map((g) => ChoiceChip(
                  label: Text(_goalLabel(g)),
                  selected: _goal == g,
                  onSelected: (_) => setState(() => _goal = g),
                )).toList(),
              ),
              const SizedBox(height: 16),

              // 活动水平
              Text('活动水平', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              DropdownButtonFormField<ActivityLevel>(
                initialValue: _activity,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.directions_run)),
                items: ActivityLevel.values.map((a) => DropdownMenuItem(
                  value: a,
                  child: Text(_activityLabel(a)),
                )).toList(),
                onChanged: (v) => setState(() => _activity = v!),
              ),
              const SizedBox(height: 16),

              // 身体围度
              ExpansionTile(
                title: Text('身体围度 (选填)', style: Theme.of(context).textTheme.titleMedium),
                initiallyExpanded: _showMeasurements,
                onExpansionChanged: (v) => setState(() => _showMeasurements = v),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(children: [
                      _buildRow('颈围', 'cm', _neckCtrl),
                      _buildRow('肩宽', 'cm', _shouldersCtrl),
                      _buildRow('胸围', 'cm', _chestCtrl),
                      _buildRow('左臂围', 'cm', _bicepLCtrl),
                      _buildRow('右臂围', 'cm', _bicepRCtrl),
                      _buildRow('腰围', 'cm', _waistCtrl),
                      _buildRow('臀围', 'cm', _hipCtrl),
                      _buildRow('左大腿', 'cm', _thighLCtrl),
                      _buildRow('右大腿', 'cm', _thighRCtrl),
                      _buildRow('左小腿', 'cm', _calfLCtrl),
                      _buildRow('右小腿', 'cm', _calfRCtrl),
                    ]),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // 保存按钮
              FilledButton.icon(
                onPressed: provider.isLoading ? null : _save,
                icon: const Icon(Icons.save),
                label: Text(isEdit ? '保存修改' : '开始使用'),
                style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
              ),

              if (provider.error != null) ...[
                const SizedBox(height: 12),
                Text(provider.error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(String label, String unit, TextEditingController ctrl) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextFormField(
        controller: ctrl,
        decoration: InputDecoration(
          labelText: label,
          suffixText: unit,
          isDense: true,
        ),
        keyboardType: TextInputType.number,
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<AppProvider>();
    final uuid = const Uuid();

    final id = provider.profile?.id ?? uuid.v4();
    final profile = UserProfile(
      id: id,
      name: _nameCtrl.text.trim(),
      apiKey: _apiKeyCtrl.text.trim(),
      doubaoApiKey: _doubaoKeyCtrl.text.trim().isEmpty ? null : _doubaoKeyCtrl.text.trim(),
      gender: _gender,
      birthDate: _birthDate,
      height: double.parse(_heightCtrl.text),
      weight: double.parse(_weightCtrl.text),
      targetWeight: _targetWeightCtrl.text.isNotEmpty
          ? double.tryParse(_targetWeightCtrl.text)
          : null,
      fitnessGoal: _goal,
      activityLevel: _activity,
      createdAt: provider.profile?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await provider.saveProfile(profile);

    // Save measurements if any filled
    if (_anyMeasurementFilled()) {
      await provider.saveMeasurements(BodyMeasurements(
        id: uuid.v4(),
        userId: id,
        date: DateTime.now(),
        neck: _parseOpt(_neckCtrl),
        shoulders: _parseOpt(_shouldersCtrl),
        chest: _parseOpt(_chestCtrl),
        bicepLeft: _parseOpt(_bicepLCtrl),
        bicepRight: _parseOpt(_bicepRCtrl),
        waist: _parseOpt(_waistCtrl),
        hip: _parseOpt(_hipCtrl),
        thighLeft: _parseOpt(_thighLCtrl),
        thighRight: _parseOpt(_thighRCtrl),
        calfLeft: _parseOpt(_calfLCtrl),
        calfRight: _parseOpt(_calfRCtrl),
      ));
    }

    if (mounted) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      // If can't pop (shown directly by AppShell), saving triggers provider
      // rebuild and AppShell will auto-switch to main UI
    }
  }

  bool _anyMeasurementFilled() {
    final ctrls = [_neckCtrl, _shouldersCtrl, _chestCtrl, _bicepLCtrl, _bicepRCtrl,
      _waistCtrl, _hipCtrl, _thighLCtrl, _thighRCtrl, _calfLCtrl, _calfRCtrl];
    return ctrls.any((c) => c.text.isNotEmpty);
  }

  double? _parseOpt(TextEditingController c) =>
      c.text.isNotEmpty ? double.tryParse(c.text) : null;

  String _goalLabel(FitnessGoal g) {
    switch (g) {
      case FitnessGoal.loseFat: return '减脂';
      case FitnessGoal.buildMuscle: return '增肌';
      case FitnessGoal.maintain: return '保持';
      case FitnessGoal.improveEndurance: return '提升耐力';
      case FitnessGoal.bodyRecomposition: return '身体重塑';
    }
  }

  String _activityLabel(ActivityLevel a) {
    switch (a) {
      case ActivityLevel.sedentary: return '久坐不动';
      case ActivityLevel.light: return '轻度 (1-2次/周)';
      case ActivityLevel.moderate: return '中度 (3-5次/周)';
      case ActivityLevel.active: return '活跃 (6-7次/周)';
      case ActivityLevel.veryActive: return '高强度 (每天2次)';
    }
  }
}
