import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import '../models/user.dart';
import '../services/storage_service.dart';
import 'package:flutter/material.dart';

class MealItem {
  final String id;
  final String name;
  final String serving;
  final int calories;
  final double carbs;
  final double protein;
  final double fat;
  final double cost;
  final String? imageUrl;
  final List<Map<String, dynamic>> ingredients;
  final String instructions;
  bool isCompleted;

  MealItem({
    required this.id,
    required this.name,
    required this.serving,
    required this.calories,
    required this.carbs,
    required this.protein,
    required this.fat,
    this.cost = 0.0,
    this.imageUrl,
    this.ingredients = const [],
    this.instructions = '',
    this.isCompleted = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'serving': serving,
    'calories': calories,
    'carbs': carbs,
    'protein': protein,
    'fat': fat,
    'cost': cost,
    'imageUrl': imageUrl,
    'ingredients': ingredients,
    'instructions': instructions,
    'isCompleted': isCompleted,
  };

  factory MealItem.fromJson(Map<String, dynamic> json) => MealItem(
    id: json['id'],
    name: json['name'],
    serving: json['serving'],
    calories: json['calories'],
    carbs: json['carbs'],
    protein: json['protein'],
    fat: json['fat'],
    cost: json['cost']?.toDouble() ?? 0.0,
    imageUrl: json['imageUrl'],
    ingredients: json['ingredients'] != null 
        ? List<Map<String, dynamic>>.from(json['ingredients'])
        : [],
    instructions: json['instructions'] ?? '',
    isCompleted: json['isCompleted'] ?? false,
  );
}

class MealPlanViewModel extends ChangeNotifier {
  static MealPlanViewModel? _instance;
  bool _isInitialized = false;
  bool _isLoading = true;
  User? _currentUser;
  late AuthService _authService;
  final StorageService _storageService = StorageService();

  // Meal data
  final Map<String, List<MealItem>> _mealItems = {};
  Map<String, bool> _completedMeals = {};
  Map<String, bool> _expandedMeals = {
    'Breakfast': true,
    'Lunch': false,
    'Dinner': false,
  };
  
  // Track meals that have already awarded XP

  // Date-related data
  DateTime _selectedDate = DateTime.now();
  List<DateTime> _weekDates = [];
  bool _showFutureMealPlanMessage = false;
  bool _showPremiumExpiredMessage = false;
  
  // User-related data
  bool _isPremium = false;
  DateTime _firstLoginDate = DateTime.now();
  DateTime? _premiumExpirationDate;
  int _userXP = 0;
  final int _xpPerMeal = 50;
  
  // Nutrition data
  int _totalCalories = 0;
  int _consumedCalories = 0;
  double _totalCarbs = 0;
  double _consumedCarbs = 0;
  double _totalProtein = 0;
  double _consumedProtein = 0;
  double _totalFat = 0;
  double _consumedFat = 0;
  int currentXp = 0;
  
  // Exercise-related data
  int _exerciseCaloriesBurned = 0;
  
  // ValueNotifiers for UI updates
  final _caloriesLeftController = ValueNotifier<double>(0);
  final _carbsController = ValueNotifier<double>(0);
  final _proteinController = ValueNotifier<double>(0);
  final _fatController = ValueNotifier<double>(0);
  final _isRefreshing = ValueNotifier<bool>(false);
  final _todayNotifier = ValueNotifier<DateTime>(DateTime.now());

  // Getters
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  User? get currentUser => _currentUser;
  Map<String, List<MealItem>> get mealItems => _mealItems;
  Map<String, bool> get completedMeals => _completedMeals;
  Map<String, bool> get expandedMeals => _expandedMeals;
  DateTime get selectedDate => _selectedDate;
  List<DateTime> get weekDates => _weekDates;
  bool get isPremium => _isPremium;
  DateTime get firstLoginDate => _firstLoginDate;
  DateTime? get premiumExpirationDate => _premiumExpirationDate;
  int get userXP => _userXP;
  int get xpPerMeal => _xpPerMeal;
  int get totalCalories => _totalCalories;
  int get consumedCalories => _consumedCalories;
  int get exerciseCaloriesBurned => _exerciseCaloriesBurned;
  int get remainingCalories => _totalCalories - _consumedCalories + _exerciseCaloriesBurned;
  double get totalCarbs => _totalCarbs;
  double get consumedCarbs => _consumedCarbs;
  double get remainingCarbs => _totalCarbs - _consumedCarbs;
  double get totalProtein => _totalProtein;
  double get consumedProtein => _consumedProtein;
  double get remainingProtein => _totalProtein - _consumedProtein;
  double get totalFat => _totalFat;
  double get consumedFat => _consumedFat;
  double get remainingFat => _totalFat - _consumedFat;

  double get consumedBudget {
    double total = 0.0;
    _mealItems.forEach((_, items) {
      for (final item in items) {
        if (item.isCompleted) total += item.cost;
      }
    });
    return total;
  }

  double get totalPlannedBudget {
    double total = 0.0;
    _mealItems.forEach((_, items) {
      for (final item in items) {
        total += item.cost;
      }
    });
    return total;
  }
  ValueNotifier<double> get caloriesLeftController => _caloriesLeftController;
  ValueNotifier<bool> get isRefreshing => _isRefreshing;
  ValueNotifier<DateTime> get todayNotifier => _todayNotifier;
  AuthService get authService => _authService;
  bool get showFutureMealPlanMessage => _showFutureMealPlanMessage;
  bool get showPremiumExpiredMessage => _showPremiumExpiredMessage;

  bool get allMealsCompleted {
    bool completed = true;
    _mealItems.forEach((_, meals) {
      for (var meal in meals) {
        if (!meal.isCompleted) completed = false;
      }
    });
    return completed;
  }

  // Check if a specific meal is completed
  bool isMealCompleted(String mealType) {
    final meals = _mealItems[mealType] ?? [];
    return meals.isNotEmpty && meals.every((meal) => meal.isCompleted);
  }

  // Singleton factory
  factory MealPlanViewModel() {
    _instance ??= MealPlanViewModel._internal();
    return _instance!;
  }

  // Method to reset the singleton instance
  static void resetInstance() {
    if (_instance != null) {
      _instance!.reset();
      // Create a completely new instance to avoid any initialization issues
      _instance = null;
    }
  }

  MealPlanViewModel._internal() {
    _loadSavedData();
  }

  ValueNotifier<double> getNutritionNotifier(String type) {
    switch (type) {
      case 'CARBS':
        return _carbsController;
      case 'PROTEIN':
        return _proteinController;
      case 'FAT':
        return _fatController;
      default:
        return ValueNotifier(0);
    }
  }

