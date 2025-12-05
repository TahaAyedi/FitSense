import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitsense/pages/analyze_image_page.dart';
import 'package:fitsense/pages/components/app_bar.dart';
import 'package:fitsense/pages/components/calendar_section.dart';
import 'package:fitsense/pages/from_description_page.dart';
import 'package:fitsense/pages/components/meals_section.dart';
import 'package:fitsense/pages/components/stats_row.dart';
import 'package:fitsense/pages/components/weekly_progress_card.dart';
import 'package:fitsense/services/meal_service.dart';
import 'package:fitsense/services/pedometer_service.dart';
import 'package:fitsense/services/usage_tracking_service.dart';
import 'package:fitsense/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class MyDayPage extends StatefulWidget {
  const MyDayPage({super.key});

  @override
  State<MyDayPage> createState() => _MyDayPageState();
}

class _MyDayPageState extends State<MyDayPage> with WidgetsBindingObserver {
  late DateTime _selectedDate;
  final PedometerService _pedometerService = PedometerService();
  final UsageTrackingService _usageTrackingService = UsageTrackingService();
  String? _username;

  static const MethodChannel _settingsChannel = MethodChannel('fitsense/settings');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedDate = DateTime.now();
    _pedometerService.initialize();
    _usageTrackingService.initialize().then((_) {
      if (mounted) {
        setState(() {});
      }
    });
    _loadUsername();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _pedometerService.initialize();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pedometerService.dispose();
    super.dispose();
  }

  Future<void> _loadUsername() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (userDoc.exists && userDoc.data() != null) {
          if (mounted) {
            setState(() {
              _username = userDoc.data()!['username'];
            });
          }
        }
      } catch (e) {
        print('Error loading username: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.backgroundGradient,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MyAppBar(),
                const SizedBox(height: 24),
                _buildGreeting(),
                const SizedBox(height: 24),
                _buildWeeklyProgress(),
                const SizedBox(height: 24),
                StatsRow(
                  stepCountStream: _pedometerService.stepCountStream,
                  onRequestPermission: () async {
                    try {
                      final granted = await _settingsChannel.invokeMethod<bool>('requestActivityPermission');
                      if (granted == true) {
                        await _pedometerService.initialize();
                      }
                      return granted ?? false;
                    } catch (e) {
                      print('Permission request error: $e');
                      return false;
                    }
                  },
                ),
                const SizedBox(height: 24),
                CalendarSection(
                  selectedDate: _selectedDate,
                  onDateSelected: (newDate) {
                    setState(() {
                      _selectedDate = newDate;
                    });
                  },
                ),
                const SizedBox(height: 24),
                MealsSection(
                  key: ValueKey(_selectedDate.toIso8601String()),
                  selectedDate: _selectedDate,
                  showAddMealSheet: _showAddMealSheet,
                  onMealDeleted: () {
                    _showSuccessSnackBar('Meal deleted');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good Morning';
    } else if (hour < 17) {
      return 'Good Afternoon';
    } else {
      return 'Good Evening';
    }
  }

  Widget _buildGreeting() {
    final greeting = _getGreeting();
    final name = _username != null ? ', $_username' : '';
    return Text(
      '$greeting$name!',
      style: const TextStyle(
        color: AppColors.textLight,
        fontSize: 28,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildWeeklyProgress() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _getWeeklyMealProgress(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: AppColors.accentGreen));
        }

        if (snapshot.hasError) {
          return _buildErrorCard('Error loading progress');
        }

        return WeeklyProgressCard(
          progressData: snapshot.data ??
              {'loggedDays': 0, 'progress': 0.0, 'totalDays': 7},
          currentWeekRange: _getCurrentWeekRange(),
        );
      },
    );
  }

  Widget _buildErrorCard(String errorMessage) {
    return Card(
      elevation: 8,
      color: AppColors.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      shadowColor: AppColors.primaryDark.withOpacity(0.4),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Text(
            errorMessage,
            style: const TextStyle(color: AppColors.textLight, fontSize: 16),
          ),
        ),
      ),
    );
  }

  Future<Map<String, dynamic>> _getWeeklyMealProgress() async {
    try {
      final mealLoggedDays =
          await _usageTrackingService.getMealLoggedDaysThisWeek();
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

  void _showSuccessSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.accentGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showAddMealSheet(BuildContext context, String dateStr) async {
    final result = await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceDark.withOpacity(0.95),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _buildAddMealSheet(ctx, dateStr),
    );

    if (result == true) {
      _showSuccessSnackBar('Meal saved successfully!');
    }
  }

  Widget _buildAddMealSheet(BuildContext context, String dateStr) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey[600],
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Log Your Meal',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textLight,
            ),
          ),
          const SizedBox(height: 32),
          _buildMealOption(
            title: 'Manual Entry',
            description: 'Enter meal details by hand',
            icon: Icons.edit_note_rounded,
            color: AppColors.accentBlue,
            onTap: () {
              Navigator.pop(context);
              _showManualMealEntry(context, dateStr);
            },
          ),
          const SizedBox(height: 16),
          _buildMealOption(
            title: 'Analyze Image',
            description: 'Upload a photo of your food',
            icon: Icons.camera_alt_outlined,
            color: AppColors.accentCyan,
            onTap: () async {
              Navigator.pop(context);
              final result = await showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: AppColors.surfaceDark.withAlpha(242),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (ctx) => const AnalyzeImagePage(),
              );
              if (result == true) {
                _showSuccessSnackBar('Meal saved successfully!');
              }
            },
          ),
          const SizedBox(height: 16),
          _buildMealOption(
            title: 'From Description',
            description: 'Describe what you ate',
            icon: Icons.description_outlined,
            color: AppColors.accentGreen,
            onTap: () async {
              Navigator.pop(context);
              final result = await showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) => const FromDescriptionPage(),
              );
              if (result == true) {
                _showSuccessSnackBar('Meal saved successfully!');
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMealOption({
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.5), width: 1.5),
          gradient: LinearGradient(
            colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 36),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textLight,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textLight.withOpacity(0.7),
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: AppColors.textLight, size: 18),
          ],
        ),
      ),
    );
  }

  Future<void> _showManualMealEntry(
      BuildContext context, String dateStr) async {
    final nameController = TextEditingController();
    final caloriesController = TextEditingController();

    final result = await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceDark.withOpacity(0.95),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
              24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Log Manually',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textLight)),
              const SizedBox(height: 32),
              _buildTextField(
                  nameController, 'Meal Name', Icons.restaurant_menu_rounded),
              const SizedBox(height: 20),
              _buildTextField(caloriesController, 'Calories (kcal)',
                  Icons.local_fire_department_rounded,
                  isNumeric: true),
              const SizedBox(height: 40),
              _buildFormActions(ctx, () async {
                await _submitMeal(ctx, dateStr, nameController.text,
                    caloriesController.text);
              }),
            ],
          ),
        );
      },
    );
    if (result == true) {
      _showSuccessSnackBar('Meal saved successfully!');
    }
  }

  Widget _buildTextField(
      TextEditingController controller, String label, IconData icon,
      {bool isNumeric = false}) {
    return TextField(
      controller: controller,
      style: const TextStyle(
          color: AppColors.textLight, fontWeight: FontWeight.w500),
      keyboardType:
          isNumeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
            TextStyle(color: Colors.grey[400], fontWeight: FontWeight.w400),
        filled: true,
        fillColor: AppColors.primaryDark.withOpacity(0.5),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide:
                const BorderSide(color: AppColors.accentGreen, width: 2)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade800, width: 1)),
        prefixIcon: Icon(icon, color: AppColors.accentCyan, size: 20),
      ),
    );
  }

  Widget _buildFormActions(BuildContext ctx, VoidCallback onSave) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel',
              style: TextStyle(color: AppColors.textLight, fontSize: 16)),
        ),
        const SizedBox(width: 12),
        ElevatedButton(
          onPressed: onSave,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accentGreen,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          ),
          child: const Text('Save Meal',
              style: TextStyle(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.bold,
                  fontSize: 16)),
        ),
      ],
    );
  }

  Future<void> _submitMeal(
      BuildContext context, String dateStr, String name, String calories) async {
    final cal = double.tryParse(calories) ?? 0;
    if (name.trim().isEmpty || cal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please enter a valid name and calorie amount.')),
      );
      return;
    }

    try {
      await _usageTrackingService.markMealLogged();
      await MealService()
          .addMeal(date: dateStr, name: name.trim(), calories: cal, description: '');
      if (context.mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }
}
