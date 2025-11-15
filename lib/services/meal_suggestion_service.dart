import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';

class MealSuggestionService {
  static final MealSuggestionService _instance = MealSuggestionService._internal();

  factory MealSuggestionService() => _instance;

  MealSuggestionService._internal();

  // Calories mapping for common foods (per 100g or serving)
  static const Map<String, double> foodCaloriesMap = {
    'pizza': 285,
    'burger': 215,
    'sandwich': 150,
    'salad': 50,
    'chicken': 165,
    'beef': 250,
    'fish': 100,
    'rice': 130,
    'pasta': 131,
    'bread': 265,
    'apple': 52,
    'banana': 89,
    'orange': 47,
    'egg': 155,
    'cheese': 402,
    'milk': 61,
    'yogurt': 59,
    'ice cream': 207,
    'cake': 387,
    'cookie': 502,
    'donut': 452,
    'french fries': 365,
    'vegetable': 35,
    'meat': 200,
    'seafood': 95,
    'soup': 45,
    'beverage': 30,
    'drink': 50,
    'juice': 45,
    'soda': 42,
    'coffee': 2,
    'tea': 2,
    'smoothie': 120,
    'protein bar': 250,
    'nuts': 607,
    'seeds': 573,
    'cereal': 350,
    'breakfast': 300,
    'lunch': 600,
    'dinner': 700,
    'snack': 150,
  };

  /// Analyze image labels and estimate calories
  Future<Map<String, dynamic>> analyzeImageForMeal(String imagePath) async {
    try {
      final imageLabeler = ImageLabeler(options: ImageLabelerOptions());
      final inputImage = InputImage.fromFilePath(imagePath);

      final labels = await imageLabeler.processImage(inputImage);
      await imageLabeler.close();

      // Extract food-related labels with confidence
      List<String> foodLabels = [];
      double totalCalories = 0;
      int validFoodCount = 0;

      for (var label in labels) {
        final text = label.label.toLowerCase();
        final confidence = label.confidence;
        
        // Check if label is food-related with decent confidence
        if (_isFoodRelated(text) && confidence > 0.3) {
          foodLabels.add('${label.label} (${(confidence * 100).toStringAsFixed(0)}%)');
          final calories = _estimateCalories(text);
          
          if (calories > 0) {
            totalCalories += calories;
            validFoodCount++;
          }
        }
      }

      // Remove duplicates and limit to top 5 foods
      foodLabels = foodLabels.toSet().take(5).toList();

      // Calculate final calories (average if multiple foods)
      final estimatedCalories = validFoodCount > 0 
          ? (totalCalories / validFoodCount).roundToDouble()
          : 300.0;

      // Generate meal name
      final mealName = _generateMealName(foodLabels);

      return {
        'success': true,
        'foodLabels': foodLabels,
        'estimatedCalories': estimatedCalories,
        'mealName': mealName,
        'confidence': foodLabels.isNotEmpty ? 'high' : 'low',
      };
    } catch (e) {
      print('Error in analyzeImageForMeal: $e');
      return {
        'success': false,
        'error': e.toString(),
        'estimatedCalories': 300.0,
        'mealName': 'Meal',
        'foodLabels': [],
      };
    }
  }

  /// Estimate calories from description
  double estimateCaloriesFromDescription(String description) {
    final lowerDesc = description.toLowerCase();
    double totalCalories = 0;
    int matches = 0;

    foodCaloriesMap.forEach((food, calories) {
      if (lowerDesc.contains(food)) {
        totalCalories += calories;
        matches++;
      }
    });

    // If no specific foods matched, use a default estimate based on description length
    if (matches == 0) {
      return description.length > 20 ? 450.0 : 300.0;
    }

    // Return average if multiple foods detected
    return totalCalories / matches;
  }

  /// Get meal name suggestion from description
  String getMealNameSuggestion(String description) {
    final lowerDesc = description.toLowerCase();
    final matches = <String>[];

    foodCaloriesMap.keys.forEach((food) {
      if (lowerDesc.contains(food)) {
        matches.add(food);
      }
    });

    if (matches.isEmpty) {
      // Try to extract meal name from description
      if (lowerDesc.contains('breakfast')) return 'Breakfast';
      if (lowerDesc.contains('lunch')) return 'Lunch';
      if (lowerDesc.contains('dinner')) return 'Dinner';
      if (lowerDesc.contains('snack')) return 'Snack';
      return 'Custom Meal';
    }

    return matches.take(3).map((food) => _capitalize(food)).join(' with ');
  }

  /// Check if a label is food-related
  bool _isFoodRelated(String label) {
    final foodKeywords = [
      'food', 'meal', 'dish', 'recipe', 'ingredient', 'cuisine',
      'pizza', 'burger', 'sandwich', 'salad', 'rice', 'pasta', 'bread',
      'meat', 'chicken', 'beef', 'fish', 'seafood', 'fruit', 'vegetable',
      'egg', 'cheese', 'milk', 'yogurt', 'dessert', 'cake', 'cookie',
      'candy', 'snack', 'breakfast', 'lunch', 'dinner', 'soup', 'sauce',
      'drink', 'beverage', 'coffee', 'tea', 'juice', 'smoothie',
      'cereal', 'baked goods', 'prepared food', 'produce', 'nutrition',
    ];

    final nonFoodKeywords = [
      'person', 'people', 'man', 'woman', 'child', 'face', 'portrait',
      'furniture', 'table', 'chair', 'kitchen', 'restaurant', 'indoor',
      'outdoor', 'building', 'wall', 'floor', 'ceiling', 'window',
      'electronics', 'phone', 'computer', 'camera', 'appliance',
      'clothing', 'shirt', 'pants', 'dress', 'shoe', 'accessory',
    ];

    // Check if it's food-related AND not a non-food item
    final isFood = foodKeywords.any((keyword) => label.contains(keyword));
    final isNonFood = nonFoodKeywords.any((keyword) => label.contains(keyword));
    
    return isFood && !isNonFood;
  }

  /// Estimate calories based on food name
  double _estimateCalories(String foodName) {
    final lower = foodName.toLowerCase();

    // Check for exact matches first
    if (foodCaloriesMap.containsKey(lower)) {
      return foodCaloriesMap[lower]!;
    }

    // Check for partial matches
    for (var entry in foodCaloriesMap.entries) {
      if (lower.contains(entry.key)) {
        return entry.value;
      }
    }

    // Default estimate for unknown foods
    return 200.0;
  }

  /// Generate a meal name from detected food labels
  String _generateMealName(List<String> foodLabels) {
    if (foodLabels.isEmpty) return 'Meal from Image';
    
    // Extract just the food names (remove confidence percentages)
    final foodNames = foodLabels.map((label) {
      final parts = label.split(' (');
      return parts[0];
    }).toList();

    // Simple meal naming logic
    if (foodNames.any((food) => food.toLowerCase().contains('pizza'))) return 'Pizza';
    if (foodNames.any((food) => food.toLowerCase().contains('burger'))) return 'Burger';
    if (foodNames.any((food) => food.toLowerCase().contains('pasta'))) return 'Pasta Dish';
    if (foodNames.any((food) => food.toLowerCase().contains('salad'))) return 'Salad';
    if (foodNames.any((food) => food.toLowerCase().contains('sandwich'))) return 'Sandwich';
    
    // Combine first 2-3 foods
    final mainFoods = foodNames.take(3).map(_capitalize).toList();
    return mainFoods.join(' with ');
  }

  /// Capitalize first letter of each word
  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }
}

