import 'package:flutter/material.dart';
import 'package:fitsense/models/workout_program_model.dart';
import 'package:fitsense/services/workout_service.dart';
import 'package:fitsense/theme/app_colors.dart';
import 'package:uuid/uuid.dart';

const double kBorderRadius = 16.0;
const double kSpacing = 16.0;

class WorkoutProgramPage extends StatefulWidget {
  const WorkoutProgramPage({super.key});

  @override
  State<WorkoutProgramPage> createState() => _WorkoutProgramPageState();
}

class _WorkoutProgramPageState extends State<WorkoutProgramPage> {
  late final WorkoutService _workoutService;

  @override
  void initState() {
    super.initState();
    _workoutService = WorkoutService();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Workout Programs',
            style: TextStyle(
                color: AppColors.textLight,
                fontWeight: FontWeight.bold,
                fontSize: 24)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.backgroundGradient,
        ),
        child: StreamBuilder<List<WorkoutProgram>>(
          stream: _workoutService.getWorkoutPrograms(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'No workout programs yet. Add one!',
                      style: TextStyle(color: AppColors.textLight, fontSize: 18),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => _showChooseProgramDialog(context, _workoutService),
                      icon: const Icon(Icons.add, color: AppColors.primaryDark),
                      label: const Text('Add Program', style: TextStyle(color: AppColors.primaryDark)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentGreen,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kBorderRadius)),
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                    )
                  ],
                ),
              );
            }

            final programs = snapshot.data!;
            return ListView.builder(
              padding: const EdgeInsets.only(top: 120),
              itemCount: programs.length,
              itemBuilder: (context, index) {
                final program = programs[index];
                return ProgramCard(
                  program: program,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            WorkoutProgramDetailPage(program: program),
                      ),
                    );
                  },
                  onDelete: () =>
                      _workoutService.deleteWorkoutProgram(program.id),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showChooseProgramDialog(context, _workoutService),
        backgroundColor: AppColors.accentGreen,
        child: const Icon(Icons.add, color: AppColors.primaryDark),
      ),
    );
  }

  Future<void> _showChooseProgramDialog(
      BuildContext context, WorkoutService workoutService) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceDark,
        title: const Text('Choose a Program',
            style: TextStyle(color: AppColors.textLight)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildProgramOptionWithStart(context, 'Push Pull Legs', (startDay) async {
              final id = await workoutService.createWorkoutProgram('Push Pull Legs', startDay: startDay);
              if (id != null && context.mounted) {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => WorkoutProgramDetailPage(program: WorkoutProgram.withStartDay(id: id, name: 'Push Pull Legs', startDay: startDay))));
              }
            }),
            _buildProgramOptionWithStart(context, 'Full Body', (startDay) async {
              final id = await workoutService.createWorkoutProgram('Full Body', startDay: startDay);
              if (id != null && context.mounted) {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => WorkoutProgramDetailPage(program: WorkoutProgram.withStartDay(id: id, name: 'Full Body', startDay: startDay))));
              }
            }),
            _buildProgramOptionWithStart(context, 'Upper/Lower', (startDay) async {
              final id = await workoutService.createWorkoutProgram('Upper/Lower', startDay: startDay);
              if (id != null && context.mounted) {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => WorkoutProgramDetailPage(program: WorkoutProgram.withStartDay(id: id, name: 'Upper/Lower', startDay: startDay))));
              }
            }),
            _buildProgramOption(context, 'Custom Program', () => _showAddCustomProgramDialog(context, workoutService)),
          ],
        ),
      ),
    );
  }

  Widget _buildProgramOption(BuildContext context, String title, VoidCallback onTap) {
    return ListTile(
      title: Text(title, style: const TextStyle(color: AppColors.textLight)),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }

  Widget _buildProgramOptionWithStart(BuildContext context, String title, Function(int?) onCreate) {
    return ListTile(
      title: Text(title, style: const TextStyle(color: AppColors.textLight)),
      onTap: () async {
        // close the chooser
        Navigator.pop(context);
        final start = await showDialog<int?>(
          context: context,
          builder: (ctx) {
            int? selected = 1;
            return AlertDialog(
              backgroundColor: AppColors.surfaceDark,
              title: const Text('Select start day', style: TextStyle(color: AppColors.textLight)),
              content: StatefulBuilder(builder: (context, setState) {
                return DropdownButtonFormField<int>(
                  initialValue: selected,
                  decoration: const InputDecoration(labelText: 'Start Day', labelStyle: TextStyle(color: AppColors.textLight)),
                  items: List.generate(7, (i) => i + 1).map((d) {
                    final names = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
                    return DropdownMenuItem(value: d, child: Text(names[d-1], style: const TextStyle(color: AppColors.textLight)));
                  }).toList(),
                  onChanged: (v) => setState(() => selected = v),
                );
              }),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, null), child: const Text('Cancel', style: TextStyle(color: AppColors.textLight))),
                ElevatedButton(onPressed: () => Navigator.pop(ctx, selected), style: ElevatedButton.styleFrom(backgroundColor: AppColors.accentGreen), child: const Text('Create', style: TextStyle(color: AppColors.primaryDark))),
              ],
            );
          },
        );
        if (start != null) {
          await onCreate(start);
        }
      },
    );
  }

  Future<void> _showAddCustomProgramDialog(
      BuildContext context, WorkoutService workoutService) async {
    final nameController = TextEditingController();
    final dayController = TextEditingController();
    List<String> days = [];
    int selectedStartDay = 1;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: AppColors.surfaceDark,
              title: const Text('New Custom Program',
                  style: TextStyle(color: AppColors.textLight)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      style: const TextStyle(color: AppColors.textLight),
                      decoration: const InputDecoration(
                        labelText: 'Program Name',
                        labelStyle: TextStyle(color: AppColors.textLight),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      initialValue: selectedStartDay,
                      decoration: const InputDecoration(labelText: 'Start Day', labelStyle: TextStyle(color: AppColors.textLight)),
                      items: List.generate(7, (i) => i + 1).map((d) {
                        final names = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
                        return DropdownMenuItem(value: d, child: Text(names[d-1], style: const TextStyle(color: AppColors.textLight)));
                      }).toList(),
                      onChanged: (v) => setState(() => selectedStartDay = v ?? 1),
                    ),
                    const SizedBox(height: 8),
                    ...days.map((day) => ListTile(
                          title: Text(day, style: const TextStyle(color: AppColors.textLight)),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.redAccent),
                            onPressed: () {
                              setState(() {
                                days.remove(day);
                              });
                            },
                          ),
                        )),
                    TextField(
                      controller: dayController,
                      style: const TextStyle(color: AppColors.textLight),
                      decoration: InputDecoration(
                        labelText: 'Add a Day',
                        labelStyle: const TextStyle(color: AppColors.textLight),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.add, color: AppColors.accentGreen),
                          onPressed: () {
                            if (dayController.text.isNotEmpty) {
                              setState(() {
                                days.add(dayController.text);
                                dayController.clear();
                              });
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel',
                      style: TextStyle(color: AppColors.textLight)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.isNotEmpty && days.isNotEmpty) {
                      final id = await workoutService.createWorkoutProgram(nameController.text, days: days, startDay: selectedStartDay);
                      Navigator.pop(context);
                      if (id != null && context.mounted) {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => WorkoutProgramDetailPage(program: WorkoutProgram.withStartDay(id: id, name: nameController.text, startDay: selectedStartDay))));
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentGreen),
                  child: const Text('Create',
                      style: TextStyle(color: AppColors.primaryDark)),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class ProgramCard extends StatelessWidget {
  final WorkoutProgram program;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const ProgramCard(
      {super.key,
      required this.program,
      required this.onTap,
      required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surfaceDark.withAlpha(204),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kBorderRadius)),
      elevation: 8,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(kBorderRadius),
        child: Padding(
          padding: const EdgeInsets.all(kSpacing),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(program.name,
                      style: const TextStyle(
                          color: AppColors.textLight,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.redAccent),
                    onPressed: onDelete,
                  ),
                ],
              ),
              if (program.days.isNotEmpty)
                const SizedBox(height: 10),
              if (program.days.isNotEmpty)
                Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  children: program.days
                      .map((day) => Chip(
                            label: Text(day.name,
                                style: const TextStyle(color: AppColors.primaryDark)),
                            backgroundColor: AppColors.accentGreen,
                          ))
                      .toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class WorkoutProgramDetailPage extends StatefulWidget {
  final WorkoutProgram program;

  const WorkoutProgramDetailPage({super.key, required this.program});

  @override
  State<WorkoutProgramDetailPage> createState() =>
      _WorkoutProgramDetailPageState();
}

class _WorkoutProgramDetailPageState extends State<WorkoutProgramDetailPage> {
  final WorkoutService _workoutService = WorkoutService();

  void _addDay() {
    final newDay =
        WorkoutDay(id: const Uuid().v4(), name: 'New Day', exercises: []);
    _workoutService.saveWorkoutDay(widget.program.id, newDay);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(widget.program.name,
            style: const TextStyle(
                color: AppColors.textLight,
                fontWeight: FontWeight.bold,
                fontSize: 24)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.backgroundGradient,
        ),
        child: StreamBuilder<List<WorkoutDay>>(
          stream: _workoutService.getWorkoutDays(widget.program.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'No days in this program yet. Add one!',
                      style: TextStyle(color: AppColors.textLight, fontSize: 18),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _addDay,
                      icon: const Icon(Icons.add, color: AppColors.primaryDark),
                      label: const Text('Add Day', style: TextStyle(color: AppColors.primaryDark)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentGreen,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kBorderRadius)),
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                    )
                  ],
                ),
              );
            }

            final days = snapshot.data!;
            return ListView.builder(
              padding: const EdgeInsets.only(top: 120),
              itemCount: days.length,
              itemBuilder: (context, index) {
                final day = days[index];
                return WorkoutDayCard(
                  programId: widget.program.id,
                  day: day,
                  onDelete: () => _workoutService.deleteWorkoutDay(
                      widget.program.id, day.id),
                  onChanged: (updatedDay) => _workoutService.saveWorkoutDay(
                      widget.program.id, updatedDay),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addDay,
        backgroundColor: AppColors.accentGreen,
        child: const Icon(Icons.add, color: AppColors.primaryDark),
      ),
    );
  }
}