  @override
  void dispose() {
    _carbsController.dispose();
    _proteinController.dispose();
    _fatController.dispose();
    _caloriesLeftController.dispose();
    _isRefreshing.dispose();
    _todayNotifier.dispose();
    super.dispose();
  }

  Future<void> _loadSavedData() async {
    final savedNutrition = await _storageService.loadNutritionData();
    if (savedNutrition != null) {
      _totalCalories = savedNutrition['totalCalories'] ?? 0;
      _consumedCalories = savedNutrition['consumedCalories'] ?? 0;
      _totalCarbs = savedNutrition['totalCarbs'] ?? 0;
      _consumedCarbs = savedNutrition['consumedCarbs'] ?? 0;
      _totalProtein = savedNutrition['totalProtein'] ?? 0;
      _consumedProtein = savedNutrition['consumedProtein'] ?? 0;
      _totalFat = savedNutrition['totalFat'] ?? 0;
      _consumedFat = savedNutrition['consumedFat'] ?? 0;
      _exerciseCaloriesBurned = savedNutrition['exerciseCaloriesBurned'] ?? 0;
      _caloriesLeftController.value = _totalCalories - _consumedCalories + _exerciseCaloriesBurned.toDouble();
      notifyListeners();
    }

    final savedMeals = await _storageService.loadCompletedMeals();
    if (savedMeals != null) {
      _completedMeals = Map<String, bool>.from(savedMeals);
      notifyListeners();
    }
    
  }

  Future<void> _saveNutritionData() async {
    final nutritionData = {
      'totalCalories': _totalCalories,
      'consumedCalories': _consumedCalories,
      'totalCarbs': _totalCarbs,
      'consumedCarbs': _consumedCarbs,
      'totalProtein': _totalProtein,
      'consumedProtein': _consumedProtein,
      'totalFat': _totalFat,
      'consumedFat': _consumedFat,
      'exerciseCaloriesBurned': _exerciseCaloriesBurned,
    };
    await _storageService.saveNutritionData(nutritionData);
  }

  Future<void> _saveCompletedMeals() async {
    await _storageService.saveCompletedMeals(_completedMeals);
  }

  /// Updates user XP when a meal is completed or uncompleted
  Future<void> updateUserXP(int xpAmount, [BuildContext? context]) async {
    try {
      if (_currentUser != null) {
        final oldLevel = _currentUser!.level ?? 1;
        final oldXP = _currentUser!.xp ?? 0;
        
        int newXP = oldXP + xpAmount;
        int newLevel = oldLevel;
        bool leveledUp = false;
        
        if (newXP >= 500) {
          newLevel = oldLevel + 1;
          newXP = newXP - 500;
          leveledUp = true;
        }
        
        print("XP Update: Old XP: $oldXP, Added: $xpAmount, New XP: $newXP, Old Level: $oldLevel, New Level: $newLevel");
        
        // Create updated user with new XP and level
        final updatedUser = User(
          id: _currentUser!.id,
          username: _currentUser!.username,
          email: _currentUser!.email,
          isPremium: _currentUser!.isPremium,
          createdAt: _currentUser!.createdAt,
          lastLogin: _currentUser!.lastLogin,
          age: _currentUser!.age,
          height: _currentUser!.height,
          weight: _currentUser!.weight,
          settings: _currentUser!.settings,
          image: _currentUser!.image,
          currentStreak: _currentUser!.currentStreak,
          xp: newXP,
          level: newLevel,
          meals: _currentUser!.meals,
          dailyLoginCompleted: _currentUser!.dailyLoginCompleted,
          premiumExpirationDate: _currentUser!.premiumExpirationDate,
          dailyMealCompleted: _currentUser!.dailyMealCompleted,
          weeklyStreakChallenge: _currentUser!.weeklyStreakChallenge,
          dailyTasksLastReset: _currentUser!.dailyTasksLastReset,
          weeklyTasksLastReset: _currentUser!.weeklyTasksLastReset,
        );
        
        // Update current user locally
        _currentUser = updatedUser;
        _userXP = newXP;
        
        // Save to local storage
        await _authService.saveUserDataLocally(updatedUser);
        
        // Update in database
        try {
          // Use updateUserXPAndLevel to explicitly send the leveledUp flag
          await _authService.updateUserXPAndLevel(xpAmount, leveledUp);
          print("XP updated in database - New XP: $newXP, New Level: $newLevel");
        } catch (e) {
          print('Error updating XP in database: $e');
        }
        
        if (leveledUp && context != null) {
          showLevelUpMessage(context, newLevel);
        }
        
        // Notify listeners of the change
        notifyListeners();
      }
    } catch (e) {
      print('Error updating user XP: $e');
    }
  }

