import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/login_page.dart';
import '../onboarding/additional_info_page.dart';
import '../theme/app_colors.dart';
import '../services/app_state.dart';
import '../services/translator.dart';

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
  String selectedLang = "EN";
  Map<String, dynamic>? _userProfile;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
    // initialize selectedLang from global app locale and listen for changes
    selectedLang = appLocale.value.languageCode.toUpperCase();
    appLocale.addListener(() {
      setState(() {
        selectedLang = appLocale.value.languageCode.toUpperCase();
      });
    });
  }

  Future<void> _loadUserProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userName =
        _userProfile?['username'] ??
        user?.displayName ??
        user?.email?.split('@').first ??
        'User';
    final gender = _userProfile?['gender'] ?? 'male';
    final salutation = gender == 'male' ? 'Mr' : 'Ms';

    return Container(
      decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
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
                          color: AppColors.primaryDark.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.textLight,
                          ),
                          onPressed: () => widget.onNavigateToHome(0),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        Translator.t('profile'),
                        style: const TextStyle(
                          color: AppColors.textLight,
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
                    decoration: const BoxDecoration(
                      gradient: AppColors.ctaGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const CircleAvatar(
                      radius: 50,
                      backgroundColor: AppColors.surfaceDark,
                      child: Icon(
                        Icons.person_rounded,
                        color: AppColors.accentCyan,
                        size: 50,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // User Info
                  Text(
                    "${Translator.t('hello')}, $salutation $userName!",
                    style: const TextStyle(
                      color: AppColors.textLight,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),

            // -------- BODY SECTION --------
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceDark,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 30,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Profile Management Section
                      Text(
                        Translator.t('profile_management'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textLight,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Update Profile
                      _buildSettingItem(
                        icon: Icons.edit_rounded,
                        title: Translator.t('update_profile'),
                        subtitle: Translator.t('update_profile_sub'),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const AdditionalInfoPage(isFirstTime: false),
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
                      if (_userProfile?['profileCompleted'] == true)
                        const SizedBox(height: 12),

                      const SizedBox(height: 30),

                      // General Section
                      Text(
                        Translator.t('general_settings'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textLight,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Language Setup
                      _buildSettingItem(
                        icon: Icons.language_rounded,
                        title: Translator.t('language_setup'),
                        subtitle: Translator.t('language_sub'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildLanguageButton("FR", selectedLang == "FR"),
                            const SizedBox(width: 8),
                            _buildLanguageButton("EN", selectedLang == "EN"),
                          ],
                        ),
                        onTap: () {},
                      ),
                      const SizedBox(height: 12),

                      // Change Password
                      _buildSettingItem(
                        icon: Icons.lock_reset_rounded,
                        title: Translator.t('change_password'),
                        subtitle: Translator.t('change_password_sub'),
                        onTap: () => _showChangePasswordDialog(),
                      ),
                      const SizedBox(height: 12),

                      // App Mode (replaces Privacy & Terms)
                      _buildSettingItem(
                        icon: Icons.brightness_6_rounded,
                        title: Translator.t('app_mode'),
                        subtitle: Translator.t('app_mode'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildThemeButton(
                              Translator.t('dark'),
                              appThemeMode.value == ThemeMode.dark,
                              ThemeMode.dark,
                            ),
                            const SizedBox(width: 8),
                            _buildThemeButton(
                              Translator.t('light'),
                              appThemeMode.value == ThemeMode.light,
                              ThemeMode.light,
                            ),
                          ],
                        ),
                        onTap: () {},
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
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.logout_rounded,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                Translator.t('log_out'),
                                style: const TextStyle(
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
                          Translator.t('app_version'),
                          style: TextStyle(
                            color: AppColors.textLight.withOpacity(0.5),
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
                  color: AppColors.textLight,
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
              color: AppColors.textLight.withOpacity(0.8),
              fontSize: 16,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textLight,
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
          color: AppColors.primaryDark.withOpacity(0.4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.accentBlue.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.accentCyan.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.accentCyan, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textLight,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textLight.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
            trailing ??
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: AppColors.textLight.withOpacity(0.5),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageButton(String label, bool active) {
    return GestureDetector(
      onTap: () {
        setState(() => selectedLang = label);
        // update global locale
        appLocale.value = Locale(label.toLowerCase());
        _showMsg("Language switched to $label");
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? AppColors.accentGreen
              : AppColors.primaryDark.withOpacity(0.4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active
                ? AppColors.accentGreen
                : AppColors.textLight.withOpacity(0.3),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : AppColors.textLight,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildThemeButton(String label, bool active, ThemeMode mode) {
    return GestureDetector(
      onTap: () {
        appThemeMode.value = mode;
        _showMsg("Theme switched to $label");
        setState(() {});
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? AppColors.accentGreen
              : AppColors.primaryDark.withOpacity(0.4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active
                ? AppColors.accentGreen
                : AppColors.textLight.withOpacity(0.3),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : AppColors.textLight,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showMsg('Not signed in');
      return;
    }

    final currentPwdCtrl = TextEditingController();
    final newPwdCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Password'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'You can send a reset email or change your password now (requires current password).',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: currentPwdCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Current password',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: newPwdCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New password'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              // send reset email to registered email
              final email = user.email;
              if (email == null) {
                _showMsg('No email available');
                return;
              }
              try {
                await FirebaseAuth.instance.sendPasswordResetEmail(
                  email: email,
                );
                _showMsg('Password reset email sent to $email');
              } on FirebaseAuthException catch (e) {
                _showMsg('Error: ${e.message}');
              }
            },
            child: const Text('Send reset email'),
          ),
          TextButton(
            onPressed: () async {
              final current = currentPwdCtrl.text.trim();
              final neu = newPwdCtrl.text.trim();
              if (current.isEmpty || neu.isEmpty) {
                _showMsg('Please fill current and new password');
                return;
              }
              Navigator.of(context).pop();
              try {
                final cred = EmailAuthProvider.credential(
                  email: user.email!,
                  password: current,
                );
                await user.reauthenticateWithCredential(cred);
                await user.updatePassword(neu);
                _showMsg('Password updated successfully');
              } on FirebaseAuthException catch (e) {
                _showMsg('Error: ${e.message}');
              } catch (e) {
                _showMsg('Failed to update password');
              }
            },
            child: const Text('Change now'),
          ),
        ],
      ),
    );
  }
}
