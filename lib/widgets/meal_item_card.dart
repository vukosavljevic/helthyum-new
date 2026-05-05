import 'package:flutter/material.dart';
import '../viewmodels/meal_plan_viewmodel.dart';
import '../screens/meal_detail_screen.dart';
import '../screens/meal_completion_status_screen.dart';
import '../utils/meal_utils.dart';
import '../constants/colors.dart';

class MealItemCard extends StatelessWidget {
  final String title;
  final List<MealItem> items;
  final bool isExpanded;
  final Function(String) onToggleExpanded;
  final Function(String, List<MealItem>) onCompleteMeal;
  final Map<String, dynamic> mealMacros;
  final bool isPlaceholder;
  final bool isPremium;
  final bool isSelectedDateToday;
  final Function(String, String, bool) onToggleMealItemCompletion;

  const MealItemCard({
    super.key,
    required this.title,
    required this.items,
    required this.isExpanded,
    required this.onToggleExpanded,
    required this.onCompleteMeal,
    required this.mealMacros,
    this.isPlaceholder = false,
    required this.isPremium,
    required this.isSelectedDateToday,
    required this.onToggleMealItemCompletion,
  });

  @override
  Widget build(BuildContext context) {
    // For non-premium users showing future dates
    if (!isSelectedDateToday && !isPremium) {
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFAFA),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFF3F4F6),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.access_time,
                color: const Color(0xFF3B82F6).withOpacity(0.7),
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
                    style: TextStyle(
                      color: const Color(0xFF5F6470),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Future meal plans available with Premium',
                    style: TextStyle(
                      color: const Color(0xFF9AA0A6),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.lock,
              color: const Color(0xFFC9CDD3),
              size: 18,
            ),
          ],
        ),
      );
    }
    
    // For premium users showing future dates or any user showing today's date
    if (!isSelectedDateToday) {
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFAFA),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFF3F4F6),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                MealUtils.getMealIcon(title),
                color: const Color(0xFF9AA0A6),
                size: 24,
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
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Plan not available',
                  style: TextStyle(
                    color: const Color(0xFF9AA0A6),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final allCompleted = items.isNotEmpty && items.every((item) => item.isCompleted);
    final totalMealCalories = items.fold(0, (sum, item) => sum + item.calories);
    final totalMealPlannedCarbs = items.fold(0.0, (sum, item) => sum + item.carbs);
    final totalMealPlannedProtein = items.fold(0.0, (sum, item) => sum + item.protein);
    final totalMealPlannedFat = items.fold(0.0, (sum, item) => sum + item.fat);

    return GestureDetector(
      onTap: () => onToggleExpanded(title),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: allCompleted ? AppColors.accentSubtle : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: allCompleted ? AppColors.accent.withOpacity(0.3) : AppColors.border,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  color: const Color(0xFF111418),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                isExpanded
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                color: const Color(0xFF5F6470),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Text(
                                '$totalMealCalories Cals',
                                style: TextStyle(
                                  color: const Color(0xFF5F6470),
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(width: 12),
                              GestureDetector(
                                onTap: allCompleted ? null : () => onCompleteMeal(title, items),
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween(
                                      begin: 0, end: allCompleted ? 1.0 : 0.0),
                                  duration: const Duration(milliseconds: 300),
                                  builder: (context, value, child) {
                                    return Opacity(
                                      opacity: allCompleted ? 0.5 : 1.0,
                                      child: Transform.rotate(
                                        angle: value * 2 * 3.14159,
                                        child: Icon(
                                          allCompleted
                                              ? Icons.check_circle
                                              : Icons.check_circle_outline,
                                          color: Color.lerp(
                                            const Color(0xFF9AA0A6),
                                            const Color(0xFF3B82F6),
                                            value,
                                          ),
                                          size: 24,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                _buildMacroChip(
                                    'C: ${totalMealPlannedCarbs.toStringAsFixed(1)}g',
                                    Colors.red),
                                const SizedBox(width: 8),
                                _buildMacroChip(
                                    'P: ${totalMealPlannedProtein.toStringAsFixed(1)}g',
                                    Colors.green),
                                const SizedBox(width: 8),
                                _buildMacroChip(
                                    'F: ${totalMealPlannedFat.toStringAsFixed(1)}g',
                                    Colors.purple),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isExpanded) ...[
                  ...items.map((item) => _buildFoodItem(context, item, title)),
                  Column(
                    children: [
                      const Divider(
                        color: const Color(0xFFE5E7EB),
                        height: 2,
                        thickness: 1,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Column(
                          children: [
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildMealMacro(
                                    'Carbs',
                                    '${mealMacros['carbs']?.toStringAsFixed(1)}g',
                                    Colors.red),
                                _buildMealMacro(
                                    'Protein',
                                    '${mealMacros['protein']?.toStringAsFixed(1)}g',
                                    Colors.green),
                                _buildMealMacro(
                                    'Fat',
                                    '${mealMacros['fat']?.toStringAsFixed(1)}g',
                                    Colors.purple),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFoodItem(BuildContext context, MealItem item, String mealType) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MealDetailScreen(
              name: item.name,
              serving: item.serving,
              calories: item.calories,
              carbs: item.carbs,
              protein: item.protein,
              fat: item.fat,
              cost: item.cost,
              imageUrl: item.imageUrl ?? "",
              ingredients: item.ingredients,
              instructions: item.instructions,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: item.isCompleted
              ? const Color(0xFF3B82F6).withOpacity(0.1)
              : Colors.transparent,
          border: Border(
            top: BorderSide(
              color: const Color(0xFFF3F4F6),
            ),
          ),
        ),
        child: Stack(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: TextStyle(
                          color: item.isCompleted
                              ? const Color(0xFF3B82F6)
                              : Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '${item.serving}, ${item.calories} calories',
                        style: TextStyle(
                          color: item.isCompleted
                              ? const Color(0xFF3B82F6).withOpacity(0.7)
                              : const Color(0xFF5F6470),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    if (item.imageUrl != null)
                      Container(
                        width: 40,
                        height: 40,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: item.isCompleted
                              ? const Color(0xFF3B82F6).withOpacity(0.1)
                              : const Color(0xFFF3F4F6),
                          border: Border.all(
                            color: item.isCompleted
                                ? const Color(0xFF3B82F6).withOpacity(0.2)
                                : const Color(0xFFF3F4F6),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.network(
                            item.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: const Color(0xFFF3F4F6),
                                child: Icon(
                                  Icons.restaurant,
                                  color: const Color(0xFF9AA0A6),
                                  size: 20,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    GestureDetector(
                      onTap: item.isCompleted ? null : () {
                        if (!item.isCompleted) {  // Extra safety check
                          final bool newCompletionStatus = !item.isCompleted;
                          onToggleMealItemCompletion(item.id, mealType, newCompletionStatus);
                          
                          // Show meal completion status screen when an item is completed
                          if (newCompletionStatus) {
                            _showMealCompletionStatus(context, mealType, [item]);
                          }
                        }
                      },
                      child: IgnorePointer(  // Add IgnorePointer to completely disable interaction
                        ignoring: item.isCompleted,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: item.isCompleted ? 1.0 : 0.0),
                          duration: const Duration(milliseconds: 300),
                          builder: (context, value, child) {
                            return Opacity(
                              opacity: item.isCompleted ? 0.5 : 1.0,
                              child: Transform.rotate(
                                angle: value * 2 * 3.14159,
                                child: Icon(
                                  item.isCompleted
                                      ? Icons.check_circle
                                      : Icons.check_circle_outline,
                                  color: Color.lerp(
                                    const Color(0xFF9AA0A6),
                                    const Color(0xFF3B82F6),
                                    value,
                                  ),
                                  size: 28,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (item.isCompleted)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B82F6).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Completed',
                    style: TextStyle(
                      color: const Color(0xFF3B82F6),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMealMacro(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF5F6470),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildMacroChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withOpacity(0.2),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _showMealCompletionStatus(BuildContext context, String mealType, List<MealItem> items) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MealCompletionStatusScreen(
          mealType: mealType,
          items: items,
          completionDate: DateTime.now(),
          transactionId: MealUtils.generateTransactionId(),
        ),
      ),
    );
  }
} 