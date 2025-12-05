import 'package:flutter/material.dart';
import 'package:fitsense/models/meal_model.dart';
import 'package:fitsense/services/meal_service.dart';
import 'package:fitsense/theme/app_colors.dart';
import 'package:fitsense/pages/meals_page.dart';

class MealsSection extends StatelessWidget {
  final DateTime selectedDate;
  final Function(BuildContext, String) showAddMealSheet;
  final VoidCallback? onMealDeleted;

  const MealsSection({
    super.key,
    required this.selectedDate,
    required this.showAddMealSheet,
    this.onMealDeleted,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Meals ${selectedDate.month}/${selectedDate.day}/${selectedDate.year}",
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textLight,
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        StreamBuilder<List<Meal>>(
          stream: MealService().getMealsForDateStream(dateStr),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: AppColors.accentGreen));
            }
            if (snapshot.hasError) {
              return Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red));
            }

            final meals = snapshot.data ?? [];
            final totalCalories = meals.fold(0.0, (sum, item) => sum + item.calories);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Calorie Summary Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.accentGreen, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Calorie Summary for ${selectedDate.month}/${selectedDate.day}/${selectedDate.year}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textLight,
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
                              color: AppColors.accentGreen,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.accentGreen,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.check, color: AppColors.primaryDark),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Add Meal Button
                ElevatedButton.icon(
                  onPressed: () => showAddMealSheet(context, dateStr),
                  icon: const Icon(Icons.add, color: AppColors.primaryDark),
                  label: const Text(
                    'Add Meal',
                    style: TextStyle(color: AppColors.primaryDark),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentGreen,
                  ),
                ),
                const SizedBox(height: 20),
                // Meal List
                if (meals.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.0),
                    child: Text(
                      'No meals added yet for today.',
                      style: TextStyle(color: AppColors.textLight),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: meals.length,
                    itemBuilder: (context, index) {
                      final meal = meals[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        color: AppColors.surfaceDark,
                        child: ListTile(
                          leading: const Icon(
                            Icons.restaurant,
                            color: AppColors.accentCyan,
                          ),
                          title: Text(
                            meal.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textLight,
                            ),
                          ),
                          subtitle: Text(
                            '${meal.calories.toStringAsFixed(0)} kcal',
                            style: const TextStyle(color: AppColors.textLight),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              try {
                                await MealService().deleteMeal(meal.id);
                                // This triggers the snackbar in myday_page.dart
                                onMealDeleted?.call();
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Error deleting meal: $e'),
                                    ),
                                  );
                                }
                              }
                            },
                          ),
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
