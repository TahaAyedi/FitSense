import 'package:fitsense/services/meal_service.dart';
import 'package:fitsense/services/meal_suggestion_service.dart';
import 'package:fitsense/theme/app_colors.dart';
import 'package:flutter/material.dart';

class FromDescriptionPage extends StatefulWidget {
  const FromDescriptionPage({super.key});

  @override
  State<FromDescriptionPage> createState() => _FromDescriptionPageState();
}

class _FromDescriptionPageState extends State<FromDescriptionPage> {
  final TextEditingController _descriptionController = TextEditingController();
  final MealSuggestionService _mealSuggestionService = MealSuggestionService();
  final MealService _mealService = MealService();
  bool _isLoading = false;
  String? _mealName;
  double? _estimatedCalories;

  Future<void> _analyzeDescription() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final description = _descriptionController.text.trim();
    if (description.isEmpty) {
      _showError('Please enter a description of your meal.');
      return;
    }

    setState(() {
      _isLoading = true;
      _mealName = null;
      _estimatedCalories = null;
    });

    try {
      final result = await _mealSuggestionService.getMealInfoFromGemini(description);

      if (mounted) {
        if (result['success'] == true) {
          setState(() {
            _mealName = result['mealName'];
            _estimatedCalories = (result['estimatedCalories'] as num).toDouble();
            _isLoading = false;
          });
        } else {
          _showError(result['error']);
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      _showError('An error occurred during analysis: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(message, style: const TextStyle(color: Colors.white))),
      );
    }
  }

  Future<void> _saveMeal() async {
    if (_mealName == null || _estimatedCalories == null) return;

    try {
      await _mealService.addMeal(
        date: DateTime.now().toIso8601String().substring(0, 10),
        name: _mealName!,
        calories: _estimatedCalories!,
        description: _descriptionController.text,
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showError('Failed to save meal: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: MediaQuery.of(context).viewInsets,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        decoration: BoxDecoration(
          color: AppColors.surfaceDark.withOpacity(0.95),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[600],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Describe Your Meal',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textLight,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 32),
              _buildDescriptionInput(),
              const SizedBox(height: 32),
              _buildAnalyzeButton(),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32.0),
                  child: Center(child: CircularProgressIndicator(color: AppColors.accentGreen)),
                ),
              if (_mealName != null && _estimatedCalories != null && !_isLoading) ...[
                const SizedBox(height: 32),
                _buildResultDisplay(),
                const SizedBox(height: 32),
                _buildSaveButton(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDescriptionInput() {
    return TextField(
      controller: _descriptionController,
      maxLines: 4,
      style: const TextStyle(color: AppColors.textLight, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        labelText: 'e.g., "A bowl of oatmeal with berries and nuts"',
        labelStyle: TextStyle(color: Colors.grey[400], fontWeight: FontWeight.w400),
        filled: true,
        fillColor: AppColors.primaryDark.withOpacity(0.5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.accentGreen, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade800, width: 1)),
      ),
    );
  }

  Widget _buildAnalyzeButton() {
    return ElevatedButton(
      onPressed: _isLoading ? null : _analyzeDescription,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accentGreen,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
      child: _isLoading
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(color: AppColors.primaryDark, strokeWidth: 3),
            )
          : const Text(
              'Analyze Meal',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryDark,
              ),
            ),
    );
  }

  Widget _buildSaveButton() {
    return ElevatedButton(
      onPressed: _saveMeal,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accentBlue,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
      child: const Text(
        'Save Meal',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }

  Widget _buildResultDisplay() {
    return Card(
      elevation: 8,
      color: AppColors.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      shadowColor: AppColors.primaryDark.withOpacity(0.4),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Analysis Result',
              style: TextStyle(
                color: AppColors.textLight,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Meal:',
                    style: TextStyle(
                        color: AppColors.textLight,
                        fontSize: 16,
                        fontWeight: FontWeight.w500)),
                Text(_mealName ?? 'N/A',
                    style: const TextStyle(
                        color: AppColors.accentCyan,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Est. Calories:',
                    style: TextStyle(
                        color: AppColors.textLight,
                        fontSize: 16,
                        fontWeight: FontWeight.w500)),
                Text(_estimatedCalories?.toStringAsFixed(0) ?? 'N/A',
                    style: const TextStyle(
                        color: AppColors.accentGreen,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
