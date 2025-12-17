import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/login_page.dart';
import '../onboarding/additional_info_page.dart';
import '../theme/app_colors.dart';

class ProfileScreen extends StatefulWidget {
  final Function(int) onNavigateToHome;
  final VoidCallback onProfileUpdate;

  const ProfileScreen({
    super.key,
    required this.onNavigateToHome,
    required this.onProfileUpdate,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _userProfile;

  // local double for slider (0 = dark, 1 = bright)
  double _themeValue = AppColors.isBright.value ? 1.0 : 0.0;
  late VoidCallback _themeListener;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();

    // Listen to global theme changes so UI updates reactively
    _themeListener = () {
      setState(() {
        _themeValue = AppColors.isBright.value ? 1.0 : 0.0;
      });
    };
    AppColors.isBright.addListener(_themeListener);
  }

  @override
  void dispose() {
    AppColors.isBright.removeListener(_themeListener);
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists) {
        setState(() {
          _userProfile = doc.data();
        });
      }
    }
  }

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
    );
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.accentGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userName = _userProfile?['username'] ?? user?.displayName ?? user?.email?.split('@').first ?? 'User';
    final gender = _userProfile?['gender'] ?? 'male';
    final salutation = gender == 'male' ? 'Mr' : 'Ms';

    return Container(
      decoration: BoxDecoration(gradient: AppColors.backgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          children: [
            // -------- HEADER SECTION --------
            Container(
              padding: const EdgeInsets.fromLTRB(20, 50, 20, 30),
              child: Column(
                children: [
                  // Back Button and Title
                  Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: Icon(Icons.arrow_back_rounded, color: AppColors.textColor),
                          onPressed: () => widget.onNavigateToHome(0),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        "Profile",
                        style: TextStyle(
                          color: AppColors.textColor,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),

                  // User Avatar
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      gradient: AppColors.ctaGradient,
                      shape: BoxShape.circle,
                    ),
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: AppColors.surface,
                      child: Icon(
                        Icons.person_rounded,
                        color: AppColors.accentCyanColor,
                        size: 50,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // User Info
                  Text(
                    "Hello, $salutation $userName!",
                    style: TextStyle(
                      color: AppColors.textColor,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (user?.email != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      user!.email!,
                      style: TextStyle(
                        color: AppColors.textColor.withOpacity(0.8),
                        fontSize: 16,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),

                  // Profile Completion Status
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: (_userProfile?['profileCompleted'] == true
                          ? AppColors.accentGreen
                          : Colors.orange
                      ).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (_userProfile?['profileCompleted'] == true
                            ? AppColors.accentGreen
                            : Colors.orange
                        ).withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      _userProfile?['profileCompleted'] == true
                          ? "Profile Complete"
                          : "Profile Incomplete",
                      style: TextStyle(
                        color: _userProfile?['profileCompleted'] == true
                            ? AppColors.accentGreen
                            : Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // -------- BODY SECTION --------
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Profile Management Section
                      Text(
                        "Profile Management",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textColor,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Update Profile
                      _buildSettingItem(
                        icon: Icons.edit_rounded,
                        title: "Update Profile",
                        subtitle: "Edit your personal information",
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AdditionalInfoPage(isFirstTime: false),
                            ),
                          );
                          _loadUserProfile();
                          widget.onProfileUpdate();
                        },
                      ),
                      const SizedBox(height: 12),

                      // View Profile Stats
                      if (_userProfile?['profileCompleted'] == true)
                        _buildSettingItem(
                          icon: Icons.analytics_rounded,
                          title: "View Profile Stats",
                          subtitle: "See your health metrics",
                          onTap: () => _showProfileStats(context),
                        ),
                      if (_userProfile?['profileCompleted'] == true) const SizedBox(height: 12),

                      const SizedBox(height: 30),

                      // General Section
                      Text(
                        "General Settings",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textColor,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Theme Slider (Dark <-> Bright)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.accentBlueColor.withOpacity(0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppColors.accentCyanColor.withOpacity(0.2),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(Icons.brightness_6_rounded, color: AppColors.accentCyanColor, size: 22),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Theme",
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _themeValue == 0.0 ? "Dark" : "Bright",
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: AppColors.textColor.withOpacity(0.7),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Slider control
                            Slider(
                              value: _themeValue,
                              min: 0.0,
                              max: 1.0,
                              divisions: 1,
                              activeColor: AppColors.accentGreen,
                              inactiveColor: AppColors.accentBlueColor.withOpacity(0.4),
                              label: _themeValue == 0.0 ? 'Dark' : 'Bright',
                              onChanged: (val) {
                                setState(() {
                                  _themeValue = val;
                                });
                              },
                              onChangeEnd: (val) {
                                // Update global theme flag
                                AppColors.isBright.value = val >= 0.5;
                                // optional: show a quick message
                                _showMsg(AppColors.isBright.value ? 'Bright theme enabled' : 'Dark theme enabled');
                              },
                            ),
                          ],
                        ),
                      ),

                      // Change Password
                      _buildSettingItem(
                        icon: Icons.lock_reset_rounded,
                        title: "Change Password",
                        subtitle: "Update your account password",
                        onTap: () => _showMsg("Change Password"),
                      ),
                      const SizedBox(height: 12),

                      // Privacy Policy
                      _buildSettingItem(
                        icon: Icons.privacy_tip_rounded,
                        title: "Privacy Policy",
                        subtitle: "Learn about our privacy practices",
                        onTap: () => _showMsg("Privacy Policy"),
                      ),
                      const SizedBox(height: 12),

                      // Terms and Conditions
                      _buildSettingItem(
                        icon: Icons.description_rounded,
                        title: "Terms and Conditions",
                        subtitle: "Read our terms of service",
                        onTap: () => _showMsg("Terms and Conditions"),
                      ),

                      const SizedBox(height: 40),

                      // Logout Button
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: AppColors.ctaGradient,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.accentGreen.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: () => _logout(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.logout_rounded, color: Colors.white),
                              SizedBox(width: 12),
                              Text(
                                "LOG OUT",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // App Version
                      Center(
                        child: Text(
                          "FitSense v1.0.0",
                          style: TextStyle(
                            color: AppColors.textColor.withOpacity(0.5),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showProfileStats(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.accentCyan, width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Your Profile Stats",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textColor,
                ),
              ),
              const SizedBox(height: 20),
              _buildStatItem('Height', '${_userProfile?['height'] ?? '--'} cm'),
              _buildStatItem('Weight', '${_userProfile?['weight'] ?? '--'} kg'),
              _buildStatItem('Age', '${_userProfile?['age'] ?? '--'} years'),
              if (_userProfile?['fatIndex'] != null)
                _buildStatItem('Fat Index', '${_userProfile?['fatIndex']} %'),
              if (_userProfile?['fatMass'] != null)
                _buildStatItem('Fat Mass', '${_userProfile?['fatMass']} kg'),
              if (_userProfile?['leanMass'] != null)
                _buildStatItem('Lean Mass', '${_userProfile?['leanMass']} kg'),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentGreen,
                    foregroundColor: AppColors.primaryDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColors.textColor.withOpacity(0.8),
              fontSize: 16,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: AppColors.textColor,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.accentBlueColor.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.accentCyanColor.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.accentCyanColor, size: 22),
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
                      color: AppColors.textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textColor.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
            trailing ?? Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: AppColors.textColor.withOpacity(0.5),
            ),
          ],
        ),
      ),
    );
  }
}
