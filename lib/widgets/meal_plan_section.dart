import 'package:flutter/material.dart';

class MealPlanSection extends StatelessWidget {
  const MealPlanSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Meal Plan',
            style: TextStyle(
              color: const Color(0xFF111418),
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildMealSection(
            title: 'Breakfast',
            calories: '398',
            color: const Color(0xFF064E3B),
            meals: [
              {'name': 'Oatmeal', 'serving': '1.0', 'calories': '210', 'image': 'assets/oatmeal.png'},
              {'name': 'Truroots Organic', 'serving': '1.0', 'calories': '138', 'image': 'assets/truroots.png'},
              {'name': 'Orange Juice', 'serving': '1.0', 'calories': '50', 'image': 'assets/orange.png'},
            ],
          ),
          const SizedBox(height: 16),
          _buildMealSection(
            title: 'Lunch',
            calories: '421',
            color: const Color(0xFFAE4E3B),
            meals: [
              {'name': 'BBQ Meat', 'serving': '1.0', 'calories': '210', 'image': 'assets/bbq.png'},
              {'name': 'Rice with Chicken', 'serving': '1.0', 'calories': '138', 'image': 'assets/rice.png'},
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMealSection({
    required String title,
    required String calories,
    required Color color,
    required List<Map<String, String>> meals,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: const Color(0xFF111418),
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '$calories Cals',
              style: TextStyle(
                color: const Color(0xFF5F6470),
                fontSize: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              ...meals.map((meal) => _buildMealItem(meal)).toList(),
              _buildAddMealButton(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMealItem(Map<String, String> meal) {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meal['name']!,
                  style: const TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${meal['serving']} serving, ${meal['calories']} calories',
                  style: TextStyle(
                    color: const Color(0xFF5F6470),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: const Color(0xFF111418),
              image: DecorationImage(
                image: AssetImage(meal['image']!),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddMealButton() {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text(
            '+ Add more meal',
            style: TextStyle(
              color: const Color(0xFF111418),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
} 