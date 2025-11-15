import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/meal_service.dart';

class TestMealPage extends StatefulWidget {
  const TestMealPage({super.key});

  @override
  State<TestMealPage> createState() => _TestMealPageState();
}

class _TestMealPageState extends State<TestMealPage> {
  final MealService _mealService = MealService();
  String _status = 'Ready to test';
  bool _isLoading = false;

  Future<void> _testAddMeal() async {
    setState(() {
      _isLoading = true;
      _status = 'Adding meal...';
    });

    try {
      // Check if user is authenticated
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          _status = '❌ ERROR: User not authenticated. Please log in first.';
          _isLoading = false;
        });
        return;
      }

      _status = '✅ User authenticated: ${user.uid}\nAdding meal...';
      setState(() {});

      final today = DateTime.now();
      final dateStr =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      await _mealService.addMeal(
        date: dateStr,
        name: 'Test Meal',
        calories: 500,
        description: 'Test meal for debugging',
      );

      setState(() {
        _status = '✅ SUCCESS: Meal added successfully!';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = '❌ ERROR: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _testGetMeals() async {
    setState(() {
      _isLoading = true;
      _status = 'Fetching meals...';
    });

    try {
      final today = DateTime.now();
      final dateStr =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      final meals = await _mealService.getMealsForDate(dateStr);

      setState(() {
        _status =
            '✅ SUCCESS: Found ${meals.length} meals\n${meals.map((m) => '${m.name}: ${m.calories}kcal').join('\n')}';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = '❌ ERROR: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Test Meal Service'),
        backgroundColor: Colors.blueAccent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User info
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'User Information:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    StreamBuilder<User?>(
                      stream: FirebaseAuth.instance.authStateChanges(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Text('Checking auth...');
                        }
                        final user = snapshot.data;
                        if (user == null) {
                          return const Text('❌ Not logged in');
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('✅ Logged in'),
                            Text('Email: ${user.email}'),
                            Text('UID: ${user.uid}'),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Status display
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Status:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _status,
                      style: const TextStyle(
                        fontSize: 14,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _testAddMeal,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Meal'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _testGetMeals,
                    icon: const Icon(Icons.list),
                    label: const Text('Get Meals'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Instructions
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Troubleshooting:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '1. Make sure you\'re logged in\n'
                      '2. Update Firestore rules:\n'
                      '   Go to Firebase Console > Firestore > Rules\n'
                      '3. Use these rules:\n\n'
                      'rules_version = "2";\n'
                      'service cloud.firestore {\n'
                      '  match /databases/{database}/documents {\n'
                      '    match /meals/{document=**} {\n'
                      '      allow read, write: if request.auth != null;\n'
                      '    }\n'
                      '  }\n'
                      '}\n\n'
                      '4. Click "Publish" in Firebase Console',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
