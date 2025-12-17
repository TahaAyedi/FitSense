import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/login_page.dart';
import '../pages/myday_page.dart';
import '../theme/app_colors.dart';
import '../services/pedometer_service.dart';
import '../services/meal_service.dart';
import 'profile_page.dart';
import 'workout_program_page.dart'; // Import the new page

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  Map<String, dynamic>? _userProfile;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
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

  List<Widget> get _widgetOptions => <Widget>[
    HomeContent(userProfile: _userProfile, onProfileUpdate: _loadUserProfile),
    const MyDayPage(),
    const WorkoutProgramPage(), // Replace RewardsPage
    ProfileScreen(
      onNavigateToHome: (index) => _onItemTapped(index),
      onProfileUpdate: _loadUserProfile,
    ),
  ];

  Future<void> logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();

    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
            (Route<dynamic> route) => false,
      );
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _widgetOptions),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.surfaceDark,
          selectedItemColor: AppColors.accentGreen,
          unselectedItemColor: AppColors.textLight.withOpacity(0.6),
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
          showSelectedLabels: true,
          showUnselectedLabels: true,
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          items: [
            BottomNavigationBarItem(
              icon: Icon(_selectedIndex == 0 ? Icons.home_rounded : Icons.home_outlined),
              label: "Home",
            ),
            BottomNavigationBarItem(
              icon: Icon(_selectedIndex == 1 ? Icons.bar_chart_rounded : Icons.bar_chart_outlined),
              label: "My Day",
            ),
            BottomNavigationBarItem(
              icon: Icon(_selectedIndex == 2 ? Icons.fitness_center_rounded : Icons.fitness_center_outlined),
              label: "Workout",
            ),
            BottomNavigationBarItem(
              icon: Icon(_selectedIndex == 3 ? Icons.person_rounded : Icons.person_outline),
              label: "Profile",
            ),
          ],
        ),
      ),
    );
  }
}

// ... (The rest of the file remains the same)
class HomeContent extends StatefulWidget {
  final Map<String, dynamic>? userProfile;
  final VoidCallback onProfileUpdate;

  const HomeContent({super.key, this.userProfile, required this.onProfileUpdate});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  final PedometerService _pedometerService = PedometerService();
  final MealService _mealService = MealService();

  static const int stepsGoal = 10000;
  static const double caloriesGoal = 2000.0;

  @override
  void initState() {
    super.initState();
    _pedometerService.initialize();
  }

  @override
  void dispose() {
    _pedometerService.dispose();
    super.dispose();
  }

