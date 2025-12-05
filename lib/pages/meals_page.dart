
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/meal_model.dart';
import '../services/meal_service.dart';
import '../services/meal_suggestion_service.dart';

class MealsPage extends StatefulWidget {
  final String date;
  final bool autoOpenAdd;

  const MealsPage({super.key, required this.date, this.autoOpenAdd = false});

  @override
  State<MealsPage> createState() => _MealsPageState();
}

class _MealsPageState extends State<MealsPage> {
  final MealService _mealService = MealService();
  final MealSuggestionService _mealSuggestionService = MealSuggestionService();
  final TextEditingController _descriptionController = TextEditingController();

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.autoOpenAdd) {
      // Open add dialog after first frame so context is available
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showAddMealDialog();
      });
    }
  }

  // Show add meal dialog
  void _showAddMealDialog() {
    _descriptionController.clear();

    showDialog(
      context: context,
      builder: (context) {
        // Using a StatefulWidget for the dialog to manage state during analysis
        return StatefulBuilder(
          builder: (context, setState) {
            bool isAnalyzing = false;

            return AlertDialog(
              title: const Text('Describe Your Meal'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isAnalyzing)
                      const Center(child: CircularProgressIndicator())
                    else
                      TextField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(
                          labelText: 'e.g., 200g of cooked rice',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 3,
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: isAnalyzing
                      ? null
                      : () async {
                          final description = _descriptionController.text.trim();
                          if (description.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please describe your meal.'),
                              ),
                            );
                            return;
                          }

                          setState(() {
                            isAnalyzing = true;
                          });

                          final result = await _mealSuggestionService.getMealInfoFromGemini(description);

                          setState(() {
                            isAnalyzing = false;
                          });

                          if (result['success']) {
                            final mealName = result['mealName'];
                            final estimatedCalories = result['estimatedCalories'];

                            // Close the description dialog
                            if (context.mounted) {
                              Navigator.pop(context);
                            }

                            // Show the confirmation dialog
                            _showSaveMealDialog(description, mealName, estimatedCalories.toDouble());

                          } else {
                             if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error: ${result['error']}'),
                                ),
                              );
                            }
                          }
                        },
                  child: const Text('Analyze'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showSaveMealDialog(String description, String mealName, double calories) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(mealName),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(description),
              const SizedBox(height: 16),
              Text(
                'Estimated Calories: ${calories.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await _mealService.addMeal(
                  date: widget.date,
                  name: mealName,
                  calories: calories,
                  description: description,
                );

                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Meal added successfully')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Meals for ${widget.date}'),
        backgroundColor: Colors.blueAccent,
      ),
      body: StreamBuilder<List<Meal>>(
        stream: _mealService.getMealsForDateStream(widget.date),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            final errStr = snapshot.error.toString();

            // Try to extract a console link from the error message
            final regex = RegExp(
              r'https?://console\.firebase\.google\.com/\S+',
            );
            final match = regex.firstMatch(errStr);
            final link = match?.group(0);

            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 56,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Error loading meals',
                      style: TextStyle(fontSize: 18, color: Colors.grey[800]),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      errStr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                    if (link != null) ...[
                      const SizedBox(height: 12),
                      SelectableText(
                        link,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.blue),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: link));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Index link copied to clipboard'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy index link'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: _showAddMealDialog,
                      child: const Text('Try add a meal (if permitted)'),
                    ),
                  ],
                ),
              ),
            );
          }

          final meals = snapshot.data ?? [];

          if (meals.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.restaurant, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text(
                    'No meals added yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _showAddMealDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Your First Meal'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          // Calculate total calories
          final totalCalories = meals.fold<double>(
            0,
            (sum, meal) => sum + meal.calories,
          );

          return Column(
            children: [
              // Summary card
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blueAccent, width: 2),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Text(
                          'Total Meals',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${meals.length}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.blueAccent,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        const Text(
                          'Total Calories',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${totalCalories.toStringAsFixed(0)} kcal',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Meals list
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: meals.length,
                  itemBuilder: (context, index) {
                    final meal = meals[index];
                    return _MealCard(
                      meal: meal,
                      onDelete: () async {
                        try {
                          await _mealService.deleteMeal(meal.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Meal deleted')),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: $e')),
                            );
                          }
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddMealDialog,
        backgroundColor: Colors.blueAccent,
        child: const Icon(Icons.add),
      ),
    );
  }
}

// Meal card widget
class _MealCard extends StatelessWidget {
  final Meal meal;
  final VoidCallback onDelete;

  const _MealCard({required this.meal, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.orange.shade100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.restaurant, color: Colors.orange),
        ),
        title: Text(
          meal.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(meal.description),
            const SizedBox(height: 4),
            Text(
              '${meal.calories.toStringAsFixed(0)} kcal',
              style: const TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete, color: Colors.red),
          onPressed: onDelete,
        ),
      ),
    );
  }
}
