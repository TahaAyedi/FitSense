
import 'package:flutter/material.dart';
import 'package:fitsense/models/meal_model.dart';
import 'package:fitsense/services/meal_service.dart';
import 'package:fitsense/theme/app_colors.dart';
import 'package:fitsense/pages/meals_page.dart';

class MealsSection extends StatelessWidget {
  final DateTime selectedDate;
  final Function(BuildContext, String) showAddMealSheet;

  const MealsSection({
    super.key,
    required this.selectedDate,
    required this.showAddMealSheet,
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
            GestureDetector(
              onTap: () {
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
                  color: AppColors.accentGreen.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Manage',
                  style: TextStyle(
                    color: AppColors.accentGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        FutureBuilder<double>(
          future: MealService().getTotalCaloriesForDate(dateStr),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final totalCalories = snapshot.data ?? 0.0;

            return Container(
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
            );
          },
        ),
        const SizedBox(height: 16),
        Row(
          children: [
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
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: () async {
                try {
                  final meals = await MealService().getMealsForDate(dateStr);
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
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Deleted last meal')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error deleting meal: $e')),
                  );
                }
              },
              icon: const Icon(Icons.delete_outline, color: AppColors.textLight),
              label: const Text(
                'Delete Last Meal',
                style: TextStyle(color: AppColors.textLight),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.textLight),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        StreamBuilder<List<Meal>>(
          stream: MealService().getMealsForDateStream(dateStr),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.all(12.0),
                child: Text(
                  'Error loading meals: ${snapshot.error}',
                  style: const TextStyle(color: AppColors.textLight),
                ),
              );
            }
            final meals = snapshot.data ?? [];
            if (meals.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12.0),
                child: Text(
                  'No meals added yet for today.',
                  style: TextStyle(color: AppColors.textLight),
                ),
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
    );
  }
}
