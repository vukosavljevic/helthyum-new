import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/user.dart';
import '../viewmodels/meal_plan_viewmodel.dart';

class MealSuccessScreen extends StatefulWidget {
  final String mealType;
  final String? itemName;
  final int calories;
  final double carbs;
  final double protein;
  final double fat;
  final String? imageUrl;

  const MealSuccessScreen({
    Key? key,
    required this.mealType,
    this.itemName,
    required this.calories,
    required this.carbs,
    required this.protein,
    required this.fat,
    this.imageUrl,
  }) : super(key: key);

  @override
  State<MealSuccessScreen> createState() => _MealSuccessScreenState();
}

class _MealSuccessScreenState extends State<MealSuccessScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late bool _isPremium;
  final MealPlanViewModel _viewModel = MealPlanViewModel();

  @override
  void initState() {
    super.initState();
    _isPremium = _viewModel.currentUser?.isPremium ?? false;
    
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
    );

    _slideAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.2, 0.8, curve: Curves.easeOutCubic),
    );

    _controller.forward();

    // Do NOT award XP here - it's already handled in the toggleMealCompletion method
    // This prevents double-awarding XP
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFFFFFF),
      body: Stack(
        children: [
          // Background particles
          ...List.generate(20, (index) => _buildParticle(index)),
          
          // Main content
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Success icon with animation
                    AnimatedBuilder(
                      animation: _scaleAnimation,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _scaleAnimation.value,
                          child: child,
                        );
                      },
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          gradient: const RadialGradient(
                            colors: [
                              Color(0xFF3B82F6),
                              Color(0xFF1E40AF),
                            ],
                            radius: 0.8,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          widget.itemName != null ? Icons.check_circle : 
                          widget.mealType == 'Breakfast' ? Icons.breakfast_dining :
                          widget.mealType == 'Lunch' ? Icons.restaurant :
                          Icons.dinner_dining,
                          color: const Color(0xFF111418),
                          size: 60,
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 40),
                    
                    // Meal image with lock for non-premium users

                    AnimatedBuilder(
                      animation: _fadeAnimation,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _fadeAnimation.value,
                          child: child,
                        );
                      },
                      child: Column(
                        children: [
                          ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [
                                Color(0xFF3B82F6),
                                Color(0xFF8B5CF6),
                              ],
                            ).createShader(bounds),
                            child: const Text(
                              'Congratulations!',
                              style: TextStyle(
                                color: const Color(0xFF111418),
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            widget.itemName != null 
                                ? 'You\'ve completed ${widget.itemName}!'
                                : 'You\'ve completed your ${widget.mealType} for today!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: const Color(0xDD111418),
                              fontSize: 20,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 40),
                    
                    // Meal nutrition info card
                    AnimatedBuilder(
                      animation: _slideAnimation,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(0, 50 * (1 - _slideAnimation.value)),
                          child: Opacity(
                            opacity: _slideAnimation.value,
                            child: child,
                          ),
                        );
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAFA),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: const Color(0xFFF3F4F6),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Column(
                            children: [
                              Text(
                                'Nutrition Summary',
                                style: TextStyle(
                                  color: const Color(0xDD111418),
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  _buildNutritionItem(
                                    'Calories',
                                    '${widget.calories}',
                                    'kcal',
                                    const Color(0xFF3B82F6),
                                  ),
                                  _buildNutritionItem(
                                    'Carbs',
                                    widget.carbs.toStringAsFixed(1),
                                    'g',
                                    Colors.red,
                                  ),
                                  _buildNutritionItem(
                                    'Protein',
                                    widget.protein.toStringAsFixed(1),
                                    'g',
                                    Colors.green,
                                  ),
                                  _buildNutritionItem(
                                    'Fat',
                                    widget.fat.toStringAsFixed(1),
                                    'g',
                                    Colors.purple,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 40),
                    
                    // XP Reward Card
                    AnimatedBuilder(
                      animation: _slideAnimation,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(0, 50 * (1 - _slideAnimation.value)),
                          child: Opacity(
                            opacity: _slideAnimation.value,
                            child: child,
                          ),
                        );
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAFA),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: const Color(0xFFFFC107).withOpacity(0.2),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFC107).withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.emoji_events,
                                color: Color(0xFFFFC107),
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'XP Reward',
                                  style: TextStyle(
                                    color: Color(0xFFFFC107),
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(
                                      '+${_viewModel.xpPerMeal}',
                                      style: const TextStyle(
                                        color: const Color(0xFF111418),
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'XP',
                                      style: TextStyle(
                                        color: const Color(0xFF5F6470),
                                        fontSize: 16,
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
                    
                    const SizedBox(height: 40),
                    
                    // Continue button
                    AnimatedBuilder(
                      animation: _fadeAnimation,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _fadeAnimation.value,
                          child: child,
                        );
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFFFC107),
                              Color(0xFFFF9800),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ElevatedButton(
                          onPressed: () {
                            // Just close the screen since XP is already awarded
                            Navigator.of(context).pop();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 40,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'Continue',
                            style: TextStyle(
                              color: const Color(0xFF111418),
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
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
    );
  }

  Widget _buildNutritionItem(String label, String value, String unit, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            label == 'Calories' ? Icons.local_fire_department :
            label == 'Carbs' ? Icons.grain :
            label == 'Protein' ? Icons.fitness_center :
            Icons.opacity,
            color: color,
            size: 24,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          unit,
          style: TextStyle(
            color: const Color(0xFF5F6470),
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildParticle(int index) {
    final random = index * 0.1;
    final size = 4.0 + (index % 4) * 2.0;
    final top = MediaQuery.of(context).size.height * (0.1 + random * 0.8);
    final left = MediaQuery.of(context).size.width * (0.1 + random * 0.8);
    final opacity = 0.3 + (index % 10) * 0.05;
    
    return Positioned(
      top: top,
      left: left,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Opacity(
            opacity: opacity * _fadeAnimation.value,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: const Color(0xFF3B82F6),
                shape: BoxShape.circle,
              ),
            ),
          );
        },
      ),
    );
  }
} 