import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitsense/pages/home_page.dart';
import 'dart:math';
import 'package:fitsense/theme/app_colors.dart';

class AdditionalInfoPage extends StatefulWidget {
  final bool isFirstTime;
  const AdditionalInfoPage({super.key, this.isFirstTime = true});

  @override
  State<AdditionalInfoPage> createState() => _AdditionalInfoPageState();
}

class _AdditionalInfoPageState extends State<AdditionalInfoPage> {
  final PageController _pageController = PageController();
  final int _totalPages = 4;
  int _currentPage = 0;
  double _progress = 0.0;
  bool _isProcessing = false;

  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _ageController = TextEditingController();
  final _fatIndexController = TextEditingController();
  final _fatMassController = TextEditingController();
  final _leanMassController = TextEditingController();

  String _gender = 'male';
  String _username = '';
  String _salutation = 'Mr';

  TextRecognizer? _textRecognizer;

  @override
  void initState() {
    super.initState();
    _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    _progress = 1.0 / _totalPages;
    _pageController.addListener(_pageListener);
    _loadUserData();
  }

  void _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists) {
        setState(() {
          _username = doc.data()?['username'] ?? user.displayName ?? user.email?.split('@').first ?? 'User';
          _gender = doc.data()?['gender'] ?? 'male';
          _salutation = _gender == 'male' ? 'Mr' : 'Ms';
          _heightController.text = doc.data()?['height']?.toString() ?? '';
          _weightController.text = doc.data()?['weight']?.toString() ?? '';
          _ageController.text = doc.data()?['age']?.toString() ?? '';
          _fatIndexController.text = doc.data()?['fatIndex']?.toString() ?? '';
          _fatMassController.text = doc.data()?['fatMass']?.toString() ?? '';
          _leanMassController.text = doc.data()?['leanMass']?.toString() ?? '';
        });
      } else {
        setState(() {
          _username = user.displayName ?? user.email?.split('@').first ?? 'User';
        });
      }
    }
  }

  void _pageListener() {
    final page = _pageController.hasClients ? (_pageController.page ?? 0.0) : 0.0;
    final newPage = page.round();
    if (newPage != _currentPage) {
      setState(() {
        _currentPage = newPage;
        _progress = (_currentPage + 1) / _totalPages;
      });
    }
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      final next = _currentPage + 1;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _saveData();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      final prev = _currentPage - 1;
      _pageController.animateToPage(
        prev,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _saveData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'username': _username,
          'gender': _gender,
          'height': _heightController.text,
          'weight': _weightController.text,
          'age': _ageController.text,
          'fatIndex': _fatIndexController.text,
          'fatMass': _fatMassController.text,
          'leanMass': _leanMassController.text,
          'profileCompleted': true,
          'lastUpdated': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        if (!mounted) return;

        if (widget.isFirstTime) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const HomePage()),
                (Route<dynamic> route) => false,
          );
        } else {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Profile updated successfully!',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 16,
                ),
              ),
              backgroundColor: AppColors.accentGreen,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e')));
      }
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No authenticated user.')));
    }
  }

  Future<void> _pickAndProcessImage(ImageSource source) async {
    if (_textRecognizer == null) return;

    try {
      final pickedFile = await ImagePicker().pickImage(source: source);
      if (pickedFile == null) return;

      setState(() => _isProcessing = true);

      final inputImage = InputImage.fromFilePath(pickedFile.path);
      final recognizedText = await _textRecognizer!.processImage(inputImage);

      setState(() => _isProcessing = false);

      if (!mounted) return;

      final parsedData = _parseTextData(recognizedText.text);
      _showParsedDataConfirmation(parsedData);

    } catch (e) {
      setState(() => _isProcessing = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to process image: $e')),
      );
    }
  }

  Map<String, String> _parseTextData(String text) {
    final parsedData = <String, String>{};

    debugPrint('=== FULL RECOGNIZED TEXT ===');
    debugPrint(text);

    final lines = text.split('\n');

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;

      // HEIGHT
      if (parsedData['height'] == null) {
        if (line.contains('cm')) {
          final match = RegExp(r'(\d+[,.]?\d*)\s*cm').firstMatch(line);
          if (match != null) {
            parsedData['height'] = match.group(1)!.replaceAll(',', '.');
          }
        }
        final heightMatch = RegExp(r'\b(1[5-9][0-9]|2[0-1][0-9]|220)\b').firstMatch(line);
        if (heightMatch != null) {
          final value = heightMatch.group(0)!;
          if (int.tryParse(value) != null) {
            parsedData['height'] = value;
          }
        }
      }

      // WEIGHT
      if (parsedData['weight'] == null) {
        if (line.contains('kg')) {
          final match = RegExp(r'(\d+[,.]?\d*)\s*kg').firstMatch(line);
          if (match != null) {
            parsedData['weight'] = match.group(1)!.replaceAll(',', '.');
          }
        }
        final weightMatch = RegExp(r'\b([4-9][0-9]|1[0-4][0-9]|150)\b').firstMatch(line);
        if (weightMatch != null) {
          final value = weightMatch.group(0)!;
          if (int.tryParse(value) != null) {
            parsedData['weight'] = value;
          }
        }
      }

      // AGE
      if (parsedData['age'] == null) {
        if (line.toLowerCase().contains('age') || line.toLowerCase().contains('âge')) {
          for (int j = i; j < min(i + 3, lines.length); j++) {
            final ageLine = lines[j].trim();
            final ageMatch = RegExp(r'\b(\d{1,2})\b').firstMatch(ageLine);
            if (ageMatch != null) {
              final age = int.tryParse(ageMatch.group(1)!);
              if (age != null && age >= 10 && age <= 100) {
                parsedData['age'] = ageMatch.group(1)!;
                break;
              }
            }
          }
        }

        if (line.contains('♂') || line.contains('♀')) {
          final ageMatch = RegExp(r'(\d{1,2})\s*[♂♀]').firstMatch(line);
          if (ageMatch != null) {
            final age = int.tryParse(ageMatch.group(1)!);
            if (age != null && age >= 10 && age <= 100) {
              parsedData['age'] = ageMatch.group(1)!;
            }
          }
        }
      }

      // FAT INDEX
      if (parsedData['fatIndex'] == null) {
        if (line.contains('%')) {
          final match = RegExp(r'(\d+[,.]?\d*)\s*%').firstMatch(line);
          if (match != null) {
            final value = double.tryParse(match.group(1)!.replaceAll(',', '.'));
            if (value != null && value >= 1 && value <= 60) {
              parsedData['fatIndex'] = match.group(1)!.replaceAll(',', '.');
            }
          }
        }

        if (line.toLowerCase().contains('indice') && line.toLowerCase().contains('raisse')) {
          final match = RegExp(r'(\d+[,.]?\d*)').firstMatch(line);
          if (match != null) {
            final value = double.tryParse(match.group(1)!.replaceAll(',', '.'));
            if (value != null && value >= 1 && value <= 60) {
              parsedData['fatIndex'] = match.group(1)!.replaceAll(',', '.');
            }
          }
        }
      }

      // FAT MASS
      if (parsedData['fatMass'] == null) {
        if (line.toLowerCase().contains('masse') && line.toLowerCase().contains('raisse') && line.contains('kg')) {
          final match = RegExp(r'(\d+[,.]?\d*)\s*kg').firstMatch(line);
          if (match != null) {
            parsedData['fatMass'] = match.group(1)!.replaceAll(',', '.');
          }
        }
      }

      // LEAN MASS
      if (parsedData['leanMass'] == null) {
        if ((line.toLowerCase().contains('sans') && line.toLowerCase().contains('raisse')) ||
            line.toLowerCase().contains('masse maigre')) {
          final match = RegExp(r'(\d+[,.]?\d*)\s*k[og]').firstMatch(line);
          if (match != null) {
            parsedData['leanMass'] = match.group(1)!.replaceAll(',', '.');
          } else {
            final numberMatch = RegExp(r'(\d+[,.]?\d*)').firstMatch(line);
            if (numberMatch != null) {
              parsedData['leanMass'] = numberMatch.group(1)!.replaceAll(',', '.');
            }
          }
        }

        if (line.toLowerCase().contains('lean') && line.contains('kg')) {
          final match = RegExp(r'(\d+[,.]?\d*)\s*kg').firstMatch(line);
          if (match != null) {
            parsedData['leanMass'] = match.group(1)!.replaceAll(',', '.');
          }
        }
      }
    }

    return parsedData;
  }

  void _showParsedDataConfirmation(Map<String, String> parsedData) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.accentCyan, width: 1),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.fact_check, color: AppColors.accentGreen, size: 24),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Extracted Information',
                          style: TextStyle(
                            color: AppColors.textLight,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'The following information was extracted from your document:',
                    style: TextStyle(
                      color: AppColors.textLight.withOpacity(0.8),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (parsedData.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          'No recognizable data found in the document.',
                          style: TextStyle(
                            color: AppColors.textLight.withOpacity(0.7),
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.accentBlue.withOpacity(0.3)),
                      ),
                      child: Column(
                        children: [
                          if (parsedData['height'] != null)
                            _buildDataRow('Height:', '${parsedData['height']} cm', Icons.height),
                          if (parsedData['weight'] != null)
                            _buildDataRow('Weight:', '${parsedData['weight']} kg', Icons.monitor_weight),
                          if (parsedData['age'] != null)
                            _buildDataRow('Age:', '${parsedData['age']} years', Icons.access_time),
                          if (parsedData['fatIndex'] != null)
                            _buildDataRow('Fat Index:', '${parsedData['fatIndex']} %', Icons.pie_chart),
                          if (parsedData['fatMass'] != null)
                            _buildDataRow('Fat Mass:', '${parsedData['fatMass']} kg', Icons.invert_colors),
                          if (parsedData['leanMass'] != null)
                            _buildDataRow('Lean Mass:', '${parsedData['leanMass']} kg', Icons.fitness_center),
                        ],
                      ),
                    ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: AppColors.accentCyan),
                            ),
                          ),
                          child: Text(
                            'Cancel',
                            style: TextStyle(
                              color: AppColors.accentCyan,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            if (parsedData['height'] != null) _heightController.text = parsedData['height']!;
                            if (parsedData['weight'] != null) _weightController.text = parsedData['weight']!;
                            if (parsedData['age'] != null) _ageController.text = parsedData['age']!;
                            if (parsedData['fatIndex'] != null) _fatIndexController.text = parsedData['fatIndex']!;
                            if (parsedData['fatMass'] != null) _fatMassController.text = parsedData['fatMass']!;
                            if (parsedData['leanMass'] != null) _leanMassController.text = parsedData['leanMass']!;

                            Navigator.of(context).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text('Data successfully extracted and filled!'),
                                backgroundColor: AppColors.accentGreen,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accentGreen,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Use This Data',
                            style: TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDataRow(String label, String value, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.primaryDark.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accentBlue.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.accentBlue.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.accentCyan, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: AppColors.textLight.withOpacity(0.7),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: AppColors.textLight,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _previousPage,
          color: AppColors.textLight,
        ),
        title: Text(
          widget.isFirstTime ? 'Complete Your Profile' : 'Update Profile',
          style: TextStyle(
            color: AppColors.textLight,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: AppColors.primaryDark,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4.0),
          child: TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            tween: Tween<double>(begin: 0.0, end: _progress),
            builder: (context, value, child) => LinearProgressIndicator(
              value: value,
              backgroundColor: AppColors.surfaceDark,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accentGreen),
            ),
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: _isProcessing
            ? _buildLoadingState()
            : PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildGenderPage(),
            _buildInfoPage(controller: _heightController, label: 'Height (cm)', icon: Icons.height, isLastPage: false),
            _buildInfoPage(controller: _weightController, label: 'Weight (kg)', icon: Icons.monitor_weight, isLastPage: false),
            _buildInfoPage(controller: _ageController, label: 'Age (Years)', icon: Icons.access_time, isLastPage: true),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: AppColors.ctaGradient,
              shape: BoxShape.circle,
            ),
            child: const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Processing Image...',
            style: TextStyle(
              color: AppColors.textLight,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Analyzing your document',
            style: TextStyle(
              color: AppColors.textLight.withOpacity(0.7),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenderPage() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Welcome Section
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.ctaGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const Icon(Icons.person_rounded, size: 40, color: Colors.white),
                const SizedBox(height: 12),
                Text(
                  'Hi, you are $_salutation $_username',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Please select your gender to personalize your experience',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),

          // Gender Selection
          Text(
            'Select Gender',
            style: TextStyle(
              color: AppColors.textLight,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),

          // Male Option
          _buildGenderOption(
            title: 'Male',
            subtitle: 'Mr',
            isSelected: _gender == 'male',
            onTap: () {
              setState(() {
                _gender = 'male';
                _salutation = 'Mr';
              });
            },
          ),
          const SizedBox(height: 16),

          // Female Option
          _buildGenderOption(
            title: 'Female',
            subtitle: 'Ms/Mrs',
            isSelected: _gender == 'female',
            onTap: () {
              setState(() {
                _gender = 'female';
                _salutation = 'Ms';
              });
            },
          ),

          const Spacer(),

          // Continue Button
          ElevatedButton(
            onPressed: _nextPage,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentGreen,
              foregroundColor: AppColors.primaryDark,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.symmetric(vertical: 20),
              elevation: 4,
              shadowColor: AppColors.accentGreen.withOpacity(0.5),
            ),
            child: const Text(
              'Continue',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenderOption({
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentGreen.withOpacity(0.2) : AppColors.surfaceDark.withOpacity(0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.accentGreen : AppColors.textLight.withOpacity(0.3),
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.accentGreen : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.accentGreen : AppColors.textLight.withOpacity(0.5),
                ),
              ),
              child: Icon(
                isSelected ? Icons.check_rounded : null,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textLight,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textLight.withOpacity(0.7),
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

  Widget _buildInfoPage({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool isLastPage,
  }) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextFormField(
            controller: controller,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: AppColors.textLight),
            decoration: InputDecoration(
              labelText: label,
              labelStyle: TextStyle(color: Colors.grey[400]),
              prefixIcon: Icon(icon, color: AppColors.accentCyan),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey.shade700),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.accentGreen, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            icon: const Icon(Icons.camera_alt),
            label: const Text('Scan from Document'),
            onPressed: _isProcessing ? null : () => _pickAndProcessImage(ImageSource.camera),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentBlue,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            icon: const Icon(Icons.photo_library),
            label: const Text('Upload from Gallery'),
            onPressed: _isProcessing ? null : () => _pickAndProcessImage(ImageSource.gallery),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentCyan,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: _isProcessing ? null : _nextPage,
            child: Text(isLastPage ? 'Complete Profile' : 'Continue'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentGreen,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.symmetric(vertical: 20),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _ageController.dispose();
    _fatIndexController.dispose();
    _fatMassController.dispose();
    _leanMassController.dispose();
    _textRecognizer?.close();
    super.dispose();
  }
}