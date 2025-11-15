// lib/services/usage_tracking_service.dart
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;

class UsageTrackingService {
  static final UsageTrackingService _instance =
      UsageTrackingService._internal();

  factory UsageTrackingService() => _instance;
  UsageTrackingService._internal();

  // Keys for general app activity tracking
  static const String _lastActiveDateKey = 'last_active_date';
  static const String _generalActiveDaysThisWeekKey =
      'general_active_days_this_week';
  static const String _generalWeekNumberKey = 'current_general_week_number';

  // Keys for meal logging activity tracking
  static const String _lastMealLoggedDateKey = 'last_meal_logged_date';
  static const String _mealLoggedDaysThisWeekKey = 'meal_logged_days_this_week';
  static const String _mealWeekNumberKey = 'current_meal_week_number';

  // Note: The previous version used the same keys for both general activity and meal logging,
  // which would cause conflicts. This has been corrected by using separate keys.

  /// Appeler au démarrage de l'app (initState)
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();

    final todayStr = '${now.year}-${now.month}-${now.day}';
    final lastDateStr = prefs.getString(_lastActiveDateKey);
    final currentWeekNum = _getWeekNumber(now);
    final storedWeekNum = prefs.getInt(_generalWeekNumberKey) ?? -1;

    developer.log(
      'UsageTrackingService.initialize: today=$todayStr, lastDate=$lastDateStr, currentWeek=$currentWeekNum, storedWeek=$storedWeekNum',
      name: 'UsageTrackingService',
    );

    // If new week -> reset weekly counter for general activity
    if (storedWeekNum != currentWeekNum) {
      await prefs.setInt(_generalActiveDaysThisWeekKey, 0);
      await prefs.setInt(_mealLoggedDaysThisWeekKey, 0); // Reset aussi les repas
      developer.log(
        'New week detected. Reset all weekly counters to 0.',
        name: 'UsageTrackingService',
      );
    }

    // ✅ CORRECTION : NE PAS marquer automatiquement le jour comme actif
    // On laisse seulement la gestion des semaines
    await prefs.setInt(_generalWeekNumberKey, currentWeekNum);
    
    developer.log(
      'Initialization completed without auto-marking day as active.',
      name: 'UsageTrackingService',
    );
  }

  /// Appeler après avoir loggé un repas
  Future<void> markMealLogged() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month}-${now.day}';
    final lastMealDateStr = prefs.getString(_lastMealLoggedDateKey);
    final currentWeekNum = _getWeekNumber(now);
    final storedWeekNum = prefs.getInt(_mealWeekNumberKey) ?? -1;

    developer.log(
      'UsageTrackingService.markMealLogged: today=$todayStr, lastMealDate=$lastMealDateStr, currentWeek=$currentWeekNum, storedWeek=$storedWeekNum',
      name: 'UsageTrackingService',
    );

    // If new week -> reset weekly counter for logged meals
    if (storedWeekNum != currentWeekNum) {
      await prefs.setInt(_mealLoggedDaysThisWeekKey, 0);
      developer.log(
        'New week detected (meal logged). Reset meal logged days this week to 0.',
        name: 'UsageTrackingService',
      );
    }

    // If new day -> increment weekly counter (once per day) for logged meals
    if (lastMealDateStr == null || lastMealDateStr != todayStr) {
      final current = prefs.getInt(_mealLoggedDaysThisWeekKey) ?? 0;
      final newVal = current + 1;
      await prefs.setInt(_mealLoggedDaysThisWeekKey, newVal);
      await prefs.setString(_lastMealLoggedDateKey, todayStr);
      await prefs.setInt(_mealWeekNumberKey, currentWeekNum);
      developer.log(
        'Marked today as meal logged. mealLoggedDaysThisWeek: $current -> $newVal',
        name: 'UsageTrackingService',
      );
    } else {
      developer.log(
        'Today already marked meal logged previously.',
        name: 'UsageTrackingService',
      );
    }
  }

  // ✅ Méthode pour obtenir le nombre de jours avec repas loggés
  Future<int> getMealLoggedDaysThisWeek() async {
    final prefs = await SharedPreferences.getInstance();
    final days = prefs.getInt(_mealLoggedDaysThisWeekKey) ?? 0;
    developer.log(
      'getMealLoggedDaysThisWeek -> $days days',
      name: 'UsageTrackingService',
    );
    return days;
  }

  // ✅ Méthode pour vérifier si aujourd'hui a des repas loggés
  Future<bool> hasMealsLoggedToday() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month}-${now.day}';
    final lastMealDateStr = prefs.getString(_lastMealLoggedDateKey);
    
    final hasMealsToday = lastMealDateStr == todayStr;
    developer.log(
      'hasMealsLoggedToday -> $hasMealsToday (lastMealDate: $lastMealDateStr, today: $todayStr)',
      name: 'UsageTrackingService',
    );
    return hasMealsToday;
  }

  Future<int> getActiveDaysThisWeek() async {
    final prefs = await SharedPreferences.getInstance();
    final val = prefs.getInt(_generalActiveDaysThisWeekKey) ?? 0;
    developer.log(
      'getActiveDaysThisWeek -> $val',
      name: 'UsageTrackingService',
    );
    return val;
  }

  Future<double> getWeekActivityPercentage() async {
    final days = await getActiveDaysThisWeek();
    return (days / 7).clamp(0.0, 1.0);
  }

  // ✅ Méthode pour réinitialiser complètement
  Future<void> resetWeeklyCounter() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_generalActiveDaysThisWeekKey, 0);
    await prefs.setInt(_mealLoggedDaysThisWeekKey, 0);
    await prefs.remove(_lastActiveDateKey);
    await prefs.remove(_lastMealLoggedDateKey);
    developer.log(
      'resetWeeklyCounter -> All counters reset to 0',
      name: 'UsageTrackingService',
    );
  }

  // ✅ Méthode pour debug - afficher tous les états
  Future<void> debugPrintState() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month}-${now.day}';
    
    developer.log(
      '=== USAGE TRACKING DEBUG ===',
      name: 'UsageTrackingService',
    );
    developer.log(
      'Today: $todayStr',
      name: 'UsageTrackingService',
    );
    developer.log(
      'Meal Logged Days This Week: ${prefs.getInt(_mealLoggedDaysThisWeekKey) ?? 0}',
      name: 'UsageTrackingService',
    );
    developer.log(
      'Last Meal Logged Date: ${prefs.getString(_lastMealLoggedDateKey)}',
      name: 'UsageTrackingService',
    );
    developer.log(
      'Current Meal Week Number: ${prefs.getInt(_mealWeekNumberKey)}',
      name: 'UsageTrackingService',
    );
    developer.log(
      'General Active Days This Week: ${prefs.getInt(_generalActiveDaysThisWeekKey) ?? 0}',
      name: 'UsageTrackingService',
    );
    developer.log(
      'Last Active Date: ${prefs.getString(_lastActiveDateKey)}',
      name: 'UsageTrackingService',
    );
    developer.log(
      'Current General Week Number: ${prefs.getInt(_generalWeekNumberKey)}',
      name: 'UsageTrackingService',
    );
    developer.log(
      '=== END DEBUG ===',
      name: 'UsageTrackingService',
    );
  }

  // calcule un numéro de semaine simple
  int _getWeekNumber(DateTime date) {
    // méthode simple basée sur ISO-like week starting Monday
    final jan4 = DateTime(date.year, 1, 4);
    final week1Start = jan4.subtract(Duration(days: jan4.weekday - 1));
    final diffDays = date.difference(week1Start).inDays;
    return 1 + (diffDays ~/ 7);
  }
}