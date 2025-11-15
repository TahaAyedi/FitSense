import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:image_picker/image_picker.dart';
import '../services/meal_service.dart';
import '../services/pedometer_service.dart';
import '../services/usage_tracking_service.dart';
import '../services/meal_suggestion_service.dart';
import '../models/meal_model.dart';
import 'profile_page.dart';
import 'meals_page.dart';
import 'home_page.dart';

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

    // Initialiser le service de suivi d'utilisation
    _usageTrackingService.initialize().then((_) {
      setState(() {});
    });

    try {
      _pedometerService
          .initialize(); // ✅ Correction: Initialisation du podomètre
    } catch (e) {
      print('Pedometer initialization error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🔹 Top bar with user info
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 24,
                      backgroundImage: AssetImage(
                        'assets/images/user_profile.jpg',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Good morning!",
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                        Text(
                          "Abid",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.notifications_none_rounded),
                      onPressed: () {},
                    ),
                    IconButton(
                      icon: const Icon(Icons.calendar_today_outlined),
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),

            // 🔹 Weekly Progress Card - App Usage Tracking
            FutureBuilder<Map<String, dynamic>>(
              future: _getWeeklyMealProgress(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('Error loading progress'),
                    ),
                  );
                }

                final progressData =
                    snapshot.data ??
                        {'loggedDays': 0, 'progress': 0.0, 'totalDays': 7};

                final mealLoggedDays = progressData['loggedDays'] ?? 0;
                final progress = (progressData['progress'] ?? 0.0).toDouble();
                final totalDays = progressData['totalDays'] ?? 7;

                return Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 70,
                              height: 70,
                              child: CircularProgressIndicator(
                                value: progress,
                                color: Colors.green,
                                backgroundColor: Colors.grey[200],
                                strokeWidth: 8,
                              ),
                            ),
                            Text(
                              "${(progress * 100).toInt()}%",
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Your Weekly Meal Logging",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                "Days with meals logged: $mealLoggedDays / $totalDays",
                                style: const TextStyle(color: Colors.grey),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Week: ${_getCurrentWeekRange()}",
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 25),

            // ✅ Correction: Le bouton de réinitialisation est déplacé sous la carte de progression
            Center(
              child: ElevatedButton(
                onPressed: () async {
                  await _usageTrackingService.resetWeeklyCounter();
                  _refreshWeeklyProgress(); // Rafraîchit l'interface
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
            // 🔹 Stats Row (Steps & Water)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: StreamBuilder<int>(
                    stream: _pedometerService.getStepCountStream(),
                    builder: (context, snapshot) {
                      final steps = snapshot.data ?? 0;
                      final stepsFormatted = steps.toString().replaceAllMapped(
                        RegExp(r'\B(?=(\d{3})+(?!\d))'),
                            (Match m) => ',',
                      );
                      return _StatCard(
                        icon: Icons.directions_walk,
                        title: "Steps Today",
                        value: "$stepsFormatted steps",
                        color: Colors.orange.shade100,
                        iconColor: Colors.orange,
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.water_drop_outlined,
                    title: "Drink Water",
                    value: "12 glass",
                    color: Colors.blue.shade100,
                    iconColor: Colors.blueAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 25),

            // 🔹 Calendar section - Monthly view
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _getCurrentMonthYear(_selectedDate),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios, size: 18),
                      onPressed: () {
                        setState(() {
                          _selectedDate = DateTime(
                            _selectedDate.year,
                            _selectedDate.month - 1,
                            1,
                          );
                        });
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_ios, size: 18),
                      onPressed: () {
                        setState(() {
                          _selectedDate = DateTime(
                            _selectedDate.year,
                            _selectedDate.month + 1,
                            1,
                          );
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 15),
            // Monthly calendar grid
            _buildMonthlyCalendar(),
            const SizedBox(height: 25),

            // 🔹 Meals section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Meals ${_selectedDate.month}/${_selectedDate.day}/${_selectedDate.year}",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    final dateStr =
                        '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MealsPage(date: dateStr),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Manage',
                      style: TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            // Daily meals summary
            FutureBuilder<double>(
              future: MealService().getTotalCaloriesForDate(
                '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final totalCalories = snapshot.data ?? 0.0;

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Calorie Summary for ${_selectedDate.month}/${_selectedDate.day}/${_selectedDate.year}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${totalCalories.toStringAsFixed(0)} kcal',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.green,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.check, color: Colors.white),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // Add / Delete controls under Meals Today
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: () {
                    final dateStr =
                        '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';
                    _showAddMealSheet(context, dateStr);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add Meal'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final dateStr =
                        '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';
                    try {
                      final meals = await MealService().getMealsForDate(
                        dateStr,
                      );
                      if (!mounted) return;
                      if (meals.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('No meals to delete for today'),
                          ),
                        );
                        return;
                      }
                      final lastMealId = meals.first.id;
                      await MealService().deleteMeal(lastMealId);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Deleted last meal')),
                      );
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error deleting meal: $e')),
                      );
                    }
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete Last Meal'),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Inline meals list for selected date
            StreamBuilder<List<Meal>>(
              stream: MealService().getMealsForDateStream(
                '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Text('Error loading meals: ${snapshot.error}'),
                  );
                }
                final meals = snapshot.data ?? [];
                if (meals.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.0),
                    child: Text('No meals added yet for today.'),
                  );
                }
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: meals.length,
                  itemBuilder: (context, index) {
                    final meal = meals[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const Icon(
                          Icons.restaurant,
                          color: Colors.orange,
                        ),
                        title: Text(
                          meal.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${meal.calories.toStringAsFixed(0)} kcal',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            try {
                              await MealService().deleteMeal(meal.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Meal deleted')),
                              );
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error deleting meal: $e'),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // Get current month and year
  String _getCurrentMonthYear(DateTime date) {
    final months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  // Build monthly calendar grid
  Widget _buildMonthlyCalendar() {
    final now = DateTime.now();
    final firstDay = DateTime(_selectedDate.year, _selectedDate.month, 1);
    final lastDay = DateTime(_selectedDate.year, _selectedDate.month + 1, 0);
    final firstWeekday = firstDay.weekday;
    final daysInMonth = lastDay.day;

    final startOffset = (firstWeekday == 7) ? 0 : firstWeekday;

    List<Widget> dayWidgets = [];

    for (int i = 0; i < startOffset; i++) {
      dayWidgets.add(const SizedBox.expand());
    }

    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(_selectedDate.year, _selectedDate.month, day);
      final isToday =
          day == now.day &&
              _selectedDate.month == now.month &&
              _selectedDate.year == now.year;
      final isSelected = day == _selectedDate.day;

      dayWidgets.add(
        GestureDetector(
          onTap: () {
            setState(() {
              _selectedDate = date;
            });
          },
          child: Container(
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.green.shade600
                  : (isToday ? Colors.green.shade100 : Colors.transparent),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                '$day',
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ),
      );
    }

    const int columnsPerRow = 7;
    List<Widget> rows = [];

    rows.add(
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa']
            .map(
              (day) => Expanded(
            child: Center(
              child: Text(
                day,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ),
          ),
        )
            .toList(),
      ),
    );

    for (int i = 0; i < dayWidgets.length; i += columnsPerRow) {
      final dayRow = dayWidgets.sublist(
        i,
        (i + columnsPerRow > dayWidgets.length)
            ? dayWidgets.length
            : i + columnsPerRow,
      );
      while (dayRow.length < columnsPerRow) {
        dayRow.add(const SizedBox.expand());
      }

      rows.add(
        Row(
          children: dayRow
              .map(
                (widget) =>
                Expanded(child: AspectRatio(aspectRatio: 1, child: widget)),
          )
              .toList(),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(children: rows),
    );
  }

  // Show bottom sheet to add a meal
  Future<void> _showAddMealSheet(BuildContext context, String dateStr) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Add Meal',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                _buildMealOption(
                  title: 'Manual Entry',
                  description: 'Manually enter meal details',
                  icon: Icons.edit,
                  color: Colors.blue,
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
                  color: Colors.orange,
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
                  color: Colors.green,
                  onTap: () {
                    Navigator.pop(ctx);
                    _showDescriptionMealEntry(context, dateStr);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Widget for meal option card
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
          color: color.withValues(alpha: 0.1),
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
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.grey, size: 16),
          ],
        ),
      ),
    );
  }

  // Option 1: Manual meal entry
  Future<void> _showManualMealEntry(
      BuildContext context,
      String dateStr,
      ) async {
    final nameController = TextEditingController();
    final caloriesController = TextEditingController();
    final descriptionController = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Manual Meal Entry',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Meal name',
                    prefixIcon: Icon(Icons.restaurant),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: caloriesController,
                  decoration: const InputDecoration(
                    labelText: 'Calories (kcal)',
                    prefixIcon: Icon(Icons.local_fire_department),
                  ),
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    prefixIcon: Icon(Icons.description),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        final name = nameController.text.trim();
                        final cal =
                            double.tryParse(caloriesController.text) ?? 0;
                        final desc = descriptionController.text.trim();

                        if (name.isEmpty || cal <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please enter valid name and calories',
                              ),
                            ),
                          );
                          return;
                        }

                        try {
                          // ✅ Marque le jour comme actif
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
                            _refreshWeeklyProgress(); // Rafraîchir la progression
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: $e')),
                            );
                          }
                        }
                      },
                      child: const Text('Add Meal'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Option 2: Image-based meal entry
  Future<void> _showImageMealEntry(BuildContext context, String dateStr) async {
    final nameController = TextEditingController();
    final caloriesController = TextEditingController();
    final descriptionController = TextEditingController();
    XFile? pickedImage; // ✅ Variable pour stocker l'image choisie

    Future<void> pickAndAnalyzeImage() async {
      try {
        final imagePicker = ImagePicker();
        final pickedFile = await imagePicker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 800,
          maxHeight: 800,
        );

        if (pickedFile == null) return;
        pickedImage = pickedFile; // ✅ Stocker l'image

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Analyzing image...')));

        final result = await MealSuggestionService().analyzeImageForMeal(
          pickedFile.path,
        );

        if (result['success']) {
          nameController.text = result['mealName'];
          caloriesController.text = result['estimatedCalories'].toStringAsFixed(
            0,
          );
          descriptionController.text =
          'Detected: ${result['foodLabels'].join(", ")}';
        }
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error analyzing image: $e')));
      }
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Meal from Image',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () async {
                        await pickAndAnalyzeImage();
                        setState(() {});
                      },
                      icon: const Icon(Icons.image),
                      label: const Text('Pick Image'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (nameController.text.isNotEmpty) ...[
                      TextField(
                        controller: nameController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Meal name',
                          prefixIcon: Icon(Icons.restaurant),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: caloriesController,
                        decoration: const InputDecoration(
                          labelText: 'Estimated Calories (kcal)',
                          prefixIcon: Icon(Icons.local_fire_department),
                        ),
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descriptionController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Detected Items',
                          prefixIcon: Icon(Icons.description),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            onPressed: () async {
                              final name = nameController.text.trim();
                              final cal =
                                  double.tryParse(caloriesController.text) ?? 0;

                              if (name.isEmpty || cal <= 0) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Please verify meal details'),
                                  ),
                                );
                                return;
                              }

                              try {
                                // ✅ Marque le jour comme actif
                                await _usageTrackingService.markMealLogged();

                                await MealService().addMeal(
                                  date: dateStr,
                                  name: name,
                                  calories: cal,
                                  description: descriptionController.text,
                                );
                                if (ctx.mounted) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Meal added from image!'),
                                    ),
                                  );
                                  _refreshWeeklyProgress(); // Rafraîchir la progression
                                }
                              } catch (e) {
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Error: $e')),
                                  );
                                }
                              }
                            },
                            child: const Text('Add Meal'),
                          ),
                        ],
                      ),
                    ] else
                      const Text('Pick an image to get started'),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Option 3: Description-based meal entry
  Future<void> _showDescriptionMealEntry(
      BuildContext context,
      String dateStr,
      ) async {
    final descriptionController = TextEditingController();
    final nameController = TextEditingController();
    final caloriesController = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Describe Your Meal',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'What did you eat?',
                        prefixIcon: Icon(Icons.description),
                        hintText: 'e.g., grilled chicken with rice and salad',
                      ),
                      maxLines: 3,
                      onChanged: (value) {
                        if (value.isNotEmpty) {
                          final suggestion = MealSuggestionService()
                              .getMealNameSuggestion(value);
                          final calories = MealSuggestionService()
                              .estimateCaloriesFromDescription(value)
                              .toStringAsFixed(0);

                          setState(() {
                            nameController.text = suggestion;
                            caloriesController.text = calories;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Suggested:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Meal: ${nameController.text.isEmpty ? "..." : nameController.text}',
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Calories: ${caloriesController.text.isEmpty ? "..." : "${caloriesController.text} kcal"}',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.orange,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            final name = nameController.text.trim();
                            final cal =
                                double.tryParse(caloriesController.text) ?? 0;

                            if (name.isEmpty || cal <= 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Please describe your meal first',
                                  ),
                                ),
                              );
                              return;
                            }

                            try {
                              // ✅ Marque le jour comme actif
                              await _usageTrackingService.markMealLogged();

                              await MealService().addMeal(
                                date: dateStr,
                                name: name,
                                calories: cal,
                                description: descriptionController.text,
                              );
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Meal added!')),
                                );
                                _refreshWeeklyProgress(); // Rafraîchir la progression
                              }
                            } catch (e) {
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Error: $e')),
                                );
                              }
                            }
                          },
                          child: const Text('Add Meal'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // NOUVELLES MÉTHODES AJOUTÉES :

  // Méthode pour obtenir la progression hebdomadaire des repas
  Future<Map<String, dynamic>> _getWeeklyMealProgress() async {
    try {
      // ✅ Correction: Simplification de la logique. On récupère directement le nombre de jours.
      // La mise à jour se fait uniquement lors de l'ajout d'un repas.
      final mealLoggedDays = await _usageTrackingService
          .getMealLoggedDaysThisWeek();
      final progress = (mealLoggedDays / 7).clamp(0.0, 1.0);

      return {'loggedDays': mealLoggedDays, 'progress': progress};
    } catch (e) {
      print('Error getting weekly meal progress: $e');
      return {'loggedDays': 0, 'progress': 0.0, 'totalDays': 7};
    }
  }

  // Méthode pour obtenir la plage de dates de la semaine en cours
  String _getCurrentWeekRange() {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));

    return '${startOfWeek.day}/${startOfWeek.month} - ${endOfWeek.day}/${endOfWeek.month}';
  }

  // Méthode pour rafraîchir la progression hebdomadaire
  void _refreshWeeklyProgress() {
    setState(() {
      // Cela forcera le FutureBuilder à se recharger
    });
  }
}

// 🔸 Stat card widget
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;
  final Color iconColor;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.42,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
