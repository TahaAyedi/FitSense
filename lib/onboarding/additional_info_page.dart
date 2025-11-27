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
  late int _totalPages;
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
  String? _weightGoal;
  String _username = '';
  String _salutation = 'Mr';

  TextRecognizer? _textRecognizer;

  @override
  void initState() {
    super.initState();
    _totalPages = widget.isFirstTime ? 3 : 2;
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
          _weightGoal = doc.data()?['weightGoal'];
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
          'weightGoal': _weightGoal,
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
        final lower = line.toLowerCase();

        // Accept only measurement lines, ignore reference/range lines
        final isMeasurementLine =
            RegExp(r'^\s*\.{0,3}\s*\d').hasMatch(line) && // starts with dots/spaces then a number
                line.contains('kg') &&
                !line.contains('-') &&                         // no ranges
                !lower.contains('poids') &&                    // exclude "Poids normal..."
                !lower.contains('masse') &&                    // exclude "Masse de..."
                !lower.contains('indice');                     // exclude IMC lines

        if (isMeasurementLine) {
          final match = RegExp(r'(\d+[,.]?\d*)\s*kg').firstMatch(line);
          if (match != null) {
            parsedData['weight'] = match.group(1)!.replaceAll(',', '.');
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
    List<Widget> pages = [];
    if (widget.isFirstTime) {
      pages.add(_buildGenderPage());
    }
    pages.add(_buildWeightGoalPage());
    pages.add(_buildCombinedInfoPage());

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
          children: pages,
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

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {String? suffix}) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      style: TextStyle(color: AppColors.textLight),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: AppColors.textLight.withOpacity(0.7)),
        prefixIcon: Icon(icon, color: AppColors.accentCyan),
        suffixText: suffix,
        suffixStyle: TextStyle(color: AppColors.textLight.withOpacity(0.7)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: AppColors.surfaceDark,
      ),
    );
  }

  Widget _buildCombinedInfoPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(left: 24.0, right: 24.0, top: 24.0, bottom: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildTextField(_heightController, 'Height', Icons.height, suffix: 'cm'),
                const SizedBox(height: 16),
                _buildTextField(_weightController, 'Weight', Icons.monitor_weight, suffix: 'kg'),
                const SizedBox(height: 16),
                _buildTextField(_ageController, 'Age', Icons.access_time, suffix: 'Years'),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _buildTextField(_fatIndexController, 'Fat Index', Icons.pie_chart, suffix: '%')),
                    const SizedBox(width: 16),
                    Expanded(child: _buildTextField(_fatMassController, 'Fat Mass', Icons.invert_colors, suffix: 'kg')),
                  ],
                ),
                const SizedBox(height: 16),
                _buildTextField(_leanMassController, 'Lean Mass', Icons.fitness_center, suffix: 'kg'),
                const SizedBox(height: 24),
                // Stacked full-width buttons: primary Scan (filled) + secondary Upload (outlined)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton.icon(
                      icon: const Icon(Icons.camera_alt, color: AppColors.primaryDark),
                      label: const Text(
                        'Scan from Document',
                        style: TextStyle(color: AppColors.primaryDark),
                      ),
                      onPressed: _isProcessing ? null : () => _pickAndProcessImage(ImageSource.camera),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentBlue,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.photo_library, color: AppColors.textLight),
                      label: const Text(
                        'Upload from Gallery',
                        style: TextStyle(color: AppColors.textLight),
                      ),
                      onPressed: _isProcessing ? null : () => _pickAndProcessImage(ImageSource.gallery),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.accentCyan),
                        backgroundColor: AppColors.surfaceDark,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        // Update/Complete Profile Button - Always at the bottom
        Padding(
          padding: const EdgeInsets.fromLTRB(24.0, 8.0, 24.0, 24.0),
          child: ElevatedButton(
            onPressed: _isProcessing ? null : _nextPage,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentGreen,
              foregroundColor: AppColors.primaryDark,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.symmetric(vertical: 20),
              elevation: 4,
              shadowColor: AppColors.accentGreen.withOpacity(0.5),
            ),
            child: Text(
              widget.isFirstTime ? 'Complete Profile' : 'Update Profile',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeightGoalPage() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'What is your primary weight goal?',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textLight,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This helps us tailor your workout and nutrition plan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textLight.withOpacity(0.7),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 40),

          // Updated Icons: Trending Up/Down/Flat
          _buildGoalOption(
            goal: 'Gain',
            icon: Icons.trending_up,
            description: 'Increase muscle mass and overall body weight.',
            isSelected: _weightGoal == 'Gain',
            onTap: () => setState(() => _weightGoal = 'Gain'),
          ),
          _buildGoalOption(
            goal: 'Lose',
            icon: Icons.trending_down,
            description: 'Reduce body fat and achieve a lower body weight.',
            isSelected: _weightGoal == 'Lose',
            onTap: () => setState(() => _weightGoal = 'Lose'),
          ),
          _buildGoalOption(
            goal: 'Maintain',
            icon: Icons.trending_flat,
            description: 'Stay at your current weight while improving body composition.',
            isSelected: _weightGoal == 'Maintain',
            onTap: () => setState(() => _weightGoal = 'Maintain'),
          ),

          const Spacer(),

          // Continue Button
          ElevatedButton(
            onPressed: _weightGoal != null ? _nextPage : null,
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

  Widget _buildGoalOption({
    required String goal,
    required IconData icon,
    required String description,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentBlue.withOpacity(0.2) : AppColors.surfaceDark.withOpacity(0.6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.accentBlue : AppColors.textLight.withOpacity(0.3),
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.accentBlue.withOpacity(0.7),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  '$goal Weight',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textLight,
                  ),
                ),
                const Spacer(),
                Icon(
                  isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: isSelected ? AppColors.accentCyan : AppColors.textLight.withOpacity(0.5),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              description,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textLight.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