class WorkoutDayCard extends StatefulWidget {
  final String programId;
  final WorkoutDay day;
  final VoidCallback onDelete;
  final Function(WorkoutDay) onChanged;

  const WorkoutDayCard({
    super.key,
    required this.programId,
    required this.day,
    required this.onDelete,
    required this.onChanged,
  });

  @override
  State<WorkoutDayCard> createState() => _WorkoutDayCardState();
}

class _WorkoutDayCardState extends State<WorkoutDayCard> {
  final WorkoutService _workoutService = WorkoutService();

  void _addExercise() {
    final newExercise = Exercise(name: 'New Exercise', sets: [ExerciseSet(reps: 0, weight: 0)]);
    _workoutService.addExerciseToDay(widget.programId, widget.day.id, newExercise);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surfaceDark.withAlpha(204),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kBorderRadius)),
      elevation: 8,
      child: Padding(
        padding: const EdgeInsets.all(kSpacing),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: widget.day.name,
                    style: const TextStyle(
                        color: AppColors.textLight,
                        fontSize: 22,
                        fontWeight: FontWeight.bold),
                    decoration: const InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: 'Day Name',
                      hintStyle: TextStyle(
                          color: AppColors.textLight,
                          fontSize: 22,
                          fontWeight: FontWeight.bold),
                    ),
                    onChanged: (value) {
                      widget.day.name = value;
                      widget.onChanged(widget.day);
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                  onPressed: widget.onDelete,
                ),
              ],
            ),
            const Divider(color: AppColors.accentGreen, thickness: 1, height: 20),
            ...widget.day.exercises.map((exercise) => ExerciseCard(
                programId: widget.programId,
                dayId: widget.day.id,
                exercise: exercise)),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: _addExercise,
                icon: const Icon(Icons.add, color: AppColors.primaryDark),
                label: const Text('Add Exercise',
                    style: TextStyle(color: AppColors.primaryDark)),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentGreen,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ExerciseCard extends StatefulWidget {
  final String programId;
  final String dayId;
  final Exercise exercise;

  const ExerciseCard(
      {super.key,
      required this.programId,
      required this.dayId,
      required this.exercise});

  @override
  State<ExerciseCard> createState() => _ExerciseCardState();
}

