
import 'package:flutter/material.dart';
import 'package:fitsense/theme/app_colors.dart';

class WeeklyProgressCard extends StatelessWidget {
  final Map<String, dynamic> progressData;
  final String currentWeekRange;

  const WeeklyProgressCard({
    super.key,
    required this.progressData,
    required this.currentWeekRange,
  });

  @override
  Widget build(BuildContext context) {
    final mealLoggedDays = progressData['loggedDays'] ?? 0;
    final progress = (progressData['progress'] ?? 0.0).toDouble();
    final totalDays = progressData['totalDays'] ?? 7;

    return Card(
      elevation: 4,
      color: AppColors.surfaceDark,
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
                    color: AppColors.accentGreen,
                    backgroundColor: AppColors.primaryDark,
                    strokeWidth: 8,
                  ),
                ),
                Text(
                  "${(progress * 100).toInt()}%",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textLight,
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
                      color: AppColors.textLight,
                    ),
                  ),
                  Text(
                    "Days with meals logged: $mealLoggedDays / $totalDays",
                    style: const TextStyle(color: AppColors.textLight),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Week: $currentWeekRange",
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
