import 'package:cloud_firestore/cloud_firestore.dart';

class Meal {
  final String id;
  final String userId;
  final String date; // Format: YYYY-MM-DD
  final String name; // e.g., Breakfast, Lunch, Dinner, Snack
  final double calories;
  final String description;
  final DateTime createdAt;

  Meal({
    required this.id,
    required this.userId,
    required this.date,
    required this.name,
    required this.calories,
    required this.description,
    required this.createdAt,
  });

  // Convert Meal to JSON for Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'date': date,
      'name': name,
      'calories': calories,
      'description': description,
      'createdAt': createdAt,
    };
  }

  // Create Meal from Firestore document
  factory Meal.fromMap(Map<String, dynamic> map) {
    return Meal(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      date: map['date'] ?? '',
      name: map['name'] ?? '',
      calories: (map['calories'] ?? 0).toDouble(),
      description: map['description'] ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  // Copy with modifications
  Meal copyWith({
    String? id,
    String? userId,
    String? date,
    String? name,
    double? calories,
    String? description,
    DateTime? createdAt,
  }) {
    return Meal(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      date: date ?? this.date,
      name: name ?? this.name,
      calories: calories ?? this.calories,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

// Daily summary for a specific date
class DailySummary {
  final String date;
  final List<Meal> meals;

  DailySummary({required this.date, required this.meals});

  // Get total calories for the day
  double getTotalCalories() {
    return meals.fold(0.0, (sum, meal) => sum + meal.calories);
  }

  // Get meal count
  int getMealCount() {
    return meals.length;
  }

  // Get meals by category
  List<Meal> getMealsByName(String name) {
    return meals
        .where((meal) => meal.name.toLowerCase() == name.toLowerCase())
        .toList();
  }
}
