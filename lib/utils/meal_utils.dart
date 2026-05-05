import 'dart:math';
import 'package:flutter/material.dart';

class MealUtils {
  /// Generates a random transaction ID for meal completions
  /// Format: 2 letters + 3 numbers + 2 letters
  static String generateTransactionId() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final random = Random();
    
    String letters1 = String.fromCharCodes(
      List.generate(2, (_) => chars.codeUnitAt(random.nextInt(chars.length)))
    );
    
    String numbers = List.generate(3, (_) => random.nextInt(10)).join();
    
    String letters2 = String.fromCharCodes(
      List.generate(2, (_) => chars.codeUnitAt(random.nextInt(chars.length)))
    );
    
    return '$letters1$numbers$letters2';
  }
  
  /// Returns an appropriate meal icon based on meal type
  static getMealIcon(String mealType) {
    switch (mealType.toLowerCase()) {
      case 'breakfast':
        return Icons.breakfast_dining;
      case 'lunch':
        return Icons.restaurant;
      case 'dinner':
        return Icons.dinner_dining;
      default:
        return Icons.food_bank;
    }
  }
} 