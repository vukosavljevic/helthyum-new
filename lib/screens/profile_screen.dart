import 'dart:developer';
import 'dart:ui';
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';
import '../viewmodels/meal_plan_viewmodel.dart';
import 'auth/login_screen.dart';
import 'settings/privacy_screen.dart';
import 'settings/help_support_screen.dart';
import 'settings/about_screen.dart';
import 'settings/update_preferences_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AuthService _authService;
  User? _user;
  late TabController _tabController;
  bool _isLoading = true;
  late final MealPlanViewModel _viewModel;
  
  // State variable for task reset timer
  late Timer _periodicTimer;
  String _timeUntilReset = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _viewModel = MealPlanViewModel();
    _initializeAuthService();
    
    // Listen to changes in the viewmodel
    _viewModel.addListener(_onViewModelChanged);
    
    // Add observer for app lifecycle changes
    WidgetsBinding.instance.addObserver(this);
    
    // Set up timer to check for task reset every 15 minutes
    Timer.periodic(const Duration(minutes: 15), (_) {
      _checkTaskReset();
    });
    
    // Set up timer to update the time display every minute
    _periodicTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _updateTimeUntilReset();
    });
    
    // Update time immediately
    _updateTimeUntilReset();
    
    // Check meal completion status on startup and ensure we have the latest user data
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Make sure ViewModel is initialized with user data
      await _ensureViewModelInitialized();
      await _checkMealCompletionStatusOnStartup();
    });
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    _viewModel.removeListener(_onViewModelChanged);
    _periodicTimer.cancel();
    
    // Remove observer
    WidgetsBinding.instance.removeObserver(this);
    
    super.dispose();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // App came to the foreground, refresh data
      _refreshUserData();
    }
  }

  void _onViewModelChanged() {
    if (mounted && _viewModel.currentUser != null) {
      // Log the current values for debugging
      print("ProfileScreen: ViewModel changed - Level: ${_viewModel.currentUser?.level}, XP: ${_viewModel.currentUser?.xp}");
      
      setState(() {
        _user = _viewModel.currentUser;
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh user data when the screen becomes visible
    _refreshUserData();
  }

  Future<void> _refreshUserData() async {
    if (_viewModel.currentUser != null) {
      print("ProfileScreen: Using viewModel.currentUser - MealsEaten: ${_viewModel.currentUser?.mealsEaten}");
      
      // Check if we need to explicitly get a fresh user profile
      if (_viewModel.currentUser?.mealsEaten == null || _viewModel.currentUser?.mealsEaten == 0) {
        print("ProfileScreen: Missing or zero mealsEaten, fetching fresh data from API");
        await _loadUserData();
      } else {
        setState(() {
          _user = _viewModel.currentUser;
        });
        
        // Check meal plan completion status after refreshing user data
        if (_user != null && !(_user!.dailyMealCompleted)) {
          await _checkMealCompletionStatusOnStartup();
        }
      }
    } else {
      print("ProfileScreen: No viewModel.currentUser, loading fresh data");
      await _loadUserData();
    }
  }

  Future<void> _initializeAuthService() async {
    final prefs = await SharedPreferences.getInstance();
    _authService = AuthService(prefs);
    
    // Initialize the ViewModel with the AuthService
    await _viewModel.initialize(_authService);
    
    // Load the user data
    await _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      print("ProfileScreen: Starting loadUserData method");
      setState(() {
        _isLoading = true;
      });
      
      // Get user data from the auth service
      print("ProfileScreen: Fetching user profile from API");
      final user = await _authService.getUserProfile();
      
      if (user != null) {
        print("ProfileScreen: Loaded user from API - MealsEaten: ${user.mealsEaten}, Level: ${user.level}, XP: ${user.xp}");
        
        setState(() {
          _user = user;
          // Update the view model with the latest user data
          if (_viewModel.currentUser != null) {
            // Only update if the level or XP is different
            if (_viewModel.currentUser!.level != user.level || 
                _viewModel.currentUser!.xp != user.xp ||
                _viewModel.currentUser!.mealsEaten != user.mealsEaten) {
              print("ProfileScreen: Updating view model with server data - Level: ${user.level}, XP: ${user.xp}, MealsEaten: ${user.mealsEaten}");
              // This will trigger the view model to update and notify listeners
              _viewModel.updateUserFromServer(user);
            } else {
              print("ProfileScreen: No need to update viewModel, data is the same");
            }
          } else {
            // If viewModel doesn't have a currentUser, initialize it
            print("ProfileScreen: Setting viewModel.currentUser for the first time");
            _viewModel.updateUserFromServer(user);
          }
        });
      } else {
        print("ProfileScreen: Failed to load user data from API");
      }
    } catch (e) {
      print('Error loading user data: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        print("ProfileScreen: Finished loadUserData method, isLoading set to false");
      }
    }
  }

  String daysPassed(String? dateString) {
    if (dateString == null || dateString.isEmpty) {
      return " d"; // Return default value if date is null or empty
    }

    try {
      DateTime createdAt = DateTime.parse(dateString);
      DateTime today = DateTime.now();
      int differenceInDays = today.difference(createdAt).inDays + 1;
      return "$differenceInDays d";
    } catch (e) {
      print('Error parsing date: $e');
      return "0 d"; // Return default value if date parsing fails
    }
  }

  @override
  Widget build(BuildContext context) {
    // Force refresh when user is null to ensure we have data
    if (_user == null) {
      // Using a microtask to avoid triggering setState during build
      Future.microtask(() async {
        // First check if ViewModel has the user data
        await _ensureViewModelInitialized();
        
        // If ViewModel has user data, use it
        if (_viewModel.currentUser != null) {
          print("ProfileScreen: Using user data from ViewModel in build");
          setState(() {
            _user = _viewModel.currentUser;
            _isLoading = false;
          });
        } else {
          // Otherwise load user data from API
          print("ProfileScreen: Loading user data from API in build");
          await _loadUserData();
        }
        
        // Check meal completion status
        if (_user != null && !(_user!.dailyMealCompleted)) {
          await _checkMealCompletionStatusOnStartup();
        }
      });
    }
    
    // Show loading indicator while we wait for data
    if (_isLoading || _user == null) {
      return Scaffold(
        backgroundColor: Color(0xFFFFFFFF),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: const Color(0xFF3B82F6),
              ),
              SizedBox(height: 16),
              Text(
                'Loading profile data...',
                style: TextStyle(
                  color: const Color(0xFF111418),
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    return Scaffold(
      backgroundColor: Color(0xFFFFFFFF),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 90,
                          height: 90,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFFAFAFA),
                            border: Border.all(
                              color: const Color(0xFF3B82F6).withOpacity(0.2),
                              width: 2,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(45),
                            child: Image.network(
                              (_user?.image != null && _user!.image!.isNotEmpty)
                                  ? _user!.image!
                                  : 'https://randomuser.me/api/portraits/men/32.jpg',
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) {
                                if (progress == null) return child;
                                return const Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Color(0xFF9AA0A6),
                                    ),
                                  ),
                                );
                              },
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(
                                  Icons.person,
                                  size: 40,
                                  color: Color(0xFF5F6470),
                                );
                              },
                            ),
                          ),
                        ),

                      ],
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _user?.username ?? 'Loading...',
                                style: const TextStyle(
                                  color: const Color(0xFF111418),
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  _showSettingsModal(context);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3F4F6),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.settings,
                                    color: const Color(0xCC111418),
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '@${_user?.username?.toLowerCase() ?? 'user'}',
                            style: TextStyle(
                              color: const Color(0xFF6B7079),
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today,
                                size: 14,
                                color: const Color(0xFF9AA0A6),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Joined ${_user?.createdAt != null ? _formatJoinDate(_user!.createdAt!) : 'recently'}',
                                style: TextStyle(
                                  color: const Color(0xFF9AA0A6),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Level System
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: GestureDetector(
                  onTap: () => _showLevelDetailsModal(context),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFA),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFF8B5CF6).withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                _buildLevelBadge(_user?.level ?? 1), // Use user's level
                                const SizedBox(width: 16),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Level ${_user?.level ?? 1}',
                                      style: const TextStyle(
                                        color: const Color(0xFF111418),
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      _getLevelTitle(_user?.level ?? 1),
                                      style: TextStyle(
                                        color: const Color(0xFF8B5CF6),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF8B5CF6).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.star,
                                    color: const Color(0xFF8B5CF6),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${(_user?.xp ?? 0)} XP',
                                    style: TextStyle(
                                      color: const Color(0xFF111418),
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${(_user?.xp ?? 0) % 500} / 500 XP',
                                  style: TextStyle(
                                    color: const Color(0xFF5F6470),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  '${500 - ((_user?.xp ?? 0) % 500)} XP to Level ${(_user?.level ?? 1) + 1}',
                                  style: TextStyle(
                                    color: const Color(0xFF8B5CF6),
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Stack(
                              children: [
                                Container(
                                  height: 8,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEDE9FE),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                Container(
                                  height: 8,
                                  width: MediaQuery.of(context).size.width * 0.8 * _getXpProgress(),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF8B5CF6),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Stats Section
              /*
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFA),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFF3F4F6),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildStatColumn(
                            _hasCourses ? _courses.toString() : '0', 
                            'Courses', 
                            Colors.green,
                            isEmpty: !_hasCourses
                          ),
                          _buildDivider(),
                          _buildStatColumn(
                            _hasFollowing ? _following.toString() : '0', 
                            'Following', 
                            Colors.blue,
                            isEmpty: !_hasFollowing
                          ),
                          _buildDivider(),
                          _buildStatColumn(
                            _hasFollowers ? _formatNumber(_followers) : '0', 
                            'Followers', 
                            Colors.purple,
                            isEmpty: !_hasFollowers
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),*/


              // Enhanced Stats Cards
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Progress',
                      style: TextStyle(
                        color: const Color(0xFF111418),
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    /*_buildEnhancedStatCard(
                      title: 'Meals eatean',
                      value: "${_user?.currentStreak.toString() ?? '0'}",
                      subtitle: 'days in a row',
                      icon: Icons.local_fire_department,
                      color: Colors.orange,
                      progress: (_user?.currentStreak ?? 0) / 30, // Assuming 30 days is max
                    ),*/
                    _buildEnhancedStatCard(
                      title: 'Meals Eaten',
                      value: "${_user?.mealsEaten ?? 0}",
                      subtitle: 'total meals',
                      icon: Icons.restaurant,
                      color: Colors.deepOrange,
                      progress: min(1.0, (_user?.mealsEaten ?? 0) / 100), // Assuming 100 meals is a milestone
                    ),
                    const SizedBox(height: 16),
                    _buildEnhancedStatCard(
                      title: 'Account Age',
                      value: daysPassed(_user?.createdAt.toString()).split(' ')[0],
                      subtitle: 'days with us',
                      icon: Icons.calendar_today,
                      color: Colors.green,
                      progress: min(1.0, (int.tryParse(daysPassed(_user?.createdAt.toString()).split(' ')[0]) ?? 0) / 365),
                    ),
                    const SizedBox(height: 16),
                    _buildEnhancedStatCard(
                      title: 'Membership',
                      value: _user?.isPremium ?? false ? 'Premium' : 'Free',
                      subtitle: _user?.isPremium ?? false ? '' : '',
                      icon: Icons.workspace_premium,
                      color: _user?.isPremium ?? false ? Colors.amber : Colors.blue,
                      progress: _user?.isPremium ?? false ? 1.0 : 0.3,
                    ),

                  ],
                ),
              ),
              
              const SizedBox(height: 32),
              
              // Overview Section
/*
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick Access',
                      style: TextStyle(
                        color: const Color(0xFF111418),
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildOverviewItem(Icons.home, Colors.amber, 'Home'),
                        _buildOverviewItem(Icons.emoji_events, Colors.orange, 'Achievements'),
                        _buildOverviewItem(Icons.fitness_center, Colors.blue, 'Workouts'),
                        _buildOverviewItem(Icons.shield, Colors.green, 'Health'),
                        _buildOverviewItem(Icons.person, Colors.purple, 'Account'),
                      ],
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 32),*/
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildEnhancedStatCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required double progress,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF3F4F6),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  icon,
                  color: color,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: const Color(0xFF5F6470),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        color: const Color(0xFF111418),
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: const Color(0xFF6B7079),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildOverviewItem(IconData icon, Color color, String label) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: color.withOpacity(0.3),
            ),
          ),
          child: Icon(
            icon,
            color: color,
            size: 24,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF5F6470),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
  
  String _formatNumber(int number) {
    if (number >= 1000) {
      double result = number / 1000;
      return '${result.toStringAsFixed(result.truncateToDouble() == result ? 0 : 1)}k';
    }
    return number.toString();
  }
  
  String _formatJoinDate(DateTime date) {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    
    return '${months[date.month - 1]} ${date.year}';
  }
  
  double min(double a, double b) {
    return a < b ? a : b;
  }
  
  void _showSettingsModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Color(0xFFF3F4F6),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFC9CDD3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              /*_buildSettingsItem('Notifications', Icons.notifications_outlined, () {
                Navigator.pop(context);
              }),*/
              _buildSettingsItem('Privacy', Icons.lock_outline, () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const PrivacyScreen()),
                );
              }),
              _buildSettingsItem('Help & Support', Icons.help_outline, () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const HelpSupportScreen()),
                );
              }),
              _buildSettingsItem('Update prefrences', Icons.settings_outlined, () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const UpdatePreferencesScreen()),
                );
              }),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: TextButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    final storageService = StorageService();
                    await storageService.clearAllData();
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                    );
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.red.withOpacity(0.8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Log Out',
                    style: TextStyle(
                      color: const Color(0xFF111418),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSettingsItem(String title, IconData icon, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFAFAFA),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: const Color(0xFF5F6470),
                size: 24,
              ),
              const SizedBox(width: 16),
              Text(
                title,
                style: const TextStyle(
                  color: const Color(0xFF111418),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.arrow_forward_ios,
                color: const Color(0xFF5F6470),
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNutrientIndicator(String label, double progress, Color color) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withOpacity(0.1),
              ),
            ),
            SizedBox(
              width: 50,
              height: 50,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 6,
                backgroundColor: const Color(0xFFF3F4F6),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            Text(
              '${(progress * 100).toInt()}%',
              style: const TextStyle(
                color: const Color(0xFF111418),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF5F6470),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
  

  
  Widget _buildMacroCard(String title, String percentage, Color color) {
    return Container(
      width: 100,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            percentage,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              color: const Color(0xCC111418),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelBadge(int level) {
    return SizedBox(
      width: 60,
      height: 60,
      child: CustomPaint(
        painter: _HexagonPainter(
          fillColor: const Color(0xFFEDE9FE),
          borderColor: const Color(0xFF8B5CF6).withOpacity(0.3),
        ),
        child: Center(
          child: Text(
            '$level',
            style: const TextStyle(
              color: Color(0xFF8B5CF6),
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildRewardItem(String title, String description, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: const Color(0xFF5F6470),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.lock,
            color: color,
            size: 20,
          ),
        ],
      ),
    );
  }
  
  void _showLevelDetailsModal(BuildContext context) {
    // Calculate correct XP and level values
    int xp = (_user?.xp ?? 0) % 500;
    int level = _user?.level ?? 1;
    int xpToNextLevel = 500 - xp;
    
    // Log the values for debugging
    print("Level Details Modal - Level: $level, XP: $xp, XP to Next Level: $xpToNextLevel");
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Color(0xFFF3F4F6),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          height: MediaQuery.of(context).size.height * 0.8,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC9CDD3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Level Progress',
                    style: TextStyle(
                      color: const Color(0xFF111418),
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8B5CF6).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.star,
                          color: const Color(0xFF8B5CF6),
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$xp XP',
                          style: TextStyle(
                            color: const Color(0xFF111418),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Earn XP by completing daily tasks and challenges',
                style: TextStyle(
                  color: const Color(0xFF5F6470),
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 32),
              
              // Current Level
              Row(
                children: [
                  _buildLevelBadge(level),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Current Level',
                        style: TextStyle(
                          color: const Color(0xFF111418),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            'Level $level - ',
                            style: const TextStyle(
                              color: const Color(0xFF111418),
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _getLevelTitle(level),
                            style: TextStyle(
                              color: const Color(0xFF8B5CF6),
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              
              const SizedBox(height: 24),
              
              // Progress to next level
              Text(
                'Progress to Level ${level + 1}',
                style: TextStyle(
                  color: const Color(0xDD111418),
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Stack(
                children: [
                  Container(
                    height: 12,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE9FE),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  Container(
                    height: 12,
                    width: MediaQuery.of(context).size.width * 0.88 * (xp / 500),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8B5CF6),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$xp / 500 XP',
                    style: TextStyle(
                      color: const Color(0xFF5F6470),
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    '$xpToNextLevel XP to Level ${level + 1}',
                    style: TextStyle(
                      color: const Color(0xFF5F6470),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 32),
              
              // Daily Tasks Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Daily Tasks',
                    style: TextStyle(
                      color: const Color(0xDD111418),
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Refreshes in $_timeUntilReset',
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Daily Tasks List
              Expanded(
                child: ListView(
                  children: [
                    _buildXpActivityItem(
                      'Log in daily', 
                      '20 XP', 
                      true,
                      onTap: _user?.dailyLoginCompleted ?? false ? null : () => _completeTask('login')
                    ),
                    _buildXpActivityItem(
                      'Complete daily meal plan', 
                      '50 XP', 
                      _user?.dailyMealCompleted ?? false,
                      onTap: _user?.dailyMealCompleted ?? false ? null : () => _checkAndCompleteMealPlan()
                    ),

                    
                    const SizedBox(height: 24),
                    
                    // Weekly Challenges Section
                    Text(
                      'All Time Challenges',
                      style: TextStyle(
                        color: const Color(0xDD111418),
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildXpActivityItem(
                      'Maintain a 14-day streak',
                      '200 XP',
                        _user!.currentStreak! >= 14 ? true : false,
                      onTap: () {},
                      isDisabled: (_user?.currentStreak ?? 0) < 14
                    ),
                    _buildXpActivityItem('Share progress on social', '50 XP', false, isDisabled: true),
                    
                    const SizedBox(height: 24),
                    
                    // Level Rewards Section/*
                    /*Text(
                      'Level ${(_user?.level ?? 1) + 1} Rewards',
                      style: TextStyle(
                        color: const Color(0xDD111418),
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildRewardItem(
                      'New Recipe Collections',
                      'Unlock premium recipes',
                      Icons.restaurant_menu,
                      Colors.orange,
                    ),
                    const SizedBox(height: 12),
                    _buildRewardItem(
                      'Advanced Analytics',
                      'Detailed nutrition insights',
                      Icons.analytics,
                      Colors.blue,
                    ),*/
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildXpActivityItem(String activity, String xp, bool completed, {VoidCallback? onTap, bool isDisabled = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: (){},
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: completed 
                ? const Color(0xFF8B5CF6).withOpacity(0.1) 
                : const Color(0xFFFAFAFA),
            borderRadius: BorderRadius.circular(12),
            border: completed
                ? Border.all(color: const Color(0xFF8B5CF6).withOpacity(0.3))
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: completed 
                          ? const Color(0xFF8B5CF6) 
                          : isDisabled 
                              ? Colors.grey.withOpacity(0.3)
                              : const Color(0xFFF3F4F6),
                    ),
                    child: Center(
                      child: Icon(
                        completed ? Icons.check : Icons.add,
                        color: completed ? Colors.white : const Color(0xFF5F6470),
                        size: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    activity,
                    style: TextStyle(
                      color: isDisabled ? const Color(0xFF9AA0A6) : const Color(0xFF111418),
                      fontSize: 16,
                      fontWeight: completed ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: completed 
                      ? const Color(0xFF8B5CF6).withOpacity(0.2) 
                      : isDisabled
                          ? Colors.grey.withOpacity(0.2)
                          : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  xp,
                  style: TextStyle(
                    color: completed
                        ? const Color(0xFF8B5CF6)
                        : isDisabled
                            ? const Color(0xFF9AA0A6)
                            : const Color(0xFF111418),
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Method to handle task completion
  Future<void> _completeTask(String taskType) async {
    try {
      if (_user == null) return;
      
      setState(() {
        _isLoading = true;
      });
      
      final authService = AuthService(await SharedPreferences.getInstance());
      
      // Determine which task to complete
      Map<String, dynamic> taskData = {};
      
      if (taskType == 'login') {
        taskData = {'dailyLoginCompleted': true};
      } else if (taskType == 'meal') {
        taskData = {'dailyMealCompleted': true};
      } else if (taskType == 'streak') {
        taskData = {'checkStreakChallenge': true};
      }
      
      // Call the appropriate API endpoint
      String endpoint = taskType == 'streak' ? '/me/weeklyChallenge' : '/me/dailyTasks';
      final response = await authService.updateUserTasks(endpoint, taskData);
      
      if (response != null && response['success'] == true) {
        // Update user data in viewmodel to ensure UI consistency
        if (taskType == 'login') {
          _viewModel.updateUserTaskStatus(dailyLoginCompleted: true);
        } else if (taskType == 'meal') {
          _viewModel.updateUserTaskStatus(dailyMealCompleted: true);
        } else if (taskType == 'streak') {
          _viewModel.updateUserTaskStatus(weeklyStreakChallenge: true);
        }
        
        // Refresh user data
        await _loadUserData();
        
        // Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Task completed! You earned ${taskType == 'streak' ? '200' : taskType == 'meal' ? '50' : '20'} XP'),
              backgroundColor: const Color(0xFF8B5CF6),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
      }
    } catch (e) {
      print('Error completing task: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Check if tasks need to be reset
  Future<void> _checkTaskReset() async {
    try {
      if (_user == null) return;
      
      // Get the current date
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      
      // Check if last reset was today
      final lastReset = _user?.dailyTasksLastReset;
      final lastResetDay = lastReset != null 
          ? DateTime(lastReset.year, lastReset.month, lastReset.day)
          : null;
      
      // If there's no last reset or if it wasn't today, request a reset
      if (lastResetDay == null || lastResetDay.isBefore(today)) {
        print('Tasks need to be reset - last reset: ${lastResetDay?.toIso8601String()}, today: ${today.toIso8601String()}');
        
        final authService = AuthService(await SharedPreferences.getInstance());
        final resetSuccess = await authService.resetUserTasks();
        
        if (resetSuccess && mounted) {
          // Refresh user data after reset
          await _loadUserData();
        }
      }
    } catch (e) {
      print('Error checking task reset: $e');
    }
  }

  // Helper method to get level title
  String _getLevelTitle(int level) {
    switch (level) {
      case 1:
        return 'Nutrition Beginner';
      case 2:
        return 'Nutrition Enthusiast';
      case 3:
        return 'Nutrition Apprentice';
      case 4:
        return 'Nutrition Student';
      case 5:
        return 'Nutrition Graduate';
      case 6:
        return 'Nutrition Specialist';
      case 7:
        return 'Nutrition Expert';
      case 8:
        return 'Nutrition Master';
      case 9:
        return 'Nutrition Guru';
      case 10:
        return 'Nutrition Legend';
      default:
        if (level > 10) return 'Nutrition Legend';
        return 'Nutrition Beginner';
    }
  }
  
  // Helper method to get XP required for next level
  int _getXpForNextLevel(int currentLevel) {
    return 500; // Fixed 500 XP per level
  }
  
  // Helper method to calculate XP progress percentage
  double _getXpProgress() {
    final currentXp = _user?.xp ?? 0;
    final xpForNextLevel = 500; // Fixed 500 XP per level
    
    // Calculate XP progress (0-500 scale)
    // Use modulo to handle XP values over 500
    final double xpProgress = (currentXp % 500) / 500.0;
    
    // Ensure the progress is between 0 and 1
    return xpProgress.clamp(0.0, 1.0);
  }

  // Update the time until reset display
  void _updateTimeUntilReset() {
    if (!mounted) return;
    
    // Calculate time until midnight
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final timeUntilMidnight = tomorrow.difference(now);
    
    // Format the time
    final hours = timeUntilMidnight.inHours;
    final minutes = timeUntilMidnight.inMinutes % 60;
    
    setState(() {
      _timeUntilReset = '${hours}h ${minutes}m';
    });
  }

  Future<void> _checkMealCompletionStatusOnStartup() async {
    try {
      // Only proceed if the user hasn't already completed the daily meal task
      if (_user?.dailyMealCompleted == true) {
        return;
      }
      
      // Check if at least one meal is completed in the meal plan
      bool atLeastOneMealCompleted = false;
      final mealItems = _viewModel.mealItems;
      
      mealItems.forEach((mealType, items) {
        for (var item in items) {
          if (item.isCompleted) {
            atLeastOneMealCompleted = true;
            break;
          }
        }
      });
      
      // If at least one meal is completed, silently mark the daily meal plan task as completed
      if (atLeastOneMealCompleted) {
        print('At least one meal completed on startup, marking daily meal task as completed');
        // Use the viewmodel to update the task status directly to match how login is handled
        _viewModel.updateUserTaskStatus(dailyMealCompleted: true);
        
        // Call the API to update the user's tasks
        final authService = AuthService(await SharedPreferences.getInstance());
        await authService.updateUserTasks('/me/dailyTasks', {'dailyMealCompleted': true});
        
        // Refresh user data
        await _loadUserData();
      }
    } catch (e) {
      print('Error checking meal completion status on startup: $e');
    }
  }

  // Method to manually check meal plan completion
  Future<void> _checkAndCompleteMealPlan() async {
    // Skip if already completed
    if (_user?.dailyMealCompleted == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('You have already completed this task today!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    
    // If the mealItems is empty or not loaded, inform the user they need to go to meal plan screen
    if (_viewModel.mealItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please go to the Meal Plan screen first to view and complete your meals'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    
    // Show loading indicator
    setState(() {
      _isLoading = true;
    });
    
    try {
      // Check if at least one meal is completed
      bool atLeastOneMealCompleted = false;
      final mealItems = _viewModel.mealItems;
      
      mealItems.forEach((mealType, items) {
        for (var item in items) {
          if (item.isCompleted) {
            atLeastOneMealCompleted = true;
            break;
          }
        }
      });
      
      if (atLeastOneMealCompleted) {
        // Complete the task using the same method as the automatic check
        // Update the viewmodel directly
        _viewModel.updateUserTaskStatus(dailyMealCompleted: true);
        
        // Call the API to update the user's tasks
        final authService = AuthService(await SharedPreferences.getInstance());
        final response = await authService.updateUserTasks('/me/dailyTasks', {'dailyMealCompleted': true});
        
        if (response != null && response['success'] == true) {
          // Refresh user data to get updated XP
          await _loadUserData();
          
          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Daily meal plan task completed! You earned 50 XP'),
              backgroundColor: const Color(0xFF8B5CF6),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else {
        // Inform the user they need to complete at least one meal
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('You need to complete at least one meal first! Go to the Meal Plan tab to mark meals as completed.'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      print('Error manually checking meal plan completion: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('An error occurred while checking your meal completion'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Make sure the ViewModel is properly initialized with user data
  Future<void> _ensureViewModelInitialized() async {
    if (_viewModel.currentUser == null) {
      print("ProfileScreen: ViewModel not initialized with user data, initializing now");
      final prefs = await SharedPreferences.getInstance();
      final authService = AuthService(prefs);
      await _viewModel.initialize(authService);
      
      // If we still don't have user data, try to get it directly
      if (_viewModel.currentUser == null) {
        print("ProfileScreen: Still no user data in ViewModel, fetching user profile directly");
        await _viewModel.getUserProfile();
      }
    }
  }

}

class _HexagonPainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;

  _HexagonPainter({required this.fillColor, required this.borderColor});

  Path _hexPath(Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    path.moveTo(w * 0.5, 0);
    path.lineTo(w, h * 0.25);
    path.lineTo(w, h * 0.75);
    path.lineTo(w * 0.5, h);
    path.lineTo(0, h * 0.75);
    path.lineTo(0, h * 0.25);
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _hexPath(size);
    final fillPaint = Paint()..color = fillColor..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _HexagonPainter old) =>
      old.fillColor != fillColor || old.borderColor != borderColor;
}