  Future<void> toggleMealCompletion(String mealId, bool isCompleted, [BuildContext? context, bool showSnackbar = true]) async {
    bool found = false;
    String? mealType;
    
    // First update UI immediately for responsiveness
    for (var type in _mealItems.keys) {
      for (var item in _mealItems[type]!) {
        if (item.id == mealId) {
          // If the meal is already completed, don't allow uncompleting it
          if (item.isCompleted && !isCompleted) {
            print('Cannot uncomplete a completed meal with ID $mealId');
            return;
          }
          
          item.isCompleted = isCompleted;
          found = true;
          mealType = type.toLowerCase();
          break;
        }
      }
      if (found) break;
    }
    
    if (!found) {
      print('Meal with ID $mealId not found');
      return;
    }
    
    _completedMeals[mealId] = isCompleted;
    _saveCompletedMeals();
    updateNutrition();
    
    // Award XP if the meal is being completed
    if (isCompleted) {
      // Update local XP counter for immediate UI feedback
      _userXP += _xpPerMeal;
      
      // Update user XP in the model and database
      await updateUserXP(_xpPerMeal, context);
      
      // Increment meals eaten counter
      try {
        print('Marking meal as completed, incrementing meals eaten counter');
        
        // Use the new API endpoint that handles the increment on the server side
        await _authService.incrementMealsEaten();
        
        // The incrementMealsEaten method now updates the user data in local storage
        // Refresh the current user from local storage
        final currentUser = await _authService.getCurrentUser();
        if (currentUser != null) {
          _currentUser = currentUser;
          print('Updated meals eaten count: ${_currentUser!.mealsEaten}');
          
          // Force a refresh of the count from server to ensure accuracy
          final serverCount = await _authService.getMealsEatenCount();
          print('Verified server meals eaten count: $serverCount');
          
          if (serverCount != _currentUser!.mealsEaten) {
            print('Count mismatch! Updating local count to match server: $serverCount');
            _currentUser = User(
              id: _currentUser!.id,
              username: _currentUser!.username,
              email: _currentUser!.email,
              isPremium: _currentUser!.isPremium,
              createdAt: _currentUser!.createdAt,
              lastLogin: _currentUser!.lastLogin,
              age: _currentUser!.age,
              height: _currentUser!.height,
              weight: _currentUser!.weight,
              settings: _currentUser!.settings,
              image: _currentUser!.image,
              currentStreak: _currentUser!.currentStreak,
              mealsEaten: serverCount,
              xp: _currentUser!.xp,
              level: _currentUser!.level,
              meals: _currentUser!.meals,
              dailyLoginCompleted: _currentUser!.dailyLoginCompleted,
              premiumExpirationDate: _currentUser!.premiumExpirationDate,
              dailyMealCompleted: _currentUser!.dailyMealCompleted,
              weeklyStreakChallenge: _currentUser!.weeklyStreakChallenge,
              dailyTasksLastReset: _currentUser!.dailyTasksLastReset,
              weeklyTasksLastReset: _currentUser!.weeklyTasksLastReset,
            );
          }
        }
      } catch (e) {
        print('Error incrementing meals eaten: $e');
      }
      
      // Ensure we notify listeners to update UI
      notifyListeners();
    }
    
    // Update on the backend
    try {
      final response = await _authService.toggleMealCompletion(mealId);
      if (response != null) {
        print('Meal completion updated on server successfully');
      }
    } catch (e) {
      print('Error updating meal completion on server: $e');
    }
    
    // Check if all meals are completed
    if (allMealsCompleted) {
      // Update daily meal task to completed
      await checkAllMealCompletionStatus(context);
      
      // Show celebration message
      if (context != null && showSnackbar) {
        showCelebrationMessage(context);
      }
    } else if (context != null && showSnackbar) {
      // Show regular meal completion message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Meal marked as completed!'),
          backgroundColor: const Color(0xFF3B82F6),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void toggleExpanded(String mealType) {
    _expandedMeals[mealType] = !(_expandedMeals[mealType] ?? false);
    notifyListeners();
  }

  void updateNutrition() {
    int newCalories = 0;
    double newCarbs = 0;
    double newProtein = 0;
    double newFat = 0;

    _mealItems.forEach((mealType, items) {
      for (var item in items) {
        if (item.isCompleted) {
          newCalories += item.calories;
          newCarbs += item.carbs;
          newProtein += item.protein;
          newFat += item.fat;
        }
      }
    });

    _consumedCalories = newCalories;
    _consumedCarbs = newCarbs;
    _consumedProtein = newProtein;
    _consumedFat = newFat;
    
    // Make sure we're using the correct total calories from user settings
    if (_currentUser?.settings?.dailyCalorieGoal != null) {
      _totalCalories = _currentUser!.settings!.dailyCalorieGoal;
    }
    
    _caloriesLeftController.value = _totalCalories - _consumedCalories + _exerciseCaloriesBurned.toDouble();
    _carbsController.value = _consumedCarbs;
    _proteinController.value = _consumedProtein;
    _fatController.value = _consumedFat;
    
    // Debug log for calorie calculations
    _logCalorieCalculations();
    
    _saveNutritionData();
    notifyListeners();
  }

  void calculateTotalPlannedMacros() {
    int totalCals = 0;
    double totalCarbs = 0;
    double totalProtein = 0;
    double totalFat = 0;

    _mealItems.forEach((mealType, items) {
      for (var item in items) {
        totalCals += item.calories;
        totalCarbs += item.carbs;
        totalProtein += item.protein;
        totalFat += item.fat;
      }
    });
    
    // Update the total planned macros
    _totalCalories = _currentUser?.settings?.dailyCalorieGoal ?? totalCals;
    _totalCarbs = totalCarbs;
    _totalProtein = totalProtein;
    _totalFat = totalFat;
    
    // Update the calories left controller
    _caloriesLeftController.value = _totalCalories - _consumedCalories + _exerciseCaloriesBurned.toDouble();
    
    // Debug log for calorie calculations
    _logCalorieCalculations();
    
    notifyListeners();
  }

  /// Debug method to log calorie calculations
  void _logCalorieCalculations() {
    print('===== CALORIE CALCULATIONS =====');
    print('Total Calories Goal: $_totalCalories');
    print('Consumed Calories: $_consumedCalories');
    print('Exercise Calories Burned: $_exerciseCaloriesBurned');
    print('Calories Left: ${_totalCalories - _consumedCalories + _exerciseCaloriesBurned}');
    
    // Log each meal's calories
    _mealItems.forEach((mealType, items) {
      int mealTypeCals = 0;
      for (var item in items) {
        mealTypeCals += item.calories;
        print('  - $mealType - ${item.name}: ${item.calories} calories (Completed: ${item.isCompleted})');
      }
      print('Total $mealType calories: $mealTypeCals');
    });
    
    print('===============================');
  }

  Map<String, double> calculateMealMacros(String mealType) {
    double carbs = 0, protein = 0, fat = 0;
    final items = _mealItems[mealType] ?? [];
    for (var item in items) {
    
      if (item.isCompleted) {
        carbs += item.carbs;
        protein += item.protein;
        fat += item.fat;
      }
    
    }
    return {'carbs': carbs, 'protein': protein, 'fat': fat};
  }

  void onDateSelected(DateTime date, [BuildContext? context]) {
    _selectedDate = date;
    _todayNotifier.value = date;
    
    // If the selected date is one of the last 3 days in our current range,
    // generate more dates to ensure continuous scrolling
    if (_weekDates.isNotEmpty) {
      final lastDate = _weekDates.last;
      final daysUntilEnd = lastDate.difference(date).inDays;
      
      if (daysUntilEnd < 3) {
        // Generate more dates starting from the day after the last current date
        final nextDay = lastDate.add(const Duration(days: 1));
        final additionalDates = List.generate(7, (index) {
          return nextDay.add(Duration(days: index));
        });
        
        _weekDates.addAll(additionalDates);
      }
    }
    
    notifyListeners();
  }

  List<DateTime> generateWeekDates(DateTime currentDate) {
    // Start from today's date instead of user creation date
    final today = DateTime.now();
    final startDate = DateTime(today.year, today.month, today.day);
    
    // Generate 14 days starting from today
    _weekDates = List.generate(14, (index) {
      return startDate.add(Duration(days: index));
    });
    
    notifyListeners();
    return _weekDates;
  }

  bool isSelectedDateToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
           date.month == now.month &&
           date.day == now.day;
  }

  bool isTomorrow(DateTime date) {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    return date.year == tomorrow.year &&
        date.month == tomorrow.month &&
        date.day == tomorrow.day;
  }

  bool isFutureDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return date.isAfter(today);
  }

