import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../screens/meal_plan_screen.dart';
import '../viewmodels/meal_plan_viewmodel.dart';

class StorageService {
  static const String _mealPlanKey = 'meal_plan';
  static const String _lastGeneratedKey = 'last_generated_date';
  static const String _nutritionKey = 'nutrition_data';
  static const String _completedMealsKey = 'completed_meals';
  static const String _xpAwardedMealsKey = 'xp_awarded_meals';

  Future<void> saveMealPlan(Map<String, List<dynamic>> mealItems, String date) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Convert meal items to JSON
    final mealItemsJson = mealItems.map((key, value) {
      return MapEntry(
        key,
        value.map((item) => {
          'id': item.id,
          'name': item.name,
          'serving': item.serving,
          'calories': item.calories,
          'carbs': item.carbs,
          'protein': item.protein,
          'fat': item.fat,
          'imageUrl': item.imageUrl,
          'isCompleted': item.isCompleted,
        }).toList(),
      );
    });

    await prefs.setString('${_mealPlanKey}_$date', json.encode(mealItemsJson));
    await prefs.setString('${_lastGeneratedKey}_$date', DateTime.now().toIso8601String());
  }

  Future<Map<String, List<MealItem>>?> loadMealPlan(String date) async {
    final prefs = await SharedPreferences.getInstance();
    final mealPlanJson = prefs.getString(_mealPlanKey + '_' + date);
    final lastGenerated = prefs.getString(_lastGeneratedKey + '_' + date);

    // Check if meal plan exists and is not older than 24 hours
    if (mealPlanJson != null && lastGenerated != null) {
      final lastGeneratedDate = DateTime.parse(lastGenerated);
      if (DateTime.now().difference(lastGeneratedDate).inHours < 24) {
        final decodedJson = json.decode(mealPlanJson) as Map<String, dynamic>;

        return decodedJson.map((key, value) {
          return MapEntry(
            key,
            (value as List).map((item) => MealItem(
              id: item['id'],
              name: item['name'],
              serving: item['serving'],
              calories: item['calories'],
              carbs: item['carbs'].toDouble(),
              protein: item['protein'].toDouble(),
              fat: item['fat'].toDouble(),
              imageUrl: item['imageUrl'],
              isCompleted: item['isCompleted'],
            )).toList(),
          );
        });
      }
    }
    return null;
  }

  Future<void> clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  Future<void> saveNutritionData(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nutritionKey, json.encode(data));
  }

  Future<Map<String, dynamic>?> loadNutritionData() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_nutritionKey);
    if (data != null) {
      return json.decode(data);
    }
    return null;
  }

  Future<void> saveCompletedMeals(Map<String, bool> meals) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_completedMealsKey, json.encode(meals));
  }

  Future<Map<String, bool>?> loadCompletedMeals() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_completedMealsKey);
    if (data != null) {
      return Map<String, bool>.from(json.decode(data));
    }
    return null;
  }

  Future<void> clearNutritionData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_nutritionKey);
  }

  Future<void> clearCompletedMeals() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_completedMealsKey);
  }

  Future<void> clearMealPlans() async {
    final prefs = await SharedPreferences.getInstance();
    final allKeys = prefs.getKeys();
    
    // Remove all meal plan related keys
    for (final key in allKeys) {
      if (key.startsWith(_mealPlanKey) || key.startsWith(_lastGeneratedKey)) {
        await prefs.remove(key);
      }
    }
  }

  Future<void> saveXPAwardedMeals(Set<String> mealIds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_xpAwardedMealsKey, json.encode(mealIds.toList()));
  }

  Future<Set<String>> loadXPAwardedMeals() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_xpAwardedMealsKey);
    if (data != null) {
      final List<dynamic> mealIds = json.decode(data);
      return mealIds.map((id) => id.toString()).toSet();
    }
    return {};
  }

  Future<void> clearXPAwardedMeals() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_xpAwardedMealsKey);
  }
}