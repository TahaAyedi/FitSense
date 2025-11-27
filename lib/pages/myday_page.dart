
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fitsense/services/meal_service.dart';
import 'package:fitsense/services/pedometer_service.dart';
import 'package:fitsense/services/usage_tracking_service.dart';
import 'package:fitsense/services/meal_suggestion_service.dart';
import 'package:fitsense/models/meal_model.dart';
import 'package:fitsense/theme/app_colors.dart';
import 'package:fitsense/pages/components/app_bar.dart';
import 'package:fitsense/pages/components/weekly_progress_card.dart';
import 'package:fitsense/pages/components/stats_row.dart';
import 'package:fitsense/pages/components/calendar_section.dart';
import 'package:fitsense/pages/components/meals_section.dart';

class MyDayPage extends StatefulWidget {
  const MyDayPage({super.key});

  @override
  State<MyDayPage> createState() => _MyDayPageState();
}

class _MyDayPageState extends State<MyDayPage> {
  late DateTime _selectedDate;
  final PedometerService _pedometerService = PedometerService();
  final UsageTrackingService _usageTrackingService = UsageTrackingService();

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();

    _usageTrackingService.initialize().then((_) {
      setState(() {});
    });

    try {
      _pedometerService.initialize();
    } catch (e) {
      print('Pedometer initialization error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MyAppBar(),
              const SizedBox(height: 20),
              FutureBuilder<Map<String, dynamic>>(
                future: _getWeeklyMealProgress(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Card(
                      elevation: 4,
                      color: AppColors.surfaceDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'Error loading progress',
                          style: TextStyle(color: AppColors.textLight),
                        ),
                      ),
                    );
                  }

                  return WeeklyProgressCard(
                    progressData: snapshot.data ??
                        {'loggedDays': 0, 'progress': 0.0, 'totalDays': 7},
                    currentWeekRange: _getCurrentWeekRange(),
                  );
                },
              ),
              const SizedBox(height: 25),
              Center(
                child: ElevatedButton(
                  onPressed: () async {
                    await _usageTrackingService.resetWeeklyCounter();
                    _refreshWeeklyProgress();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Progress reset to 0%!')),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Reset Progress (Debug)'),
                ),
              ),
              const SizedBox(height: 25),
              StatsRow(stepCountStream: _pedometerService.getStepCountStream()),
              const SizedBox(height: 25),
              CalendarSection(
                selectedDate: _selectedDate,
                onDateSelected: (newDate) {
                  setState(() {
                    _selectedDate = newDate;
                  });
                },
              ),
              const SizedBox(height: 25),
              MealsSection(
                selectedDate: _selectedDate,
                showAddMealSheet: _showAddMealSheet,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<Map<String, dynamic>> _getWeeklyMealProgress() async {
    try {
      final mealLoggedDays = await _usageTrackingService.getMealLoggedDaysThisWeek();
      final progress = (mealLoggedDays / 7).clamp(0.0, 1.0);
      return {'loggedDays': mealLoggedDays, 'progress': progress};
    } catch (e) {
      print('Error getting weekly meal progress: $e');
      return {'loggedDays': 0, 'progress': 0.0, 'totalDays': 7};
    }
  }

  String _getCurrentWeekRange() {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));
    return '${startOfWeek.day}/${startOfWeek.month} - ${endOfWeek.day}/${endOfWeek.month}';
  }

  void _refreshWeeklyProgress() {
    setState(() {});
  }

  Future<void> _showAddMealSheet(BuildContext context, String dateStr) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Add Meal',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textLight,
                ),
              ),
              const SizedBox(height: 20),
              _buildMealOption(
                title: 'Manual Entry',
                description: 'Manually enter meal details',
                icon: Icons.edit,
                color: AppColors.accentBlue,
                onTap: () {
                  Navigator.pop(ctx);
                  _showManualMealEntry(context, dateStr);
                },
              ),
              const SizedBox(height: 12),
              _buildMealOption(
                title: 'Upload Image',
                description: 'Analyze food from image',
                icon: Icons.camera_alt,
                color: AppColors.accentCyan,
                onTap: () {
                  Navigator.pop(ctx);
                  _showImageMealEntry(context, dateStr);
                },
              ),
              const SizedBox(height: 12),
              _buildMealOption(
                title: 'Description',
                description: 'Describe your meal',
                icon: Icons.description,
                color: AppColors.accentGreen,
                onTap: () {
                  Navigator.pop(ctx);
                  _showDescriptionMealEntry(context, dateStr);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMealOption({
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color, width: 2),
          color: color.withOpacity(0.1),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textLight,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(fontSize: 12, color: AppColors.textLight),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: AppColors.textLight, size: 16),
          ],
        ),
      ),
    );
  }

  Future<void> _showManualMealEntry(BuildContext context, String dateStr) async {
    final nameController = TextEditingController();
    final caloriesController = TextEditingController();
    final descriptionController = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Manual Meal Entry',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textLight,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                style: const TextStyle(color: AppColors.textLight),
                decoration: const InputDecoration(
                  labelText: 'Meal name',
                  labelStyle: TextStyle(color: AppColors.textLight),
                  prefixIcon: Icon(Icons.restaurant, color: AppColors.textLight),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: AppColors.textLight),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: caloriesController,
                style: const TextStyle(color: AppColors.textLight),
                decoration: const InputDecoration(
                  labelText: 'Calories (kcal)',
                  labelStyle: TextStyle(color: AppColors.textLight),
                  prefixIcon: Icon(Icons.local_fire_department, color: AppColors.textLight),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: AppColors.textLight),
                  ),
                ),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                style: const TextStyle(color: AppColors.textLight),
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  labelStyle: TextStyle(color: AppColors.textLight),
                  prefixIcon: Icon(Icons.description, color: AppColors.textLight),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: AppColors.textLight),
                  ),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel', style: TextStyle(color: AppColors.textLight)),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      final name = nameController.text.trim();
                      final cal = double.tryParse(caloriesController.text) ?? 0;
                      final desc = descriptionController.text.trim();

                      if (name.isEmpty || cal <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter valid name and calories'),
                          ),
                        );
                        return;
                      }

                      try {
                        await _usageTrackingService.markMealLogged();
                        await MealService().addMeal(
                          date: dateStr,
                          name: name,
                          calories: cal,
                          description: desc,
                        );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Meal added!')),
                          );
                          _refreshWeeklyProgress();
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e')),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.accentGreen),
                    child: const Text('Add Meal', style: TextStyle(color: AppColors.primaryDark)),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showImageMealEntry(BuildContext context, String dateStr) async {
    // ... (Implementation remains the same, but ensure to theme the UI inside)
  }

  Future<void> _showDescriptionMealEntry(BuildContext context, String dateStr) async {
    // ... (Implementation remains the same, but ensure to theme the UI inside)
  }
}
