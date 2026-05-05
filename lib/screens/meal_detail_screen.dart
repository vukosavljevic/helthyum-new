import 'package:flutter/material.dart';
import 'dart:ui';

class MealDetailScreen extends StatelessWidget {
  final String name;
  final String serving;
  final int calories;
  final double carbs;
  final double protein;
  final double fat;
  final double cost;
  final String imageUrl;
  final List<Map<String, dynamic>> ingredients;
  final String instructions;

  const MealDetailScreen({
    super.key,
    required this.name,
    required this.serving,
    required this.calories,
    required this.carbs,
    required this.protein,
    required this.fat,
    this.cost = 0.0,
    required this.imageUrl,
    required this.ingredients,
    required this.instructions,
  });

  Widget _buildHeroImage() {
    final fallback = Container(
      color: const Color(0xFFF3F4F6),
      child: const Center(
        child: Icon(
          Icons.restaurant,
          color: Color(0xFF9AA0A6),
          size: 64,
        ),
      ),
    );
    if (imageUrl.isEmpty) return fallback;
    if (imageUrl.startsWith('assets/')) {
      return Image.asset(
        imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: const Color(0xFFF3F4F6),
          child: const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF9AA0A6),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFFFFFF),
      body: Stack(
        children: [
          // Hero image with gradient overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.45,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _buildHeroImage(),
                // Bottom fade so the title sits cleanly over the image
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Color(0xFFFFFFFF),
                      ],
                      stops: [0.6, 1.0],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Content
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: MediaQuery.of(context).size.height * 0.35),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Back button and favorite
                      Padding(
                        padding: EdgeInsets.only(
                          top: MediaQuery.of(context).padding.top,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.arrow_back_ios, color: const Color(0xFF111418)),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ),
                      
                      // Title and serving
                      Text(
                        name,
                        style: const TextStyle(
                          color: const Color(0xFF111418),
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        serving,
                        style: TextStyle(
                          color: const Color(0xFF5F6470),
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 24),
                      
                      // Nutrition info cards
                      Row(
                        children: [
                          _buildNutritionCard(
                            'Calories',
                            calories.toString(),
                            'kcal',
                            Colors.blue,
                          ),
                          const SizedBox(width: 12),
                          _buildNutritionCard(
                            'Protein',
                            protein.toString(),
                            'g',
                            Colors.green,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _buildNutritionCard(
                            'Carbs',
                            carbs.toString(),
                            'g',
                            Colors.red,
                          ),
                          const SizedBox(width: 12),
                          _buildNutritionCard(
                            'Fat',
                            fat.toString(),
                            'g',
                            Colors.purple,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _buildNutritionCard(
                            'Cost',
                            cost.toStringAsFixed(2),
                            '\$',
                            Colors.amber,
                          ),
                          const SizedBox(width: 12),
                          const Expanded(child: SizedBox()), // Empty placeholder to maintain layout
                        ],
                      ),
                      
                      const SizedBox(height: 32),
                      // Ingredients section
                      const Text(
                        'Ingredients',
                        style: TextStyle(
                          color: const Color(0xFF111418),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildIngredientsList(),
                      
                      const SizedBox(height: 32),
                      // Instructions section
                      const Text(
                        'Instructions',
                        style: TextStyle(
                          color: const Color(0xFF111418),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildInstructions(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionCard(String label, String value, String unit, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFAFA),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: color.withOpacity(0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: const Color(0xFF5F6470),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    unit,
                    style: TextStyle(
                      color: const Color(0xFF5F6470),
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIngredientsList() {
    if (ingredients.isEmpty) {
      return Text(
        'No ingredients available',
        style: TextStyle(
          color: const Color(0xFF5F6470),
          fontSize: 16,
        ),
      );
    }
    
    return Column(
      children: ingredients.map((ingredient) {
        return _buildIngredientItem(
          ingredient['name'] ?? 'Unknown',
          ingredient['quantity'] ?? '',
        );
      }).toList(),
    );
  }

  Widget _buildIngredientItem(String name, String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFFF3F4F6),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            name,
            style: const TextStyle(
              color: const Color(0xFF111418),
              fontSize: 16,
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              color: const Color(0xFF5F6470),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructions() {
    if (instructions.isEmpty) {
      return Text(
        'No instructions available',
        style: TextStyle(
          color: const Color(0xFF5F6470),
          fontSize: 16,
        ),
      );
    }
    
    // Split instructions by periods or line breaks to create steps
    final steps = instructions
        .split(RegExp(r'(?<=\.)(?=\s)|(?<=\n)'))
        .where((step) => step.trim().isNotEmpty)
        .toList();
    
    if (steps.isEmpty) {
      return Text(
        instructions,
        style: TextStyle(
          color: const Color(0xFF5F6470),
          fontSize: 16,
          height: 1.5,
        ),
      );
    }
    
    return Column(
      children: List.generate(steps.length, (index) {
        return _buildInstructionStep(index + 1, steps[index].trim());
      }),
    );
  }

  Widget _buildInstructionStep(int stepNumber, String instruction) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                stepNumber.toString(),
                style: const TextStyle(
                  color: const Color(0xFF111418),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              instruction,
              style: TextStyle(
                color: const Color(0xFF5F6470),
                fontSize: 16,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
} 