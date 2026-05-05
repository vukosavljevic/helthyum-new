import 'dart:ui';
import 'package:flutter/material.dart';

class AddFoodScreen extends StatefulWidget {
  final Function(AddedFoodItem) onAddItem;

  const AddFoodScreen({
    super.key,
    required this.onAddItem,
  });

  @override
  State<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends State<AddFoodScreen> {
  late TextEditingController nameController;
  late TextEditingController servingController;
  late TextEditingController caloriesController;
  late TextEditingController carbsController;
  late TextEditingController proteinController;
  late TextEditingController fatController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController();
    servingController = TextEditingController(text: '100');
    caloriesController = TextEditingController();
    carbsController = TextEditingController();
    proteinController = TextEditingController();
    fatController = TextEditingController();
  }

  @override
  void dispose() {
    nameController.dispose();
    servingController.dispose();
    caloriesController.dispose();
    carbsController.dispose();
    proteinController.dispose();
    fatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFFFFFF),
      body: Stack(
        children: [
          // Main Content
          CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                expandedHeight: 200,
                pinned: true,
                backgroundColor: Color(0xFFF3F4F6),
                leading: IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.3),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.arrow_back, color: const Color(0xFF111418)),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Gradient Background
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAFA),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.restaurant_menu,
                            size: 80,
                            color: const Color(0xFFB0B5BC),
                          ),
                        ),
                      ),
                      // Gradient Overlay
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAFA),
                        ),
                      ),
                      // Badge
                      Positioned(
                        top: 80,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add_circle, color: const Color(0xFF111418), size: 18),
                              SizedBox(width: 6),
                              Text(
                                'Manual Entry',
                                style: TextStyle(
                                  color: const Color(0xFF111418),
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Content
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Add Food Item',
                        style: TextStyle(
                          color: const Color(0xFF111418),
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Enter nutrition information manually',
                        style: TextStyle(
                          color: const Color(0xFF6B7079),
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 32),
                      _buildSectionTitle('Food Details'),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: nameController,
                        label: 'Food Name',
                        icon: Icons.fastfood,
                        hint: 'e.g. Grilled Chicken Breast',
                      ),
                      const SizedBox(height: 16),
                      _buildServingSizeField(),
                      const SizedBox(height: 32),
                      _buildSectionTitle('Nutrition Facts'),
                      const SizedBox(height: 16),
                      _buildCalorieCard(),
                      const SizedBox(height: 24),
                      _buildSectionTitle('Macronutrients'),
                      const SizedBox(height: 16),
                      _buildMacrosGrid(),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Bottom Button
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFA),
              ),
              child: SafeArea(
                top: false,
                child: ElevatedButton(
                  onPressed: _handleAddItem,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 8,
                    shadowColor: const Color(0xFF3B82F6).withOpacity(0.5),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_circle_outline, size: 24),
                      SizedBox(width: 12),
                      Text(
                        'Add to Tracker',
                        style: TextStyle(
                          color: const Color(0xFF111418),
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: const Color(0xFF9AA0A6),
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6F8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFF3F4F6),
        ),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: const TextStyle(
          color: const Color(0xFF111418),
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: TextStyle(
            color: const Color(0xFF9AA0A6),
            fontSize: 14,
          ),
          hintStyle: TextStyle(
            color: const Color(0xFFC9CDD3),
            fontSize: 14,
          ),
          prefixIcon: Icon(
            icon,
            color: const Color(0xFF3B82F6).withOpacity(0.7),
            size: 22,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 18,
          ),
        ),
      ),
    );
  }

  Widget _buildServingSizeField() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF3B82F6).withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: servingController,
              keyboardType: TextInputType.number,
              style: const TextStyle(
                color: const Color(0xFF111418),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                labelText: 'Serving Size',
                hintText: 'e.g. 150',
                labelStyle: TextStyle(
                  color: const Color(0xFF6B7079),
                  fontSize: 14,
                ),
                hintStyle: TextStyle(
                  color: const Color(0xFFC9CDD3),
                  fontSize: 14,
                ),
                prefixIcon: Icon(
                  Icons.scale_outlined,
                  color: const Color(0xFF3B82F6).withOpacity(0.8),
                  size: 22,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(
              'g',
              style: TextStyle(
                color: const Color(0xFF3B82F6).withOpacity(0.7),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalorieCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF59E0B).withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.local_fire_department,
              color: const Color(0xFF111418),
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Calories',
                  style: TextStyle(
                    color: const Color(0xFF5F6470),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: caloriesController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(
                    color: Color(0xFFF59E0B),
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    hintText: '0',
                    hintStyle: TextStyle(
                      color: const Color(0xFFF59E0B).withOpacity(0.3),
                    ),
                    suffixText: 'kcal',
                    suffixStyle: TextStyle(
                      color: const Color(0xFF9AA0A6),
                      fontSize: 16,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMacrosGrid() {
    return Row(
      children: [
        Expanded(
          child: _buildMacroCard(
            controller: carbsController,
            label: 'Carbs',
            color: const Color(0xFFEF4444),
            icon: Icons.grain,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMacroCard(
            controller: proteinController,
            label: 'Protein',
            color: const Color(0xFF10B981),
            icon: Icons.fitness_center,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMacroCard(
            controller: fatController,
            label: 'Fat',
            color: const Color(0xFFA855F7),
            icon: Icons.water_drop,
          ),
        ),
      ],
    );
  }

  Widget _buildMacroCard({
    required TextEditingController controller,
    required String label,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.3),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              color: const Color(0xFF5F6470),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
            decoration: InputDecoration(
              hintText: '0',
              hintStyle: TextStyle(
                color: color.withOpacity(0.3),
              ),
              suffixText: 'g',
              suffixStyle: TextStyle(
                color: color.withOpacity(0.5),
                fontSize: 12,
              ),
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              isDense: true,
            ),
          ),
        ],
      ),
    );
  }

  void _handleAddItem() {
    // Get food name or use default
    String foodName = nameController.text.trim();
    if (foodName.isEmpty) {
      foodName = 'Food Item';
    }
    
    // Check if calories is a valid number
    final calories = int.tryParse(caloriesController.text);
    if (calories == null || calories <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: const Color(0xFF111418)),
              SizedBox(width: 12),
              Text('Please enter valid calories'),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    final item = AddedFoodItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: foodName,
      calories: int.tryParse(caloriesController.text) ?? 0,
      carbs: double.tryParse(carbsController.text) ?? 0,
      protein: double.tryParse(proteinController.text) ?? 0,
      fat: double.tryParse(fatController.text) ?? 0,
      servingSize: '${servingController.text}g',
    );

    widget.onAddItem(item);
    Navigator.pop(context);
  }
}

// Added Food Item Model
class AddedFoodItem {
  final String id;
  final String name;
  final int calories;
  final double carbs;
  final double protein;
  final double fat;
  final String servingSize;

  AddedFoodItem({
    required this.id,
    required this.name,
    required this.calories,
    required this.carbs,
    required this.protein,
    required this.fat,
    required this.servingSize,
  });
}

