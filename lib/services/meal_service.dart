import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/meal_model.dart';

class MealService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user ID
  String? get currentUserId => _auth.currentUser?.uid;

  // Add a new meal
  Future<void> addMeal({
    required String date,
    required String name,
    required double calories,
    required String description,
  }) async {
    try {
      final userId = currentUserId;
      if (userId == null) throw Exception('User not authenticated');

      final mealId = _firestore.collection('meals').doc().id;
      final meal = Meal(
        id: mealId,
        userId: userId,
        date: date,
        name: name,
        calories: calories,
        description: description,
        createdAt: DateTime.now(),
      );

      await _firestore.collection('meals').doc(mealId).set(meal.toMap());
    } catch (e) {
      throw Exception('Failed to add meal: $e');
    }
  }

  // Get all meals for a specific date
  Future<List<Meal>> getMealsForDate(String date) async {
    try {
      final userId = currentUserId;
      if (userId == null) throw Exception('User not authenticated');

      // Avoid ordering on the server to prevent required composite index.
      // We fetch matching documents and sort them client-side by `createdAt`.
      final query = _firestore
          .collection('meals')
          .where('userId', isEqualTo: userId)
          .where('date', isEqualTo: date);

      final snapshot = await query.get();

      final meals = snapshot.docs
          .map((doc) => Meal.fromMap(doc.data()))
          .toList();
      meals.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return meals;
    } catch (e) {
      // If Firestore requires a composite index it includes a console link in the error message.
      if (e is FirebaseException && e.message != null) {
        final link = _extractIndexLink(e.message!);
        if (link != null) {
          throw Exception(
            'Failed to get meals: ${e.message}\nCreate the index here: $link',
          );
        }
      }
      throw Exception('Failed to get meals: $e');
    }
  }

  // Stream of meals for a specific date (real-time updates)
  Stream<List<Meal>> getMealsForDateStream(String date) {
    final userId = currentUserId;
    if (userId == null) throw Exception('User not authenticated');

    // Avoid ordering on the server to prevent required composite index.
    final query = _firestore
        .collection('meals')
        .where('userId', isEqualTo: userId)
        .where('date', isEqualTo: date);

    // Wrap the Firestore snapshot stream so we can intercept FirebaseExceptions
    // (for example when Firestore returns "The query requires an index" with a link)
    final controller = StreamController<List<Meal>>();

    final subscription = query.snapshots().listen(
      (snapshot) {
        try {
          final meals = snapshot.docs
              .map((doc) => Meal.fromMap(doc.data()))
              .toList();
          // sort client-side to emulate original orderBy(createdAt desc)
          meals.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          controller.add(meals);
        } catch (e) {
          controller.addError(Exception('Failed to parse meals: $e'));
        }
      },
      onError: (err) {
        if (err is FirebaseException && err.message != null) {
          final link = _extractIndexLink(err.message!);
          if (link != null) {
            controller.addError(
              Exception(
                'Firestore query requires an index. Create it here: $link',
              ),
            );
            return;
          }
        }
        controller.addError(err ?? Exception('Unknown Firestore error'));
      },
    );

    controller.onCancel = () {
      subscription.cancel();
    };

    return controller.stream;
  }

  String? _extractIndexLink(String message) {
    try {
      final regex = RegExp(r'https?://console\.firebase\.google\.com/\S+');
      final match = regex.firstMatch(message);
      if (match != null) return match.group(0);
    } catch (_) {}
    return null;
  }

  Future<DailySummary> getDailySummary(String date) async {
    try {
      final meals = await getMealsForDate(date);
      return DailySummary(date: date, meals: meals);
    } catch (e) {
      throw Exception('Failed to get daily summary: $e');
    }
  }

  Future<void> updateMeal({
    required String mealId,
    required String name,
    required double calories,
    required String description,
  }) async {
    try {
      await _firestore.collection('meals').doc(mealId).update({
        'name': name,
        'calories': calories,
        'description': description,
      });
    } catch (e) {
      throw Exception('Failed to update meal: $e');
    }
  }

  Future<void> deleteMeal(String mealId) async {
    try {
      await _firestore.collection('meals').doc(mealId).delete();
    } catch (e) {
      throw Exception('Failed to delete meal: $e');
    }
  }

  Future<double> getTotalCaloriesForDate(String date) async {
    try {
      final summary = await getDailySummary(date);
      return summary.getTotalCalories();
    } catch (e) {
      throw Exception('Failed to get total calories: $e');
    }
  }

  Future<int> getMealCountForDate(String date) async {
    try {
      final summary = await getDailySummary(date);
      return summary.getMealCount();
    } catch (e) {
      throw Exception('Failed to get meal count: $e');
    }
  }

  Future<Set<String>> getMealLoggedDaysForMonth(int year, int month) async {
    final userId = currentUserId;
    if (userId == null) throw Exception('User not authenticated');

    final firstDayOfMonth = DateTime(year, month, 1);
    final lastDayOfMonth = DateTime(year, month + 1, 0);

    final querySnapshot = await _firestore
        .collection('meals')
        .where('userId', isEqualTo: userId)
        .where('date', isGreaterThanOrEqualTo: '${firstDayOfMonth.year}-${firstDayOfMonth.month.toString().padLeft(2, '0')}-${firstDayOfMonth.day.toString().padLeft(2, '0')}')
        .where('date', isLessThanOrEqualTo: '${lastDayOfMonth.year}-${lastDayOfMonth.month.toString().padLeft(2, '0')}-${lastDayOfMonth.day.toString().padLeft(2, '0')}')
        .get();

    final Set<String> loggedDays = {};
    for (var doc in querySnapshot.docs) {
      loggedDays.add(doc.data()['date']);
    }
    return loggedDays;
  }
}
