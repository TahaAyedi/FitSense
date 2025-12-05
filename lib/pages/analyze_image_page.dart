import 'dart:io';
import 'package:fitsense/services/meal_service.dart';
import 'package:fitsense/services/meal_suggestion_service.dart';
import 'package:fitsense/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';

class AnalyzeImagePage extends StatefulWidget {
  const AnalyzeImagePage({super.key});

  @override
  State<AnalyzeImagePage> createState() => _AnalyzeImagePageState();
}

class _AnalyzeImagePageState extends State<AnalyzeImagePage> {
  File? _imageFile;
  bool _isLoading = false;
  String? _mealName;
  double? _estimatedCalories;
  List<String> _foodLabels = [];

  final ImagePicker _picker = ImagePicker();
  final MealSuggestionService _mealSuggestionService = MealSuggestionService();
  final MealService _mealService = MealService();
  late final ImageLabeler _imageLabeler;

  @override
  void initState() {
    super.initState();
    _imageLabeler = ImageLabeler(options: ImageLabelerOptions());
  }

  @override
  void dispose() {
    _imageLabeler.close();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final pickedFile = await _picker.pickImage(source: source);
      if (pickedFile != null) {
        setState(() {
          _imageFile = File(pickedFile.path);
          _mealName = null;
          _estimatedCalories = null;
          _foodLabels = [];
          _isLoading = true;
        });
        // Debug: log picked image path
        debugPrint('Picked image path: ${pickedFile.path}');
        await _analyzeImage(_imageFile!);
      }
    } catch (e) {
      _showError('Failed to pick image: $e');
    }
  }

  Future<void> _analyzeImage(File image) async {
    try {
      debugPrint('Starting image analysis for: ${image.path}');
      final inputImage = InputImage.fromFilePath(image.path);
      debugPrint('Created InputImage from file path.');
      final List<ImageLabel> labels = await _imageLabeler.processImage(inputImage);

      debugPrint('ML Kit returned ${labels.length} label(s).');
      for (var i = 0; i < labels.length; i++) {
        final label = labels[i];
        final confStr = label.confidence.toStringAsFixed(2);
        debugPrint('Label #$i: ${label.label} (confidence: $confStr)');
      }

      // Assuming the first label with highest confidence is the meal name
      if (labels.isNotEmpty) {
        // Prefer calling a service that accepts an image, but many implementations
        // only accept a textual description. Try the compatibility layer first
        // and if it fails, fall back to sending the detected labels as a
        // description to the Gemini-based text analyser.
        Map<String, dynamic> result = {'success': false};
        try {
          result = await _mealSuggestionService.analyzeImageForMeal(image.path);
          debugPrint('MealSuggestionService (compat) returned: $result');
        } catch (e, st) {
          debugPrint('Compatibility call threw: $e\n$st');
        }

        // If the compatibility/remote image-based path did not succeed,
        // fall back to using the labels (text) with the Gemini text-based
        // helper `getMealInfoFromGemini`.
        if (result['success'] != true) {
          final labelDesc = labels.map((l) => l.label).join(', ');
          debugPrint('Falling back to text analysis with labels: $labelDesc');
          try {
            result = await _mealSuggestionService.getMealInfoFromGemini(labelDesc);
            debugPrint('Gemini text analysis returned: $result');
          } catch (e, st) {
            debugPrint('Error calling Gemini helper: $e\n$st');
            result = {'success': false, 'error': 'Failed to call analysis helper.'};
          }
        }

        if (result['success'] == true) {
          setState(() {
            _mealName = result['mealName'];
            _estimatedCalories = result['estimatedCalories']?.toDouble();
            _foodLabels = labels.map((label) => label.label).toList();
          });
        } else {
          _showError(result['error'] ?? 'Image analysis failed.');
        }
      } else {
        _showError('Could not identify a meal in the image.');
      }
    } catch (e, st) {
      debugPrint('Error during image analysis: $e\n$st');
      _showError('An error occurred during image analysis: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveMeal() async {
    if (_mealName == null || _estimatedCalories == null) return;

    try {
      await _mealService.addMeal(
        date: DateTime.now().toIso8601String().substring(0, 10),
        name: _mealName!,
        calories: _estimatedCalories!,
        description: 'Analyzed from image: ${_foodLabels.join(', ')}',
      );
      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Meal saved successfully!')),
        );
      }
    } catch (e) {
      _showError('Failed to save meal: $e');
    }
  }

  void _showError(String message) {
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message, style: const TextStyle(color: Colors.white))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Bottom-sheet friendly content (no Scaffold). When shown as a modal
    // bottom sheet we rely on the caller to provide the rounded sheet
    // background; include a top drag handle and safe padding for the
    // keyboard.
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 12, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top drag handle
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
            const SizedBox(height: 16),
            const Text('Analyze a Meal',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textLight,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                )),
            const SizedBox(height: 12),
            _buildImagePicker(),
            const SizedBox(height: 20),
            if (_isLoading)
              const Center(
                  child: CircularProgressIndicator(color: AppColors.accentGreen))
            else if (_mealName != null && _estimatedCalories != null)
              _buildResultDisplay(),
            if (_mealName != null && _estimatedCalories != null && !_isLoading) ...[
              const SizedBox(height: 16),
              _buildSaveButton(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    return Column(
      children: [
        Container(
          height: 250,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surfaceDark.withAlpha(128),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.accentCyan.withAlpha(128)),
          ),
          child: _imageFile == null
              ? const Center(
                  child: Text('No image selected',
                      style: TextStyle(color: AppColors.textLight)),
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(_imageFile!, fit: BoxFit.cover, height: 250),
                ),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildPickerButton(Icons.photo_library_outlined, 'Gallery',
                () => _pickImage(ImageSource.gallery)),
            _buildPickerButton(Icons.camera_alt_outlined, 'Camera',
                () => _pickImage(ImageSource.camera)),
          ],
        ),
      ],
    );
  }

  Widget _buildPickerButton(
      IconData icon, String label, VoidCallback onPressed) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: AppColors.primaryDark),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accentCyan,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    );
  }

  Widget _buildSaveButton() {
    return ElevatedButton(
      onPressed: _saveMeal,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accentGreen,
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(16),
      ),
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
          _buildResultRow('Meal:', _mealName ?? 'N/A', AppColors.accentCyan),
          const SizedBox(height: 12),
          _buildResultRow(
              'Est. Calories:',
              _estimatedCalories?.toStringAsFixed(0) ?? 'N/A',
              AppColors.accentGreen),
          if (_foodLabels.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildResultRow('Detected:', _foodLabels.join(', '), AppColors.textLight, isDetected: true),
          ]
        ],
      ),
    );
  }

  Widget _buildResultRow(String title, String value, Color valueColor, {bool isDetected = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: isDetected ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Text(title,
            style: const TextStyle(
                color: AppColors.textLight, fontSize: 16, fontWeight: FontWeight.w500)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
                color: valueColor, fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

// Compatibility extension: supplies `analyzeImageForMeal` for projects where
// `MealSuggestionService` doesn't expose that exact method name.
// The extension attempts dynamic calls to several common method names and
// falls back to a failure map if none are available.
extension MealSuggestionServiceCompat on MealSuggestionService {
  Future<Map<String, dynamic>> analyzeImageForMeal(String imagePath) async {
    final dynamic self = this;
    // Try calling the exact method if it exists at runtime.
    try {
      return await self.analyzeImageForMeal(imagePath) as Map<String, dynamic>;
    } catch (_) {}
    // Try other common method names the service might expose.
    try {
      return await self.analyzeImage(imagePath) as Map<String, dynamic>;
    } catch (_) {}
    try {
      return await self.suggestMealFromImage(imagePath) as Map<String, dynamic>;
    } catch (_) {}
    try {
      // Some implementations may return a typed object; attempt to normalize.
      final res = await self.getMealSuggestion(imagePath);
      if (res is Map<String, dynamic>) return res;
    } catch (_) {}
    // Final fallback: return a structured failure so the page shows an error.
    return {
      'success': false,
      'error': 'MealSuggestionService does not implement analyzeImageForMeal (compat layer fallback).',
    };
  }
}