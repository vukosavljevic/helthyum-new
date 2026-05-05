import 'dart:ffi';

import '../services/api_service.dart';

class UserSettings {
  final int dailyCalorieGoal;
  final int weeklyWeightGoal;
  final List<String> dietaryPreferences;
  final List<String> dietaryRestrictions;
  final String defaultTown;
  final String dailyBudget;
  final String? country;
  final String? countryCode;

  UserSettings({
    required this.dailyCalorieGoal,
    required this.weeklyWeightGoal,
    required this.dietaryPreferences,
    required this.dietaryRestrictions,
    required this.defaultTown,
    required this.dailyBudget,
    this.country,
    this.countryCode,
  });

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    return UserSettings(
      dailyCalorieGoal: json['dailyCalorieGoal'] ?? 2000,
      weeklyWeightGoal: json['weeklyWeightGoal'] ?? 0,
      dietaryPreferences: List<String>.from(json['dietaryPreferences'] ?? []),
      dietaryRestrictions: List<String>.from(json['dietaryRestrictions'] ?? []),
      defaultTown: json['defaultTown'] ?? '',
      dailyBudget: json['dailyBudget']?.toString() ?? '30',
      country: json['country'],
      countryCode: json['countryCode'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dailyCalorieGoal': dailyCalorieGoal,
      'weeklyWeightGoal': weeklyWeightGoal,
      'dietaryPreferences': dietaryPreferences,
      'dietaryRestrictions': dietaryRestrictions,
      'defaultTown': defaultTown,
      'dailyBudget': dailyBudget,
      'country': country,
      'countryCode': countryCode,
    };
  }
}

class User {
  final String id;
  final String username;
  final String email;
  final String? image;
  final DateTime? createdAt;
  final DateTime? lastLogin;
  final bool isPremium;
  final DateTime? premiumExpirationDate;
  final int? currentStreak;
  final int? mealsEaten;
  final int? age;
  final int? height;
  final int? weight;
  final UserSettings? settings;
  final List<Meal>? meals;
  final int? xp;
  final int? level;
  final bool dailyLoginCompleted;
  final bool dailyMealCompleted;
  final bool weeklyStreakChallenge;
  final DateTime? dailyTasksLastReset;
  final DateTime? weeklyTasksLastReset;

  User({
    required this.id,
    required this.username,
    required this.email,
    required this.isPremium,
    this.meals,
    this.createdAt,
    this.lastLogin,
    this.age,
    this.height,
    this.weight,
    this.settings,
    this.image,
    this.currentStreak,
    this.mealsEaten,
    this.xp,
    this.level,
    this.premiumExpirationDate,
    this.dailyLoginCompleted = false,
    this.dailyMealCompleted = false,
    this.weeklyStreakChallenge = false,
    this.dailyTasksLastReset,
    this.weeklyTasksLastReset,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['_id'] ?? json['id'] ?? '',
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      lastLogin: json['lastLogin'] != null ? DateTime.parse(json['lastLogin']) : null,
      isPremium: json['isPremium'] ?? false,
      currentStreak: json['currentStreak'],
      mealsEaten: json['mealsEaten'],
      age: json['age'],
      height: json['height'],
      weight: json['weight'],
      settings: json['settings'] != null ? UserSettings.fromJson(json['settings']) : null,
      meals: json['meals'] != null 
          ? List<Meal>.from(json['meals'].map((x) => Meal.fromJson(x)))
          : null,
      xp: json['xp'],
      level: json['level'],
      premiumExpirationDate: json['premiumExpirationDate'] != null ? DateTime.parse(json['premiumExpirationDate']) : null,
      dailyLoginCompleted: json['dailyLoginCompleted'] ?? false,
      dailyMealCompleted: json['dailyMealCompleted'] ?? false,
      weeklyStreakChallenge: json['weeklyStreakChallenge'] ?? false,
      dailyTasksLastReset: json['dailyTasksLastReset'] != null ? DateTime.parse(json['dailyTasksLastReset']) : null,
      weeklyTasksLastReset: json['weeklyTasksLastReset'] != null ? DateTime.parse(json['weeklyTasksLastReset']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'createdAt': createdAt?.toIso8601String(),
      'lastLogin': lastLogin?.toIso8601String(),
      'isPremium': isPremium,
      'currentStreak': currentStreak,
      'mealsEaten': mealsEaten,
      'age': age,
      'height': height,
      'weight': weight,
      'settings': settings?.toJson(),
      'meals': meals?.map((meal) => meal.toJson()).toList(),
      'xp': xp,
      'level': level,
      'premiumExpirationDate': premiumExpirationDate?.toIso8601String(),
      'dailyLoginCompleted': dailyLoginCompleted,
      'dailyMealCompleted': dailyMealCompleted,
      'weeklyStreakChallenge': weeklyStreakChallenge,
      'dailyTasksLastReset': dailyTasksLastReset?.toIso8601String(),
      'weeklyTasksLastReset': weeklyTasksLastReset?.toIso8601String(),
    };
  }
}

class Meal {
  final String id;
  final String name;
  final List<Ingredient> ingredients;
  final double cost;
  final int calories;
  final Macros macros;
  final String instructions;
  final String mealType;
  final bool completed;
  final DateTime? completedAt;
  final String userId;
  final DateTime createdAt;

  Meal({
    required this.id,
    required this.name,
    required this.ingredients,
    required this.cost,
    required this.calories,
    required this.macros,
    required this.instructions,
    required this.mealType,
    required this.completed,
    this.completedAt,
    required this.userId,
    required this.createdAt,
  });

  factory Meal.fromJson(Map<String, dynamic> json) {
    return Meal(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      ingredients: json['ingredients'] != null
          ? List<Ingredient>.from(json['ingredients'].map((x) => Ingredient.fromJson(x)))
          : [],
      cost: (json['cost'] ?? 0).toDouble(),
      calories: json['calories'] ?? 0,
      macros: Macros.fromJson(json['macros'] ?? {}),
      instructions: json['instructions'] ?? '',
      mealType: json['mealType'] ?? '',
      completed: json['completed'] ?? false,
      completedAt: json['completedAt'] != null ? DateTime.parse(json['completedAt']) : null,
      userId: json['user'] ?? '',
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'ingredients': ingredients.map((x) => x.toJson()).toList(),
      'cost': cost,
      'calories': calories,
      'macros': macros.toJson(),
      'instructions': instructions,
      'mealType': mealType,
      'completed': completed,
      'completedAt': completedAt?.toIso8601String(),
      'user': userId,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class Ingredient {
  final String id;
  final String name;
  final String quantity;

  Ingredient({
    required this.id,
    required this.name,
    required this.quantity,
  });

  factory Ingredient.fromJson(Map<String, dynamic> json) {
    return Ingredient(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      quantity: json['quantity'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'quantity': quantity,
    };
  }
}

class Macros {
  final int protein;
  final int carbs;
  final int fat;

  Macros({
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  factory Macros.fromJson(Map<String, dynamic> json) {
    return Macros(
      protein: json['protein'] ?? 0,
      carbs: json['carbs'] ?? 0,
      fat: json['fat'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
    };
  }
} 