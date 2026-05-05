import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // For iOS simulator
  static const String baseUrl = 'https://api.helthyum.com';
  
  // For Android emulator (use this if iOS simulator URL doesn't work)
  // static const String baseUrl = 'http://10.0.2.2:3000/api';
  
  // Auth Methods
  static Future<String> login(String email, String password) async {
    print('Attempting to connect to: $baseUrl/auth/login'); // Debug print

    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final token = data['token'];
      // Save token
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token);
      return token;
    } else {
      throw Exception(jsonDecode(response.body)['message'] ?? 'Login failed');
    }
  }

  static Future<String> register(String username, String email, String password) async {
    print('Attempting to connect to: $baseUrl/auth/login'); // Debug print

    final response = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode == 201) {
      final data = jsonDecode(response.body);
      final token = data['token'];
      // Save token
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token);
      return token;
    } else {
      throw Exception(jsonDecode(response.body)['message'] ?? 'Registration failed');
    }
  }
}

// Models
class Meal {
  final String name;
  final List<Ingredient> ingredients;
  final double cost;
  final int calories;
  final Macros macros;
  final String instructions;
  final String mealType;

  Meal({
    required this.name,
    required this.ingredients,
    required this.cost,
    required this.calories,
    required this.macros,
    required this.instructions,
    required this.mealType,
  });

  factory Meal.fromJson(Map<String, dynamic> json) {
    return Meal(
      name: json['name'],
      ingredients: (json['ingredients'] as List)
          .map((i) => Ingredient.fromJson(i))
          .toList(),
      cost: json['cost'].toDouble(),
      calories: json['calories'],
      macros: Macros.fromJson(json['macros']),
      instructions: json['instructions'],
      mealType: json['mealType'],
    );
  }
}

class Ingredient {
  final String name;
  final String quantity;

  Ingredient({
    required this.name,
    required this.quantity,
  });

  factory Ingredient.fromJson(Map<String, dynamic> json) {
    return Ingredient(
      name: json['name'],
      quantity: json['quantity'],
    );
  }
}

class Macros {
  final double protein;
  final double carbs;
  final double fat;

  Macros({
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  factory Macros.fromJson(Map<String, dynamic> json) {
    return Macros(
      protein: json['protein'].toDouble(),
      carbs: json['carbs'].toDouble(),
      fat: json['fat'].toDouble(),
    );
  }
}