import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/training_plan.dart';
import '../../providers/app_provider.dart';
import '../../utils/constants.dart';

class TrainingDayEditor extends StatefulWidget {
  final TrainingDay trainingDay;
  const TrainingDayEditor({super.key, required this.trainingDay});

  @override
  State<TrainingDayEditor> createState() => _TrainingDayEditorState();
}

class _TrainingDayEditorState extends State<TrainingDayEditor> {
  late List<PlannedExercise> _exercises;

  @override
  void initState() {
    super.initState();
    _exercises = List.from(widget.trainingDay.exercises);
  }

  @override
  Widget build(BuildContext context) {
    final canSave = _hasChanges();

    return Scaffold(
      appBar: AppBar(
        title: Text('编辑 - ${widget.trainingDay.name}'),
        centerTitle: true,
        actions: [
          if (canSave)
            TextButton.icon(
              onPressed: _saveChanges,
              icon: const Icon(Icons.save),
              label: const Text('保存'),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _exercises.length,
              onReorderItem: _onReorder,
              buildDefaultDragHandles: false,
              itemBuilder: (context, index) {
                final ex = _exercises[index];
                return Card(
                  key: ValueKey(ex.id ?? ex.name + index.toString()),
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    // Drag handle
                    leading: ReorderableDragStartListener(
                      index: index,
                      child: const Icon(Icons.drag_handle, color: Colors.grey),
                    ),
                    title: Text(ex.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${ex.sets}组 × ${ex.reps} · 休息${ex.restSeconds}s · ${ex.muscleGroup}',
                        style: const TextStyle(fontSize: 12)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Up
                        IconButton(
                          icon: const Icon(Icons.keyboard_arrow_up, size: 20),
                          onPressed: index > 0 ? () => _moveUp(index) : null,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32),
                        ),
                        // Down
                        IconButton(
                          icon: const Icon(Icons.keyboard_arrow_down, size: 20),
                          onPressed: index < _exercises.length - 1 ? () => _moveDown(index) : null,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32),
                        ),
                        // Edit
                        IconButton(
                          icon: const Icon(Icons.edit, size: 18),
                          onPressed: () => _editExercise(index),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32),
                        ),
                        // Delete
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                          onPressed: () => _deleteExercise(index),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // Add button
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: _addExercise,
                icon: const Icon(Icons.add),
                label: const Text('添加动作'),
                style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _hasChanges() {
    if (_exercises.length != widget.trainingDay.exercises.length) return true;
    for (int i = 0; i < _exercises.length; i++) {
      if (_exercises[i].orderIndex != widget.trainingDay.exercises[i].orderIndex ||
          _exercises[i].name != widget.trainingDay.exercises[i].name ||
          _exercises[i].sets != widget.trainingDay.exercises[i].sets ||
          _exercises[i].reps != widget.trainingDay.exercises[i].reps) {
        return true;
      }
    }
    return false;
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      final item = _exercises.removeAt(oldIndex);
      _exercises.insert(newIndex, item);
      for (int i = 0; i < _exercises.length; i++) {
        _exercises[i] = PlannedExercise(
          id: _exercises[i].id,
          trainingDayId: _exercises[i].trainingDayId,
          name: _exercises[i].name,
          sets: _exercises[i].sets,
          reps: _exercises[i].reps,
          restSeconds: _exercises[i].restSeconds,
          muscleGroup: _exercises[i].muscleGroup,
          orderIndex: i,
        );
      }
    });
  }

  void _moveUp(int index) {
    if (index <= 0) return;
    _onReorder(index, index - 1);
  }

  void _moveDown(int index) {
    if (index >= _exercises.length - 1) return;
    _onReorder(index, index + 1);
  }

  // ========== Edit Dialog ==========

  void _editExercise(int index) {
    final ex = _exercises[index];
    final nameCtrl = TextEditingController(text: ex.name);
    final setsCtrl = TextEditingController(text: ex.sets.toString());
    final repsCtrl = TextEditingController(text: ex.reps);
    final restCtrl = TextEditingController(text: ex.restSeconds.toString());
    String muscleGroup = ex.muscleGroup;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('编辑动作'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: '动作名称')),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: TextField(controller: setsCtrl, decoration: const InputDecoration(labelText: '组数'), keyboardType: TextInputType.number)),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: repsCtrl, decoration: const InputDecoration(labelText: '次数', hintText: '8-12'))),
                ],
              ),
              const SizedBox(height: 8),
              TextField(controller: restCtrl, decoration: const InputDecoration(labelText: '休息(秒)'), keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: muscleGroup,
                decoration: const InputDecoration(labelText: '肌肉群'),
                items: AppConstants.muscleGroups.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                onChanged: (v) => muscleGroup = v ?? muscleGroup,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(onPressed: () {
            setState(() {
              _exercises[index] = PlannedExercise(
                id: ex.id,
                trainingDayId: ex.trainingDayId,
                name: nameCtrl.text.trim(),
                sets: int.tryParse(setsCtrl.text) ?? 3,
                reps: repsCtrl.text.trim(),
                restSeconds: int.tryParse(restCtrl.text) ?? 60,
                muscleGroup: muscleGroup,
                orderIndex: ex.orderIndex,
                notes: ex.notes,
              );
            });
            Navigator.pop(ctx);
          }, child: const Text('确定')),
        ],
      ),
    );
  }

  // ========== Add Dialog ==========

  void _addExercise() {
    final nameCtrl = TextEditingController();
    final setsCtrl = TextEditingController(text: '3');
    final repsCtrl = TextEditingController(text: '8-12');
    final restCtrl = TextEditingController(text: '60');
    String muscleGroup = '胸';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('添加动作'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: '动作名称')),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: TextField(controller: setsCtrl, decoration: const InputDecoration(labelText: '组数'), keyboardType: TextInputType.number)),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: repsCtrl, decoration: const InputDecoration(labelText: '次数', hintText: '8-12'))),
                ],
              ),
              const SizedBox(height: 8),
              TextField(controller: restCtrl, decoration: const InputDecoration(labelText: '休息(秒)'), keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: muscleGroup,
                decoration: const InputDecoration(labelText: '肌肉群'),
                items: AppConstants.muscleGroups.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                onChanged: (v) => muscleGroup = v ?? muscleGroup,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(onPressed: () {
            final name = nameCtrl.text.trim();
            if (name.isEmpty) return;
            setState(() {
              _exercises.add(PlannedExercise(
                id: const Uuid().v4(),
                trainingDayId: widget.trainingDay.id ?? '',
                name: name,
                sets: int.tryParse(setsCtrl.text) ?? 3,
                reps: repsCtrl.text.trim(),
                restSeconds: int.tryParse(restCtrl.text) ?? 60,
                muscleGroup: muscleGroup,
                orderIndex: _exercises.length,
              ));
            });
            Navigator.pop(ctx);
          }, child: const Text('添加')),
        ],
      ),
    );
  }

  // ========== Delete ==========

  void _deleteExercise(int index) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除动作'),
        content: Text('确定删除「${_exercises[index].name}」吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(
            onPressed: () {
              setState(() => _exercises.removeAt(index));
              Navigator.pop(ctx);
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  // ========== Save ==========

  Future<void> _saveChanges() async {
    final provider = context.read<AppProvider>();
    final dayId = widget.trainingDay.id!;
    final originalIds = widget.trainingDay.exercises.map((e) => e.id).whereType<String>().toSet();
    final currentIds = _exercises.map((e) => e.id).whereType<String>().toSet();

    // Delete removed exercises
    for (final id in originalIds) {
      if (!currentIds.contains(id)) {
        await provider.deleteExercise(id);
      }
    }

    // Update / insert exercises
    for (final ex in _exercises) {
      if (ex.id != null && originalIds.contains(ex.id)) {
        await provider.updateExercise(ex);
      } else {
        await provider.addExercise(ex);
      }
    }

    // Reorder
    final orderedIds = _exercises.map((e) => e.id).whereType<String>().toList();
    await provider.reorderExercises(dayId, orderedIds);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ 已保存'), duration: Duration(seconds: 1)),
      );
      Navigator.pop(context);
    }
  }
}