class _ExerciseCardState extends State<ExerciseCard> {
  final WorkoutService _workoutService = WorkoutService();

  void _addSet() {
    setState(() {
      widget.exercise.sets.add(ExerciseSet(reps: 0, weight: 0));
    });
    _workoutService.updateExerciseInDay(
        widget.programId, widget.dayId, widget.exercise);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            initialValue: widget.exercise.name,
            style: const TextStyle(
                color: AppColors.textLight,
                fontSize: 18,
                fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: 'Exercise Name',
              hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 18),
              suffixIcon: IconButton(
                icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                onPressed: () => _workoutService.deleteExerciseFromDay(
                    widget.programId, widget.dayId, widget.exercise.id),
              ),
            ),
            onChanged: (value) {
              widget.exercise.name = value;
              _workoutService.updateExerciseInDay(
                  widget.programId, widget.dayId, widget.exercise);
            },
          ),
          const SizedBox(height: 8),
          ...widget.exercise.sets.map((set) => SetRow(
              set: set,
              onChanged: (updatedSet) {
                final setIndex =
                    widget.exercise.sets.indexWhere((s) => s.id == updatedSet.id);
                if (setIndex != -1) {
                  setState(() {
                    widget.exercise.sets[setIndex] = updatedSet;
                  });
                  _workoutService.updateExerciseInDay(
                      widget.programId, widget.dayId, widget.exercise);
                }
              },
              onDelete: () {
                setState(() {
                  widget.exercise.sets.removeWhere((s) => s.id == set.id);
                });
                _workoutService.updateExerciseInDay(
                    widget.programId, widget.dayId, widget.exercise);
              })),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed: _addSet,
            icon: const Icon(Icons.add, color: AppColors.primaryDark, size: 16),
            label: const Text('Add Set', style: TextStyle(color: AppColors.primaryDark)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentGreen.withAlpha(204),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            ),
          )
        ],
      ),
    );
  }
}

class SetRow extends StatelessWidget {
  final ExerciseSet set;
  final Function(ExerciseSet) onChanged;
  final VoidCallback onDelete;

  const SetRow(
      {super.key, required this.set, required this.onChanged, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextFormField(
            initialValue: set.reps.toString(),
            style: const TextStyle(color: AppColors.textLight),
            decoration: const InputDecoration(
              labelText: 'Reps',
              labelStyle: TextStyle(color: AppColors.textLight),
            ),
            keyboardType: TextInputType.number,
            onChanged: (value) {
              final newReps = int.tryParse(value);
              if (newReps != null) {
                onChanged(ExerciseSet(id: set.id, reps: newReps, weight: set.weight));
              }
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextFormField(
            initialValue: set.weight.toString(),
            style: const TextStyle(color: AppColors.textLight),
            decoration: const InputDecoration(
              labelText: 'Weight',
              labelStyle: TextStyle(color: AppColors.textLight),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (value) {
              final newWeight = double.tryParse(value);
              if (newWeight != null) {
                onChanged(ExerciseSet(id: set.id, reps: set.reps, weight: newWeight));
              }
            },
          ),
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
          onPressed: onDelete,
        )
      ],
    );
  }
}