  bool isAfterPremiumExpiration(DateTime date) {
    if (_premiumExpirationDate == null) {
      return false; // If no expiration date is set, assume it's not expired
    }
    
    // Compare only the date part (ignore time)
    final expirationDate = DateTime(
      _premiumExpirationDate!.year,
      _premiumExpirationDate!.month,
      _premiumExpirationDate!.day
    );
    
    final checkDate = DateTime(date.year, date.month, date.day);
    
    return checkDate.isAfter(expirationDate);
  }

  String formatDate(DateTime date) {
    return '${date.year}-${date.month}-${date.day}';
  }

  String getMonthName(int month) {
    return [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ][month - 1];
  }

  Future<void> initialize(AuthService authService) async {
    print("INIT: Starting initialization of MealPlanViewModel");
    
    // If already initialized with the same user, don't reinitialize
    if (_isInitialized && _currentUser != null) {
      try {
        final currentUserId = _currentUser?.id;
        final newUserId = (await authService.getCurrentUser())?.id;
        
        print("INIT: Checking if same user - Current: $currentUserId, New: $newUserId");
        
        if (currentUserId == newUserId) {
          // First check and fix the last login date if needed
          final wasFixed = await authService.fixLastLoginDateIfNeeded();
          
          // Same user, no need to reinitialize
          print("INIT: Same user, no need to reinitialize");
          
          // If we fixed the last login, refresh user data
          if (wasFixed) {
            print("INIT: Last login date was fixed, refreshing user data");
            _currentUser = await authService.getUserProfile();
            notifyListeners();
          }
          
          return;
        }
      } catch (e) {
        print('INIT: Error checking user identity: $e');
        // Continue with initialization if there was an error
      }
    }
    
    // Assign the auth service (this is safe even if it's already initialized)
    _authService = authService;
    _isLoading = true;
    notifyListeners();
    
    try {
      // Fix the last login date if needed before loading user data
      await authService.fixLastLoginDateIfNeeded();
      
      // First try to get cached user
      print("INIT: Loading cached user data");
      _currentUser = await _authService.getCurrentUser();
      
      // Then fetch fresh user data
      print("INIT: Fetching fresh user data from API");
      _currentUser = await _authService.getUserProfile();
      
      // Use the user's actual values from the server
      if (_currentUser != null) {
        print("INIT: User loaded successfully, initializing data");
        
        // Ensure XP and level are properly initialized
        int xp = _currentUser!.xp ?? 0;
        int level = _currentUser!.level ?? 1;
        
        // If the server gives us inconsistent XP/level values, fix them
        if (xp >= 500) {
          // If XP is 500 or more, level should be incremented and XP reduced
          level = (xp / 500).floor() + 1;
          xp = xp % 500;
          
          // Update the user with corrected values
          final fixedUser = User(
            id: _currentUser!.id,
            username: _currentUser!.username,
            email: _currentUser!.email,
            isPremium: _currentUser!.isPremium,
            createdAt: _currentUser!.createdAt,
            age: _currentUser!.age,
            height: _currentUser!.height,
            weight: _currentUser!.weight,
            settings: _currentUser!.settings,
            image: _currentUser!.image,
            currentStreak: _currentUser!.currentStreak,
            xp: xp,
            level: level,
            meals: _currentUser!.meals,
          );
          
          _currentUser = fixedUser;
          await _authService.saveUserDataLocally(fixedUser);
        }
        
        final streak = _currentUser!.currentStreak ?? 0;
        
        print("INIT: User data loaded - Level: $level, XP: $xp, Streak: $streak");
        
        _isPremium = _currentUser!.isPremium;
        _firstLoginDate = _currentUser!.createdAt ?? DateTime.now();
        _premiumExpirationDate = _currentUser!.premiumExpirationDate;
        
        // If premium but no expiration date is set, set a default expiration date (30 days from now)
        if (_isPremium && _premiumExpirationDate == null) {
          _premiumExpirationDate = DateTime.now().add(const Duration(days: 30));
          print("INIT: No premium expiration date found, setting default: ${_premiumExpirationDate}");
        }
        
        if (_currentUser?.settings?.dailyCalorieGoal != null) {
          _totalCalories = _currentUser!.settings!.dailyCalorieGoal;
        }
      } else {
        print("INIT: Failed to load user data");
      }
      
      // Generate week dates
      generateWeekDates(_selectedDate);
      
      // Check if today is locked for non-premium users
      if (isSelectedDateToday(_selectedDate) && isTodayLocked()) {
        resetDataForLockedToday();
      } else {
        // Generate meal plan
        await generatePersonalizedMealPlan();
        
        // Calculate macros
        calculateTotalPlannedMacros();
        updateNutrition();
      }
      
      _isInitialized = true;
      print("INIT: Initialization complete");
    } catch (e) {
      print('INIT: Error initializing data: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshMeals([BuildContext? context]) async {
    if (!isSelectedDateToday(_selectedDate)) {
      return;
    }

    // Check if today is locked for non-premium users
    if (isTodayLocked()) {
      resetDataForLockedToday();
      return;
    }

    _isRefreshing.value = true;
    notifyListeners();

    try {
      // Reset exercise calories burned
      resetExerciseCalories();
      
      // Clear all existing meals
      _mealItems.clear();
      _mealItems['Breakfast'] = [];
      _mealItems['Lunch'] = [];
      _mealItems['Dinner'] = [];
      
      // Clear completed meals tracking
      _completedMeals.clear();
      
      notifyListeners();

      await Future.delayed(const Duration(seconds: 2));

      // Get meals from user data
      final breakfastMeals = _currentUser?.meals
          ?.where((meal) => meal.mealType.toLowerCase() == "breakfast")
          .toList() ?? [];
      
      final lunchMeals = _currentUser?.meals
          ?.where((meal) => meal.mealType.toLowerCase() == "lunch")
          .toList() ?? [];
      
      final dinnerMeals = _currentUser?.meals
          ?.where((meal) => meal.mealType.toLowerCase() == "dinner")
          .toList() ?? [];

      final random = Random();

      // Add breakfast if available
      if (breakfastMeals.isNotEmpty) {
        final breakfast = breakfastMeals[random.nextInt(breakfastMeals.length)];
        _mealItems['Breakfast'] = [
          MealItem(
            id: breakfast.id,
            name: breakfast.name,
            serving: breakfast.ingredients.isNotEmpty 
                ? breakfast.ingredients.first.quantity 
                : '300g',
            calories: breakfast.calories,
            carbs: breakfast.macros.carbs.toDouble(),
            protein: breakfast.macros.protein.toDouble(),
            fat: breakfast.macros.fat.toDouble(),
            cost: breakfast.cost,
            imageUrl: getMealImageUrl('breakfast'),
            ingredients: breakfast.ingredients.map((ingredient) => {
              'name': ingredient.name,
              'quantity': ingredient.quantity,
            }).toList(),
            instructions: breakfast.instructions,
            isCompleted: false, // Always set to false for refreshed meals
          ),
        ];
      }

      // Add lunch meals - handle multiple lunch meals for moderate to high calorie diets (≥2000 calories)
      if (lunchMeals.isNotEmpty) {
        // Check if we have multiple lunch meals (for moderate to high calorie diets)
        if (lunchMeals.length > 1 && _totalCalories >= 1000) {
          // Add all lunch meals (or up to 2 for moderate to high calorie diets)
          final lunchItems = <MealItem>[];
          
          // Limit to 2 lunch meals for moderate to high calorie diets
          final mealsToAdd = lunchMeals.length > 2 ? 2 : lunchMeals.length;
          
          // Use a set to track added meal IDs to avoid duplicates
          final addedMealIds = <String>{};
          
          for (int i = 0; i < mealsToAdd; i++) {
            // Try to find a meal that hasn't been added yet
            Meal? lunchMeal;
            int attempts = 0;
            
            while (attempts < 10) {
              final randomMeal = lunchMeals[random.nextInt(lunchMeals.length)];
              if (!addedMealIds.contains(randomMeal.id)) {
                lunchMeal = randomMeal;
                addedMealIds.add(randomMeal.id);
                break;
              }
              attempts++;
            }
            
            // If we couldn't find a unique meal, just use the first one
            lunchMeal ??= lunchMeals[i % lunchMeals.length];
            
            lunchItems.add(
              MealItem(
                id: lunchMeal.id,
                name: lunchMeal.name,
                serving: lunchMeal.ingredients.isNotEmpty 
                    ? lunchMeal.ingredients.first.quantity 
                    : '400g',
                calories: lunchMeal.calories,
                carbs: lunchMeal.macros.carbs.toDouble(),
                protein: lunchMeal.macros.protein.toDouble(),
                fat: lunchMeal.macros.fat.toDouble(),
                cost: lunchMeal.cost,
                imageUrl: getMealImageUrl('lunch'),
                ingredients: lunchMeal.ingredients.map((ingredient) => {
                  'name': ingredient.name,
                  'quantity': ingredient.quantity,
                }).toList(),
                instructions: lunchMeal.instructions,
                isCompleted: false, // Always set to false for refreshed meals
              ),
            );
          }
          
          _mealItems['Lunch'] = lunchItems;
        } else {
          // Just add one lunch meal for low calorie diets (below 2000 calories)
          final lunch = lunchMeals[random.nextInt(lunchMeals.length)];
          _mealItems['Lunch'] = [
            MealItem(
              id: lunch.id,
              name: lunch.name,
              serving: lunch.ingredients.isNotEmpty 
                  ? lunch.ingredients.first.quantity 
                  : '400g',
              calories: lunch.calories,
              carbs: lunch.macros.carbs.toDouble(),
              protein: lunch.macros.protein.toDouble(),
              fat: lunch.macros.fat.toDouble(),
              cost: lunch.cost,
              imageUrl: getMealImageUrl('lunch'),
              ingredients: lunch.ingredients.map((ingredient) => {
                'name': ingredient.name,
                'quantity': ingredient.quantity,
              }).toList(),
              instructions: lunch.instructions,
              isCompleted: false, // Always set to false for refreshed meals
            ),
          ];
        }
      }

      // Add dinner if available
      if (dinnerMeals.isNotEmpty) {
        final dinner = dinnerMeals[random.nextInt(dinnerMeals.length)];
        _mealItems['Dinner'] = [
          MealItem(
            id: dinner.id,
            name: dinner.name,
            serving: dinner.ingredients.isNotEmpty 
                ? dinner.ingredients.first.quantity 
                : '400g',
            calories: dinner.calories,
            carbs: dinner.macros.carbs.toDouble(),
            protein: dinner.macros.protein.toDouble(),
            fat: dinner.macros.fat.toDouble(),
            cost: dinner.cost,
            imageUrl: getMealImageUrl('dinner'),
            ingredients: dinner.ingredients.map((ingredient) => {
              'name': ingredient.name,
              'quantity': ingredient.quantity,
            }).toList(),
            instructions: dinner.instructions,
            isCompleted: false, // Always set to false for refreshed meals
          ),
        ];
      }

      // Calculate total planned macros and update nutrition
      calculateTotalPlannedMacros();
      updateNutrition();
      
      // Save the meal plan
      await _storageService.saveMealPlan(_mealItems, formatDate(_selectedDate));
      
      if (context != null) {
        showSuccessMessage(context);
      }
    } catch (e) {
      print('Error refreshing meals: $e');
      if (context != null) {
        showErrorMessage(context, 'Failed to refresh meal plan');
      }
      throw e;
    } finally {
      _isRefreshing.value = false;
      notifyListeners();
    }
  }

  Future<void> generatePersonalizedMealPlan([BuildContext? context]) async {
    if (!isSelectedDateToday(_selectedDate)) {
      _mealItems.clear();
      _mealItems['Breakfast'] = [];
      _mealItems['Lunch'] = [];
      _mealItems['Dinner'] = [];
      notifyListeners();
      return;
    }

    // Check if today is locked for non-premium users
    if (isTodayLocked()) {
      resetDataForLockedToday();
      return;
    }

    _isRefreshing.value = true;
    notifyListeners();

    try {
      // Reset exercise calories burned
      resetExerciseCalories();
      
      _mealItems.clear();
      _mealItems['Breakfast'] = [];
      _mealItems['Lunch'] = [];
      _mealItems['Dinner'] = [];
      notifyListeners();

      // Get meals from user data
      final breakfastMeals = _currentUser?.meals
          ?.where((meal) => meal.mealType.toLowerCase() == "breakfast")
          .toList() ?? [];
      
      final lunchMeals = _currentUser?.meals
          ?.where((meal) => meal.mealType.toLowerCase() == "lunch")
          .toList() ?? [];
      
      final dinnerMeals = _currentUser?.meals
          ?.where((meal) => meal.mealType.toLowerCase() == "dinner")
          .toList() ?? [];

      final random = Random();

      // Add breakfast if available
      if (breakfastMeals.isNotEmpty) {
        final breakfast = breakfastMeals[random.nextInt(breakfastMeals.length)];
        _mealItems['Breakfast'] = [
          MealItem(
            id: breakfast.id,
            name: breakfast.name,
            serving: breakfast.ingredients.isNotEmpty 
                ? breakfast.ingredients.first.quantity 
                : '300g',
            calories: breakfast.calories,
            carbs: breakfast.macros.carbs.toDouble(),
            protein: breakfast.macros.protein.toDouble(),
            fat: breakfast.macros.fat.toDouble(),
            cost: breakfast.cost,
            imageUrl: getMealImageUrl('breakfast'),
            ingredients: breakfast.ingredients.map((ingredient) => {
              'name': ingredient.name,
              'quantity': ingredient.quantity,
            }).toList(),
            instructions: breakfast.instructions,
            isCompleted: breakfast.completed,
          ),
        ];
      }

      // Add lunch meals - handle multiple lunch meals for moderate to high calorie diets (≥2000 calories)
      if (lunchMeals.isNotEmpty) {
        // Check if we have multiple lunch meals (for moderate to high calorie diets)
        if (lunchMeals.length > 1 && _totalCalories >= 2000) {
          // Add all lunch meals (or up to 2 for moderate to high calorie diets)
          final lunchItems = <MealItem>[];
          
          // Limit to 2 lunch meals for moderate to high calorie diets
          final mealsToAdd = lunchMeals.length > 2 ? 2 : lunchMeals.length;
          
          // Use a set to track added meal IDs to avoid duplicates
          final addedMealIds = <String>{};
          
          for (int i = 0; i < mealsToAdd; i++) {
            // Try to find a meal that hasn't been added yet
            Meal? lunchMeal;
            int attempts = 0;
            
            while (attempts < 10) {
              final randomMeal = lunchMeals[random.nextInt(lunchMeals.length)];
              if (!addedMealIds.contains(randomMeal.id)) {
                lunchMeal = randomMeal;
                addedMealIds.add(randomMeal.id);
                break;
              }
              attempts++;
            }
            
            // If we couldn't find a unique meal, just use the first one
            lunchMeal ??= lunchMeals[i % lunchMeals.length];
            
            lunchItems.add(
              MealItem(
                id: lunchMeal.id,
                name: lunchMeal.name,
                serving: lunchMeal.ingredients.isNotEmpty 
                    ? lunchMeal.ingredients.first.quantity 
                    : '400g',
                calories: lunchMeal.calories,
                carbs: lunchMeal.macros.carbs.toDouble(),
                protein: lunchMeal.macros.protein.toDouble(),
                fat: lunchMeal.macros.fat.toDouble(),
                cost: lunchMeal.cost,
                imageUrl: getMealImageUrl('lunch'),
                ingredients: lunchMeal.ingredients.map((ingredient) => {
                  'name': ingredient.name,
                  'quantity': ingredient.quantity,
                }).toList(),
                instructions: lunchMeal.instructions,
                isCompleted: lunchMeal.completed,
              ),
            );
          }
          
          _mealItems['Lunch'] = lunchItems;
        } else {
          // Just add one lunch meal for low calorie diets (below 2000 calories)
          final lunch = lunchMeals[random.nextInt(lunchMeals.length)];
          _mealItems['Lunch'] = [
            MealItem(
              id: lunch.id,
              name: lunch.name,
              serving: lunch.ingredients.isNotEmpty 
                  ? lunch.ingredients.first.quantity 
                  : '400g',
              calories: lunch.calories,
              carbs: lunch.macros.carbs.toDouble(),
              protein: lunch.macros.protein.toDouble(),
              fat: lunch.macros.fat.toDouble(),
              cost: lunch.cost,
              imageUrl: getMealImageUrl('lunch'),
              ingredients: lunch.ingredients.map((ingredient) => {
                'name': ingredient.name,
                'quantity': ingredient.quantity,
              }).toList(),
              instructions: lunch.instructions,
              isCompleted: lunch.completed,
            ),
          ];
        }
      }

      // Add dinner if available
      if (dinnerMeals.isNotEmpty) {
        final dinner = dinnerMeals[random.nextInt(dinnerMeals.length)];
        _mealItems['Dinner'] = [
          MealItem(
            id: dinner.id,
            name: dinner.name,
            serving: dinner.ingredients.isNotEmpty 
                ? dinner.ingredients.first.quantity 
                : '400g',
            calories: dinner.calories,
            carbs: dinner.macros.carbs.toDouble(),
            protein: dinner.macros.protein.toDouble(),
            fat: dinner.macros.fat.toDouble(),
            cost: dinner.cost,
            imageUrl: getMealImageUrl('dinner'),
            ingredients: dinner.ingredients.map((ingredient) => {
              'name': ingredient.name,
              'quantity': ingredient.quantity,
            }).toList(),
            instructions: dinner.instructions,
            isCompleted: false, // Always set to false for refreshed meals
          ),
        ];
      }

      // Calculate total planned macros and update nutrition
      calculateTotalPlannedMacros();
      updateNutrition();
      
      // Save the meal plan
      await _storageService.saveMealPlan(_mealItems, formatDate(_selectedDate));
      
      if (context != null) {
        showSuccessMessage(context);
      }
    } catch (e) {
      print('Error generating meal plan: $e');
      if (context != null) {
        showErrorMessage(context, 'Failed to generate meal plan');
      }
    } finally {
      _isRefreshing.value = false;
      notifyListeners();
    }
  }

  /// Clears all saved user data from storage
  Future<void> _clearSavedData() async {
    try {
      await _storageService.clearNutritionData();
      await _storageService.clearCompletedMeals();
      await _storageService.clearMealPlans();
      await _storageService.clearXPAwardedMeals();
    } catch (e) {
      print('Error clearing saved data: $e');
    }
  }

  void reset() {
    // Clear user data
    _currentUser = null;
    _isLoading = true;
    
    // Reset meal data
    _mealItems.clear();
    _completedMeals = {};
    _expandedMeals = {
      'Breakfast': true,
      'Lunch': false,
      'Dinner': false,
    };
    
    // Reset XP awarded meals

    // Reset date-related data
    _selectedDate = DateTime.now();
    _weekDates = [];
    
    // Reset user-related data
    _isPremium = false;
    _firstLoginDate = DateTime.now();
    _userXP = 0;
    
    // Reset nutrition data
    _totalCalories = 0;
    _consumedCalories = 0;
    _totalCarbs = 0;
    _consumedCarbs = 0;
    _totalProtein = 0;
    _consumedProtein = 0;
    _totalFat = 0;
    _consumedFat = 0;
    
    // Reset exercise data
    _exerciseCaloriesBurned = 0;
    
    // Reset UI controllers
    _caloriesLeftController.value = 0;
    _carbsController.value = 0;
    _proteinController.value = 0;
    _fatController.value = 0;
    _isRefreshing.value = false;
    _todayNotifier.value = DateTime.now();
    
    // Reset initialization flag
    _isInitialized = false;
    
    // Clear saved data from storage
    _clearSavedData();
    
    notifyListeners();
  }

  void updateNutritionValues({
    required double consumedCarbs,
    required double consumedProtein,
    required double consumedFat,
  }) {
    _consumedCarbs = consumedCarbs;
    _consumedProtein = consumedProtein;
    _consumedFat = consumedFat;
    _carbsController.value = consumedCarbs;
    _proteinController.value = consumedProtein;
    _fatController.value = consumedFat;
    notifyListeners();
  }

  void initializeNutritionValues({
    required double consumedCarbs,
    required double consumedProtein,
    required double consumedFat,
  }) {
    _consumedCarbs = consumedCarbs;
    _consumedProtein = consumedProtein;
    _consumedFat = consumedFat;
    _carbsController.value = consumedCarbs;
    _proteinController.value = consumedProtein;
    _fatController.value = consumedFat;
  }

  void showSuccessMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.check, color: const Color(0xFF111418)),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Text('Meal plan refreshed and exercise calories reset!'),
            ),
          ],
        ),
      ),
    );
  }

  void showErrorMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.error_outline, color: const Color(0xFF111418)),
            ),
            const SizedBox(width: 16),
            Text(message),
          ],
        ),
      ),
    );
  }

  void showCelebrationMessage(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF4CAF50).withOpacity(0.9),
                  const Color(0xFF45A049).withOpacity(0.9),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.celebration,
                    color: const Color(0xFF111418),
                    size: 48,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Congratulations!',
                  style: TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Great job! All meals completed for today! 🎉',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Awesome!',
                    style: TextStyle(
                      color: Color(0xFF4CAF50),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Subtracts calories burned from exercise from the total calories
  void subtractExerciseCalories(int calories) {
    _exerciseCaloriesBurned += calories;
    _caloriesLeftController.value = _totalCalories - _consumedCalories + _exerciseCaloriesBurned.toDouble();
    
    // Save the updated data
    _saveNutritionData();
    notifyListeners();
  }

  /// Resets the exercise calories burned to zero
  void resetExerciseCalories() {
    _exerciseCaloriesBurned = 0;
    _caloriesLeftController.value = _totalCalories - _consumedCalories.toDouble();
    
    _saveNutritionData();
    notifyListeners();
  }

  void showLevelUpMessage(BuildContext context, int newLevel) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFFFFC107).withOpacity(0.9),
                  const Color(0xFFFF9800).withOpacity(0.9),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.emoji_events,
                    color: const Color(0xFF111418),
                    size: 48,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Level Up!',
                  style: TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Congratulations! You\'ve reached Level $newLevel! 🎉',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Awesome!',
                    style: TextStyle(
                      color: Color(0xFFFFC107),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Force update the user data
  Future<void> forceUpdateUser(User user) async {
    _currentUser = user;
    await _authService.saveUserDataLocally(user);
    print("Forced user update - Level: ${user.level}, XP: ${user.xp}");
    notifyListeners();
  }

  /// Returns an appropriate image URL based on meal type
  String getMealImageUrl(String mealType) {
    switch (mealType.toLowerCase()) {
      case 'breakfast':
        // List of breakfast image URLs
        final breakfastImages = [
          'https://images.unsplash.com/photo-1533089860892-a9b9ac6cd6b4?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Pancakes
          'https://images.unsplash.com/photo-1525351484163-7529414344d8?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Avocado toast
          'https://images.unsplash.com/photo-1482049016688-2d3e1b311543?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Eggs and toast
          'https://images.unsplash.com/photo-1484723091739-30a097e8f929?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Breakfast bowl
          'https://images.unsplash.com/photo-1495214783159-3503fd1b572d?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Oatmeal
        ];
        return breakfastImages[Random().nextInt(breakfastImages.length)];
        
      case 'lunch':
        // List of lunch image URLs
        final lunchImages = [
          'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Salad bowl
          'https://images.unsplash.com/photo-1547496502-affa22d38842?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Sandwich
          'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Healthy lunch bowl
          'https://images.unsplash.com/photo-1543826173-70651703c5a4?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Pasta
          'https://images.unsplash.com/photo-1529042410759-befb1204b468?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Chicken and rice
        ];
        return lunchImages[Random().nextInt(lunchImages.length)];
        
      case 'dinner':
        // List of dinner image URLs
        final dinnerImages = [
          'https://images.unsplash.com/photo-1467003909585-2f8a72700288?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Grilled dinner
          'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Salmon dinner
          'https://images.unsplash.com/photo-1504674900247-0877df9cc836?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Steak dinner
          'https://images.unsplash.com/photo-1476224203421-9ac39bcb3327?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Fancy dinner
          'https://images.unsplash.com/photo-1473093295043-cdd812d0e601?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Pasta dinner
        ];
        return dinnerImages[Random().nextInt(dinnerImages.length)];
        
      default:
        // Default food image
        return 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80';
    }
  }
  
  /// Creates a MealItem from the API meal data
  MealItem createMealItemFromApiData(Map<String, dynamic> mealData) {
    final meal = mealData['meal'] as Map<String, dynamic>;
    
    // Extract ingredients
    final List<Map<String, dynamic>> ingredients = [];
    if (meal.containsKey('ingredients') && meal['ingredients'] is List) {
      for (var ingredient in meal['ingredients']) {
        ingredients.add({
          'name': ingredient['name'] ?? 'Unknown',
          'quantity': ingredient['quantity'] ?? '',
        });
      }
    }
    
    // Extract macros
    final macros = meal['macros'] as Map<String, dynamic>? ?? {};
    
    // Check if the meal is completed
    final bool isCompleted = meal['completed'] == true;
    
    // Get meal type and appropriate image URL
    final String mealType = meal['mealType'] ?? 'breakfast';
    
    return MealItem(
      id: meal['_id'] ?? '',
      name: meal['name'] ?? 'Unknown Meal',
      serving: ingredients.isNotEmpty ? ingredients.first['quantity'] : '100g',
      calories: meal['calories'] ?? 0,
      carbs: (macros['carbs'] ?? 0).toDouble(),
      protein: (macros['protein'] ?? 0).toDouble(),
      fat: (macros['fat'] ?? 0).toDouble(),
      cost: (meal['cost'] ?? 0).toDouble(),
      imageUrl: getMealImageUrl(mealType),
      ingredients: ingredients,
      instructions: meal['instructions'] ?? '',
      isCompleted: isCompleted,
    );
  }
  
  /// Adds a meal to the meal plan from API data
  void addMealFromApiData(Map<String, dynamic> mealData, String mealType) {
    final mealItem = createMealItemFromApiData(mealData);
    
    // Determine which meal type to add it to (breakfast, lunch, dinner)
    String targetMealType = mealType;
    if (!_mealItems.containsKey(targetMealType)) {
      // Default to the first available meal type if the specified one doesn't exist
      targetMealType = _mealItems.keys.first;
    }
    
    // Add the meal to the meal plan - append to existing meals instead of replacing
    if (!_mealItems.containsKey(targetMealType)) {
      _mealItems[targetMealType] = [];
    }
    
    // Check if this meal already exists in the list (avoid duplicates)
    bool mealExists = false;
    for (var existingMeal in _mealItems[targetMealType] ?? []) {
      if (existingMeal.id == mealItem.id) {
        mealExists = true;
        break;
      }
    }
    
    // Only add the meal if it doesn't already exist
    if (!mealExists) {
      // For lunch, we can have multiple meals for moderate to high calorie diets (≥2000 calories)
      if (targetMealType.toLowerCase() == 'lunch' && _totalCalories >= 2000) {
        _mealItems[targetMealType]?.add(mealItem);
      } else {
        _mealItems[targetMealType] = [mealItem];
      }
    }

    
    calculateTotalPlannedMacros();
    updateNutrition();
    
    _storageService.saveMealPlan(_mealItems, formatDate(_selectedDate));
    
    notifyListeners();
  }

  bool isTodayLocked() {
    return false;
  }
  
  // Reset meal and nutrition data when today is locked
  void resetDataForLockedToday() {
    _mealItems.clear();
    _mealItems['Breakfast'] = [];
    _mealItems['Lunch'] = [];
    _mealItems['Dinner'] = [];
    
    // Reset nutrition data
    _consumedCalories = 0;
    _consumedCarbs = 0;
    _consumedProtein = 0;
    _consumedFat = 0;
    _caloriesLeftController.value = _totalCalories.toDouble();
    _carbsController.value = 0;
    _proteinController.value = 0;
    _fatController.value = 0;
    
    notifyListeners();
  }

  // Update the current user with the latest task status
  void updateUserTaskStatus({
    bool? dailyLoginCompleted,
    bool? dailyMealCompleted,
    bool? weeklyStreakChallenge
  }) {
    if (_currentUser == null) return;
    
    // Create updated user object
    _currentUser = User(
      id: _currentUser!.id,
      username: _currentUser!.username,
      email: _currentUser!.email,
      isPremium: _currentUser!.isPremium,
      image: _currentUser!.image,
      createdAt: _currentUser!.createdAt,
      lastLogin: _currentUser!.lastLogin,
      currentStreak: _currentUser!.currentStreak,
      age: _currentUser!.age,
      height: _currentUser!.height,
      weight: _currentUser!.weight,
      settings: _currentUser!.settings,
      meals: _currentUser!.meals,
      xp: _currentUser!.xp,
      level: _currentUser!.level,
      premiumExpirationDate: _currentUser!.premiumExpirationDate,
      dailyLoginCompleted: dailyLoginCompleted ?? _currentUser!.dailyLoginCompleted,
      dailyMealCompleted: dailyMealCompleted ?? _currentUser!.dailyMealCompleted,
      weeklyStreakChallenge: weeklyStreakChallenge ?? _currentUser!.weeklyStreakChallenge,
      dailyTasksLastReset: _currentUser!.dailyTasksLastReset,
      weeklyTasksLastReset: _currentUser!.weeklyTasksLastReset,
    );
    
    // Notify listeners of the change
    notifyListeners();
  }

  // Check if meals are completed and mark the daily meal task as completed
  Future<void> checkAllMealCompletionStatus(BuildContext? context) async {
    try {
      // Skip if we're already marking meal task as completed
      if (_currentUser?.dailyMealCompleted == true) {
        return;
      }
      
      // Check if any meal for the day is completed (changed from all meals to any meal)
      bool anyMealCompleted = false;
      _mealItems.forEach((_, meals) {
        for (var meal in meals) {
          if (meal.isCompleted) {
            anyMealCompleted = true;
            break;
          }
        }
      });
      
      if (anyMealCompleted) {
        print('At least one meal completed, marking daily meal task as completed');
        
        // Update the dailyMealCompleted flag
        updateUserTaskStatus(dailyMealCompleted: true);
        
        // Call the API to update the user's tasks
        final authService = AuthService(await SharedPreferences.getInstance());
        final response = await authService.updateUserTasks('/me/dailyTasks', {'dailyMealCompleted': true});
        
        if (response != null && response['success'] == true) {
          // Show success message if context is available
          if (context != null && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Daily meal plan completed! You earned 50 XP'),
                backgroundColor: const Color(0xFF8B5CF6),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }
          
          // Refresh user data to get updated XP
          await getUserProfile();
        }
      }
    } catch (e) {
      print('Error checking meal completion status: $e');
    }
  }

  // Get current user profile from server
  Future<void> getUserProfile() async {
    try {
      final user = await _authService.getUserProfile();
      if (user != null) {
        // Update the current user
        updateUserFromServer(user);
      }
    } catch (e) {
      print('Error fetching user profile: $e');
    }
  }

  /// Updates the current user with data from the server
  void updateUserFromServer(User updatedUser) {
    print("ViewModel: Updating user from server - mealsEaten: ${updatedUser.mealsEaten}");
    
    if (_currentUser == null) {
      _currentUser = updatedUser;
    } else {
      // Update user with server data
      _currentUser = User(
        id: updatedUser.id,
        username: updatedUser.username,
        email: updatedUser.email,
        isPremium: updatedUser.isPremium,
        image: updatedUser.image,
        createdAt: updatedUser.createdAt,
        lastLogin: updatedUser.lastLogin,
        currentStreak: updatedUser.currentStreak,
        mealsEaten: updatedUser.mealsEaten,
        age: updatedUser.age,
        height: updatedUser.height,
        weight: updatedUser.weight,
        settings: updatedUser.settings,
        meals: updatedUser.meals,
        xp: updatedUser.xp,
        level: updatedUser.level,
        premiumExpirationDate: updatedUser.premiumExpirationDate,
        dailyLoginCompleted: updatedUser.dailyLoginCompleted,
        dailyMealCompleted: updatedUser.dailyMealCompleted,
        weeklyStreakChallenge: updatedUser.weeklyStreakChallenge,
        dailyTasksLastReset: updatedUser.dailyTasksLastReset,
        weeklyTasksLastReset: updatedUser.weeklyTasksLastReset,
      );
    }
    
    print("ViewModel: User updated - mealsEaten: ${_currentUser?.mealsEaten}");
    
    // Update user XP for UI display
    _userXP = _currentUser?.xp ?? 0;
    
    // Set premium status
    _isPremium = _currentUser?.isPremium ?? false;
    
    // Notify listeners of the change
    notifyListeners();
  }

  // This function has been moved to StreakViewModel
  Future<bool> checkFirstLoginOfDay({bool force = false}) async {
    // Streak functionality is now handled by StreakViewModel
    return false;
  }
} 
