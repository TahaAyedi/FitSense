import 'package:flutter/material.dart';
import 'package:fitsense/models/workout_program_model.dart';
import 'package:fitsense/services/workout_service.dart';
import 'package:fitsense/theme/app_colors.dart';
import 'package:uuid/uuid.dart';

// --- Global Theme Adjustments for Modern Look ---
const double kBorderRadius = 12.0;
const double kSpacing = 16.0;

class WorkoutProgramPage extends StatelessWidget {
  const WorkoutProgramPage({super.key});

  @override
  Widget build(BuildContext context) {
    final WorkoutService workoutService = WorkoutService();

    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      appBar: AppBar(
        title: const Text('Workout Programs', style: TextStyle(color: AppColors.textLight)),
        backgroundColor: AppColors.surfaceDark,
      ),
      body: StreamBuilder<List<WorkoutProgram>>(
        stream: workoutService.getWorkoutPrograms(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'No workout programs yet. Add one!',
                style: TextStyle(color: AppColors.textLight, fontSize: 18),
              ),
            );
          }

          final programs = snapshot.data!;
          return ListView.builder(
            itemCount: programs.length,
            itemBuilder: (context, index) {
              final program = programs[index];
              return Card(
                color: AppColors.surfaceDark,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text(program.name, style: const TextStyle(color: AppColors.textLight)),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => workoutService.deleteWorkoutProgram(program.id),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WorkoutProgramDetailPage(program: program),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddProgramDialog(context, workoutService),
        backgroundColor: AppColors.accentGreen,
        child: const Icon(Icons.add, color: AppColors.primaryDark),
      ),
    );
  }

  Future<void> _showAddProgramDialog(BuildContext context, WorkoutService workoutService) async {
    final nameController = TextEditingController();
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceDark,
          title: const Text('New Workout Program', style: TextStyle(color: AppColors.textLight)),
          content: TextField(
            controller: nameController,
            style: const TextStyle(color: AppColors.textLight),
            decoration: const InputDecoration(
              labelText: 'Program Name',
              labelStyle: TextStyle(color: AppColors.textLight),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: AppColors.textLight)),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  workoutService.createWorkoutProgram(nameController.text);
                  Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.accentGreen),
              child: const Text('Create', style: TextStyle(color: AppColors.primaryDark)),
            ),
          ],
        );
      },
    );
  }
}

class WorkoutProgramDetailPage extends StatefulWidget {
  final WorkoutProgram program;

  const WorkoutProgramDetailPage({super.key, required this.program});

  @override
  State<WorkoutProgramDetailPage> createState() => _WorkoutProgramDetailPageState();
}

class _WorkoutProgramDetailPageState extends State<WorkoutProgramDetailPage> {
  final WorkoutService _workoutService = WorkoutService();

  void _addDay() {
    final newDay = WorkoutDay(id: const Uuid().v4(), name: 'New Day', exercises: []);
    _workoutService.saveWorkoutDay(widget.program.id, newDay);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      appBar: AppBar(
        title: Text(widget.program.name, style: const TextStyle(color: AppColors.textLight)),
        backgroundColor: AppColors.surfaceDark,
      ),
      body: StreamBuilder<List<WorkoutDay>>(
        stream: _workoutService.getWorkoutDays(widget.program.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'No days in this program yet. Add one!',
                style: TextStyle(color: AppColors.textLight, fontSize: 18),
              ),
            );
          }

          final days = snapshot.data!;
          return ListView.builder(
            itemCount: days.length,
            itemBuilder: (context, index) {
              final day = days[index];
              return WorkoutDayCard(
                day: day,
                onDelete: () => _workoutService.deleteWorkoutDay(widget.program.id, day.id),
                onChanged: (updatedDay) => _workoutService.saveWorkoutDay(widget.program.id, updatedDay),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addDay,
        backgroundColor: AppColors.accentGreen,
        child: const Icon(Icons.add, color: AppColors.primaryDark),
      ),
    );
  }
}

class WorkoutDayCard extends StatelessWidget {
  final WorkoutDay day;
  final VoidCallback onDelete;
  final Function(WorkoutDay) onChanged;

  const WorkoutDayCard({
    super.key,
    required this.day,
    required this.onDelete,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
        color: AppColors.surfaceDark,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kBorderRadius)),
        elevation: 5,
        child: Padding(
            padding: const EdgeInsets.all(kSpacing),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: day.name,
                      style: const TextStyle(
                          color: AppColors.textLight, fontSize: 20, fontWeight: FontWeight.bold),
                      decoration: const InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: 'Day Name',
                        hintStyle: TextStyle(color: AppColors.textLight, fontSize: 20),
                      ),
                      onChanged: (value) {
                        day.name = value;
                        onChanged(day);
                      },
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.redAccent),
                    onPressed: onDelete,
                  ),
                ],
              ),
              const Divider(color: AppColors.accentGreen, thickness: 1, height: 20),
            ])));
  }
}
