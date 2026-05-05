import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nutrition_main/screens/profile_screen.dart';
import '../viewmodels/meal_plan_viewmodel.dart';
import 'meal_plan_screen.dart';
import 'levels_screen.dart';
import 'camera_screen.dart';
import 'calorie_tracking_screen.dart';
import '../constants/colors.dart';

class MainScreen extends StatefulWidget {
  final MealPlanViewModel viewModel;

  const MainScreen({
    super.key, 
    required this.viewModel,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with TickerProviderStateMixin {
  late final MealPlanViewModel _viewModel = widget.viewModel;
  int _selectedIndex = 0;
  
  // Animation controllers
  late List<AnimationController> _animationControllers;
  
  @override
  void initState() {
    super.initState();
    
    // Initialize animation controllers for each tab
    _animationControllers = List.generate(
      4,
      (index) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 500),
      ),
    );
  }
  
  @override
  void dispose() {
    for (var controller in _animationControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  List<Widget> get _screens => [
    MealPlanScreen(
      viewModel: _viewModel,
    ),
    CalorieTrackingScreen(
      viewModel: _viewModel,
    ),
    const LevelsScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          _screens[_selectedIndex],

          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 24),
              child: Row(
                children: [
                  Expanded(
                    child: _buildNavBarItem(
                      Icons.home_outlined,
                      Icons.home_rounded,
                      0,
                      'Home',
                    ),
                  ),
                  Expanded(
                    child: _buildNavBarItem(
                      Icons.show_chart_rounded,
                      Icons.insights_rounded,
                      1,
                      'Statistics',
                    ),
                  ),
                  SizedBox(width: 64, child: _buildScanButton()),
                  Expanded(
                    child: _buildNavBarItem(
                      Icons.emoji_events_outlined,
                      Icons.emoji_events_rounded,
                      2,
                      'Ranks',
                    ),
                  ),
                  Expanded(
                    child: _buildNavBarItem(
                      Icons.person_outline,
                      Icons.person,
                      3,
                      'Profile',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavBarItem(
      IconData icon, IconData iconFilled, int index, String label) {
    final bool isSelected = _selectedIndex == index;
    final color = isSelected ? AppColors.accent : AppColors.textTertiary;

    return GestureDetector(
      onTap: () {
        if (_selectedIndex != index) {
          setState(() {
            _selectedIndex = index;
          });
          HapticFeedback.selectionClick();
        }
      },
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? iconFilled : icon,
              size: 22,
              color: color,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanButton() {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CameraScreen()),
        );
      },
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.accent,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withOpacity(0.25),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Icon(
          Icons.qr_code_scanner_rounded,
          size: 26,
          color: Colors.white,
        ),
      ),
    );
  }

  void _showAddDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Color(0xFFF3F4F6),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildAddOption(
              'Add Meal',
              Icons.restaurant_menu,
              () {
                Navigator.pop(context);
                _showAddMealDialog();
              },
            ),
            const SizedBox(height: 16),
            _buildAddOption(
              'Track Exercise',
              Icons.fitness_center,
              () {
                Navigator.pop(context);
                _showTrackExerciseDialog();
              },
            ),
            /*const SizedBox(height: 16),
            _buildAddOption(
              'Add Water',
              Icons.water_drop,
              () => Navigator.pop(context),
            ),*/
          ],
        ),
      ),
    );
  }

  void _showAddMealDialog() {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController caloriesController = TextEditingController();
    final TextEditingController carbsController = TextEditingController();
    final TextEditingController proteinController = TextEditingController();
    final TextEditingController fatController = TextEditingController();
    final TextEditingController servingController = TextEditingController(text: '100g');
    
    String selectedMealType = 'Breakfast';
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Dialog(
          backgroundColor: Color(0xFFF3F4F6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Add Meal',
                    style: TextStyle(
                      color: const Color(0xFF111418),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Meal Type Dropdown
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedMealType,
                        dropdownColor: Color(0xFFF3F4F6),
                        isExpanded: true,
                        icon: Icon(Icons.arrow_drop_down, color: const Color(0xFF5F6470)),
                        style: const TextStyle(color: const Color(0xFF111418)),
                        onChanged: (String? newValue) {
                          if (newValue != null) {
                            setState(() {
                              selectedMealType = newValue;
                            });
                          }
                        },
                        items: ['Breakfast', 'Lunch', 'Dinner', 'Snack']
                            .map<DropdownMenuItem<String>>((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Meal Name
                  _buildTextField(
                    controller: nameController,
                    label: 'Meal Name',
                    hint: 'e.g. Chicken Salad',
                  ),
                  const SizedBox(height: 16),
                  
                  // Serving Size
                  _buildTextField(
                    controller: servingController,
                    label: 'Serving Size',
                    hint: 'e.g. 100g',
                  ),
                  const SizedBox(height: 16),
                  
                  // Calories
                  _buildTextField(
                    controller: caloriesController,
                    label: 'Calories',
                    hint: 'e.g. 250',
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  
                  // Macros Row
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: carbsController,
                          label: 'Carbs (g)',
                          hint: '0',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField(
                          controller: proteinController,
                          label: 'Protein (g)',
                          hint: '0',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField(
                          controller: fatController,
                          label: 'Fat (g)',
                          hint: '0',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            color: const Color(0xFF5F6470),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        onPressed: () {
                          // Validate inputs
                          if (nameController.text.isEmpty ||
                              caloriesController.text.isEmpty ||
                              carbsController.text.isEmpty ||
                              proteinController.text.isEmpty ||
                              fatController.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please fill all fields'),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }
                          
                          // Create meal item
                          final mealItem = MealItem(
                            id: DateTime.now().millisecondsSinceEpoch.toString(),
                            name: nameController.text,
                            serving: servingController.text,
                            calories: int.tryParse(caloriesController.text) ?? 0,
                            carbs: double.tryParse(carbsController.text) ?? 0,
                            protein: double.tryParse(proteinController.text) ?? 0,
                            fat: double.tryParse(fatController.text) ?? 0,
                            isCompleted: true,
                          );
                          
                          // Add to viewmodel
                          if (_viewModel.mealItems[selectedMealType] == null) {
                            _viewModel.mealItems[selectedMealType] = [];
                          }
                          _viewModel.mealItems[selectedMealType]!.add(mealItem);
                          _viewModel.updateNutrition();
                          
                          Navigator.pop(context);
                          
                          // Show success message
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
                                  const Text('Meal added successfully!'),
                                ],
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3B82F6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                        child: const Text(
                          'Add Meal',
                          style: TextStyle(
                            color: const Color(0xFF111418),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showTrackExerciseDialog() {
    final TextEditingController durationController = TextEditingController();
    String selectedExercise = 'Running';
    int estimatedCaloriesBurned = 0;
    
    // Calories burned per minute for common exercises (approximate values)
    final Map<String, int> caloriesPerMinute = {
      'Running': 10,
      'Walking': 4,
      'Cycling': 8,
      'Swimming': 9,
      'Weight Training': 6,
      'Yoga': 3,
      'HIIT': 12,
      'Dancing': 7,
    };
    
    void calculateCalories(String exercise, String durationText) {
      int duration = int.tryParse(durationText) ?? 0;
      int caloriesPerMin = caloriesPerMinute[exercise] ?? 5;
      estimatedCaloriesBurned = duration * caloriesPerMin;
    }
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Dialog(
          backgroundColor: Color(0xFFF3F4F6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Track Exercise',
                    style: TextStyle(
                      color: const Color(0xFF111418),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Exercise Type Dropdown
                  Text(
                    'Exercise Type',
                    style: TextStyle(
                      color: const Color(0xFF5F6470),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedExercise,
                        dropdownColor: Color(0xFFF3F4F6),
                        isExpanded: true,
                        icon: Icon(Icons.arrow_drop_down, color: const Color(0xFF5F6470)),
                        style: const TextStyle(color: const Color(0xFF111418)),
                        onChanged: (String? newValue) {
                          if (newValue != null) {
                            setState(() {
                              selectedExercise = newValue;
                              calculateCalories(selectedExercise, durationController.text);
                            });
                          }
                        },
                        items: caloriesPerMinute.keys
                            .map<DropdownMenuItem<String>>((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Duration
                  _buildTextField(
                    controller: durationController,
                    label: 'Duration (minutes)',
                    hint: 'e.g. 30',
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      setState(() {
                        calculateCalories(selectedExercise, value);
                      });
                    },
                  ),
                  const SizedBox(height: 24),
                  
                  // Calories Burned Display
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF3B82F6).withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6).withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.local_fire_department,
                            color: Color(0xFF3B82F6),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Estimated Calories Burned',
                              style: TextStyle(
                                color: const Color(0xFF111418),
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '$estimatedCaloriesBurned kcal',
                              style: const TextStyle(
                                color: Color(0xFF3B82F6),
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            color: const Color(0xFF5F6470),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        onPressed: () {
                          // Validate input
                          if (durationController.text.isEmpty || 
                              int.tryParse(durationController.text) == null ||
                              int.parse(durationController.text) <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a valid duration'),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }
                          
                          // Subtract calories from total
                          _viewModel.subtractExerciseCalories(estimatedCaloriesBurned);
                          
                          Navigator.pop(context);
                          
                          // Show success message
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
                                  Text('Burned $estimatedCaloriesBurned calories with $selectedExercise!'),
                                ],
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3B82F6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                        child: const Text(
                          'Track Exercise',
                          style: TextStyle(
                            color: const Color(0xFF111418),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF5F6470),
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            style: const TextStyle(color: const Color(0xFF111418)),
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: const Color(0xFFC9CDD3)),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAddOption(String title, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF111418)),
            const SizedBox(width: 16),
            Text(
              title,
              style: const TextStyle(
                color: const Color(0xFF111418),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.arrow_forward_ios,
              color: const Color(0xFF5F6470),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}