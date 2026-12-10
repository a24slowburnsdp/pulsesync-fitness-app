import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/workout_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/api_service.dart';

class WorkoutFormScreen extends StatefulWidget {
  final WorkoutModel? workout;

  const WorkoutFormScreen({super.key, this.workout});

  @override
  State<WorkoutFormScreen> createState() => _WorkoutFormScreenState();
}

class _WorkoutFormScreenState extends State<WorkoutFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _durationController;
  late TextEditingController _caloriesController;
  late TextEditingController _notesController;

  late String _category;
  late String _intensity;
  late DateTime _performedAt;
  late List<ExerciseItem> _exercises;
  bool _isSaving = false;

  static const List<String> _categories = [
    'Strength',
    'Cardio',
    'HIIT',
    'Flexibility',
    'Recovery',
  ];

  bool get _isEditing => widget.workout != null;

  @override
  void initState() {
    super.initState();
    final w = widget.workout;
    _titleController = TextEditingController(text: w?.title ?? '');
    _durationController = TextEditingController(
      text: w != null ? w.durationMinutes.toString() : '30',
    );
    _caloriesController = TextEditingController(
      text: w != null ? w.caloriesBurned.toString() : '200',
    );
    _notesController = TextEditingController(text: w?.notes ?? '');
    _category = w?.category ?? 'Strength';
    _intensity = w?.intensity ?? 'Moderate';
    _performedAt = w?.performedAt ?? DateTime.now();
    _exercises = List<ExerciseItem>.from(w?.exercises ?? []);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _durationController.dispose();
    _caloriesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _performedAt,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _performedAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _performedAt.hour,
        _performedAt.minute,
      );
    });
  }

  Future<void> _addExerciseDialog() async {
    final nameCtrl = TextEditingController();
    final setsCtrl = TextEditingController(text: '3');
    final repsCtrl = TextEditingController(text: '10');
    final dialogFormKey = GlobalKey<FormState>();

    final added = await showDialog<ExerciseItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Exercise'),
        content: Form(
          key: dialogFormKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Exercise Name'),
                validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: setsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Sets'),
                      validator: (v) =>
                      (int.tryParse(v ?? '') ?? 0) > 0 ? null : 'Invalid',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: repsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Reps'),
                      validator: (v) =>
                      (int.tryParse(v ?? '') ?? 0) > 0 ? null : 'Invalid',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(80, 40)),
            onPressed: () {
              if (!dialogFormKey.currentState!.validate()) return;
              Navigator.pop(
                ctx,
                ExerciseItem(
                  name: nameCtrl.text.trim(),
                  sets: int.parse(setsCtrl.text),
                  reps: int.parse(repsCtrl.text),
                ),
              );
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (added != null) {
      setState(() => _exercises.add(added));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final auth = context.read<AuthProvider>();
    final sync = context.read<SyncProvider>();
    final workoutProv = context.read<WorkoutProvider>();

    try {
      final String msg;
      if (_isEditing) {
        msg = await workoutProv.updateWorkout(
          token: auth.token,
          isOnline: sync.isOnline,
          existing: widget.workout!,
          title: _titleController.text,
          category: _category,
          durationMinutes: int.parse(_durationController.text),
          caloriesBurned: int.parse(_caloriesController.text),
          intensity: _intensity,
          exercises: _exercises,
          notes: _notesController.text,
          performedAt: _performedAt,
        );
      } else {
        msg = await workoutProv.addWorkout(
          token: auth.token,
          isOnline: sync.isOnline,
          title: _titleController.text,
          category: _category,
          durationMinutes: int.parse(_durationController.text),
          caloriesBurned: int.parse(_caloriesController.text),
          intensity: _intensity,
          exercises: _exercises,
          notes: _notesController.text,
          performedAt: _performedAt,
        );
      }

      await sync.refreshPendingQueue();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppTheme.dangerRed),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Workout' : 'Log Workout'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Workout Title (e.g. Upper Body Strength)',
                  prefixIcon: Icon(Icons.title),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Please enter a workout title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              const Text(
                'Category',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _categories.map((cat) {
                  return ChoiceChip(
                    label: Text(cat),
                    selected: _category == cat,
                    selectedColor: AppTheme.primaryTeal.withValues(alpha: 0.2),
                    onSelected: (_) => setState(() => _category = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text(
                'Intensity',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'Low', label: Text('Low')),
                  ButtonSegment(value: 'Moderate', label: Text('Moderate')),
                  ButtonSegment(value: 'High', label: Text('High')),
                ],
                selected: {_intensity},
                onSelectionChanged: (set) {
                  setState(() => _intensity = set.first);
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Duration (min)',
                        prefixIcon: Icon(Icons.timer_outlined),
                      ),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        if (n == null || n < 1 || n > 600) {
                          return 'Enter 1-600 min';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _caloriesController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Calories (kcal)',
                        prefixIcon: Icon(Icons.local_fire_department_outlined),
                      ),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        if (n == null || n < 0) {
                          return 'Enter >= 0';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                tileColor: Colors.white,
                leading: const Icon(Icons.calendar_today_outlined),
                title: const Text('Workout Date'),
                subtitle: Text(DateFormat('EEE, MMM d, yyyy').format(_performedAt)),
                trailing: const Text('Change',
                    style: TextStyle(
                      color: AppTheme.primaryTeal,
                      fontWeight: FontWeight.w600,
                    )),
                onTap: _pickDate,
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Exercises (Optional)',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  TextButton.icon(
                    onPressed: _addExerciseDialog,
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Add Exercise'),
                  ),
                ],
              ),
              if (_exercises.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No exercises added yet.',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                  ),
                )
              else
                ...List.generate(_exercises.length, (i) {
                  final ex = _exercises[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      dense: true,
                      title: Text(ex.name,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${ex.sets} sets × ${ex.reps} reps'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: AppTheme.dangerRed),
                        onPressed: () {
                          setState(() => _exercises.removeAt(i));
                        },
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Session Notes (Optional)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
                    : Text(_isEditing ? 'Update Workout' : 'Save Workout'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}