  String _todayDateString() {
    final now = DateTime.now();
    final y = now.year;
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userProfile = widget.userProfile;

    return Container(
      decoration: BoxDecoration(gradient: AppColors.backgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top area: greeting, avatar, notifications
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      child: Row(
                        children: [
                          // Avatar with gradient ring
                          InkWell(
                            onTap: () {
                              Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProfileScreen(onNavigateToHome: (i) {}, onProfileUpdate: widget.onProfileUpdate)));
                            },
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                gradient: AppColors.ctaGradient,
                                shape: BoxShape.circle,
                              ),
                              child: CircleAvatar(
                                radius: 26,
                                backgroundColor: AppColors.surface,
                                child: Icon(Icons.person_rounded, color: AppColors.accentCyanColor, size: 28),
                              ),
                            ),
                          ),

                          const SizedBox(width: 12),

                          // Greeting (time-based + username if available)
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Builder(builder: (context) {
                                  final hour = DateTime.now().hour;
                                  final greeting = hour < 12 ? 'Good Morning' : (hour < 17 ? 'Good Afternoon' : 'Good Evening');
                                  final name = userProfile?['username'] ?? user?.displayName ?? user?.email?.split('@').first ?? '';
                                  final nameSuffix = name.isNotEmpty ? ', $name' : '';
                                  return Text(
                                    '$greeting$nameSuffix',
                                    style: TextStyle(
                                      color: AppColors.textColor,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  );
                                }),
                                const SizedBox(height: 4),
                                Text(
                                  'Let\'s crush today\'s goals',
                                  style: TextStyle(
                                    color: AppColors.textColor.withOpacity(0.75),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Notifications button
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.4),
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: Icon(Icons.notifications_none_rounded, color: AppColors.textColor),
                              onPressed: () {},
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Search bar + quick actions
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: AppColors.surface.withOpacity(0.9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.search, color: AppColors.textColor.withOpacity(0.6)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      style: TextStyle(color: AppColors.textColor),
                                      decoration: InputDecoration(
                                        hintText: 'Search workouts, meals, tips',
                                        hintStyle: TextStyle(color: AppColors.textColor.withOpacity(0.5)),
                                        border: InputBorder.none,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Quick add button
                          Container(
                            decoration: BoxDecoration(
                              gradient: AppColors.ctaGradient,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: IconButton(
                              icon: Icon(Icons.add, color: Colors.white),
                              onPressed: () {
                                Navigator.push(context, MaterialPageRoute(builder: (_) => const AddContentPage()));
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Horizontal Cards (Goals / Challenges)
                    SizedBox(
                      height: 160,
                      child: PageView(
                        controller: PageController(viewportFraction: 0.86),
                        children: [
                          _GoalCard(
                            title: 'Weekly Activity',
                            subtitle: '3/5 workouts',
                            progress: 0.6,
                            accent: AppColors.accentGreenColor,
                          ),
                          _GoalCard(
                            title: 'Hydration',
                            subtitle: '1.8L of 3L',
                            progress: 0.45,
                            accent: AppColors.accentCyanColor,
                          ),
                          _GoalCard(
                            title: 'Calories',
                            subtitle: '1500 / 2000 kcal',
                            progress: 0.75,
                            accent: AppColors.accentBlueColor,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Stats row (dynamic)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Steps from pedometer stream
                          StreamBuilder<int>(
                            stream: _pedometerService.stepCountStream,
                            initialData: 0,
                            builder: (context, snapshot) {
                              final steps = snapshot.data ?? 0;
                              final pct = (steps / stepsGoal).clamp(0.0, 1.0);
                              return _StatTile(label: 'Steps', value: steps.toString(), percent: pct, color: AppColors.accentGreenColor);
                            },
                          ),

                          // Calories from today's meals stream
                          StreamBuilder<List>(
                            stream: _mealService.getMealsForDateStream(_todayDateString()),
                            builder: (context, snapshot) {
                              double total = 0.0;
                              if (snapshot.hasData) {
                                final meals = snapshot.data!;
                                for (var m in meals) {
                                  try {
                                    total += (m.calories as num).toDouble();
                                  } catch (_) {}
                                }
                              }
                              final pct = (total / caloriesGoal).clamp(0.0, 1.0);
                              return _StatTile(label: 'Calories', value: '${total.toInt()}', percent: pct, color: AppColors.accentBlueColor);
                            },
                          ),

                          // Sleep (static 0h)
                          _StatTile(label: 'Sleep', value: '0h', percent: 0.0, color: AppColors.accentCyanColor),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                  ],
                ),
              ),

              // Recommended list — rely on the outer CustomScrollView for vertical scrolling
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.only(top: 8, left: 16, right: 16, bottom: 24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Recommended for you', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textColor)),
                          TextButton(
                            onPressed: () {},
                            child: Text('See all', style: TextStyle(color: AppColors.accentBlueColor)),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      SizedBox(
                        height: 180,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          children: [
                            _WorkoutCard(title: 'Full Body Blast', minutes: 30, difficulty: 'Medium', color: AppColors.accentGreenColor),
                            const SizedBox(width: 12),
                            _WorkoutCard(title: 'HIIT Burn', minutes: 20, difficulty: 'Hard', color: AppColors.accentBlueColor),
                            const SizedBox(width: 12),
                            _WorkoutCard(title: 'Yoga Flow', minutes: 15, difficulty: 'Easy', color: AppColors.accentCyanColor),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Today's activities header
                      Text('Today\'s Activities', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textColor)),
                      const SizedBox(height: 12),

                      // Activity tiles
                      _ActivityTile(title: '30 min Cardio', subtitle: 'Completed', color: AppColors.accentGreenColor, completed: true),
                      const SizedBox(height: 8),
                      _ActivityTile(title: '10 min Meditation', subtitle: 'Pending', color: AppColors.accentCyanColor, completed: false),
                      const SizedBox(height: 8),
                      _ActivityTile(title: 'Log Meal', subtitle: 'Add today\'s meals', color: AppColors.accentBlueColor, completed: false),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Small helper widgets used by the new HomeContent design
class _GoalCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final double progress;
  final Color accent;

  const _GoalCard({required this.title, required this.subtitle, required this.progress, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 8),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.ctaGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: accent.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 6))],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(subtitle, style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: LinearProgressIndicator(value: progress, backgroundColor: Colors.white24, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            CircularProgressIndicator(
              value: progress,
              strokeWidth: 6,
              color: accent,
              backgroundColor: Colors.white24,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final double percent;
  final Color color;

  const _StatTile({required this.label, required this.value, required this.percent, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        margin: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.surface.withOpacity(0.9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 44,
              width: 44,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(value: percent, color: color, backgroundColor: AppColors.primary.withOpacity(0.1), strokeWidth: 5),
                  Text(value, style: TextStyle(color: AppColors.textColor, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: AppColors.textColor.withOpacity(0.8), fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _WorkoutCard extends StatelessWidget {
  final String title;
  final int minutes;
  final String difficulty;
  final Color color;

  const _WorkoutCard({required this.title, required this.minutes, required this.difficulty, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: color.withOpacity(0.12), blurRadius: 10, offset: const Offset(0, 6))],
        border: Border.all(color: color.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
            child: Icon(Icons.fitness_center_rounded, color: color),
          ),
          const SizedBox(height: 12),
          Text(title, style: TextStyle(color: AppColors.textColor, fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 6),
          Text('$minutes min • $difficulty', style: TextStyle(color: AppColors.textColor.withOpacity(0.7))),
          const Spacer(),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(backgroundColor: color, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: const Text('Start', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color color;
  final bool completed;

  const _ActivityTile({required this.title, required this.subtitle, required this.color, required this.completed});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.95),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
            child: Icon(completed ? Icons.check_circle : Icons.access_time, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: AppColors.textColor, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(color: AppColors.textColor.withOpacity(0.7), fontSize: 12)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(backgroundColor: completed ? AppColors.accentGreenColor : AppColors.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            child: Text(completed ? 'View' : 'Start', style: TextStyle(color: completed ? AppColors.primary : Colors.white)),
          ),
        ],
      ),
    );
  }
}

// Placeholder pages
class AddContentPage extends StatelessWidget {
  const AddContentPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(gradient: AppColors.backgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Add New', style: TextStyle(color: AppColors.textLight)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: AppColors.textLight,
        ),
        body: Center(
          child: Text(
            'Add New Activity',
            style: TextStyle(
              fontSize: 18,
              color: AppColors.textLight.withOpacity(0.8),
            ),
          ),
        ),
      ),
    );
  }
}

class RewardsPage extends StatelessWidget {
  const RewardsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(gradient: AppColors.backgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Rewards', style: TextStyle(color: AppColors.textLight)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: AppColors.textLight,
        ),
        body: Center(
          child: Text(
            'Rewards & Achievements',
            style: TextStyle(
              fontSize: 18,
              color: AppColors.textLight.withOpacity(0.8),
            ),
          ),
        ),
      ),
    );
  }
}
