import 'dart:ui';

import 'package:flutter/material.dart';
import '../models/user.dart';
import '../screens/auth/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/auth_service.dart';


class NSStarted extends StatefulWidget {
  const NSStarted({super.key});

  @override
  State<NSStarted> createState() => _NSStartedState();
}

class _NSStartedState extends State<NSStarted> {
  int activeStep = 0;
  String selectedGender = 'male';
  final ageController = TextEditingController();
  final heightController = TextEditingController();
  final weightController = TextEditingController();
  String budget = '100.0';
  int targetCalories = 2000;
  List<String> selectedDiseases = [];
  String selectedBudgetRange = '';
  String selectedCalorieRange = '';
  final otherDiseaseController = TextEditingController();
  bool showOtherField = false;
  late final AuthService _authService;
  bool _isLoading = false;
  User? currentUser;

  final List<String> commonDiseases = [
    'Diabetes',
    'Hypertension',
    'Celiac Disease',
    'Lactose Intolerance',
    'None',
  ];

  final List<Map<String, dynamic>> budgetRanges = [
    {'range': '\€5-10', 'description': 'Budget Friendly', 'icon': Icons.money_off},
    {'range': '\€10-25', 'description': 'Balanced', 'icon': Icons.account_balance_wallet},
    {'range': '\€25-40', 'description': 'Premium', 'icon': Icons.workspace_premium},
    {'range': '\€40+', 'description': 'Luxury', 'icon': Icons.diamond},
  ];

  final List<Map<String, dynamic>> calorieRanges = [
    {
      'range': '1500',
      'description': 'Weight Loss',
      'icon': Icons.trending_down,
      'subtitle': 'Calorie deficit for weight loss'
    },
    {
      'range': '2000',
      'description': 'Maintenance',
      'icon': Icons.balance,
      'subtitle': 'Maintain current weight'
    },
    {
      'range': '2500',
      'description': 'Moderate Gain',
      'icon': Icons.trending_up,
      'subtitle': 'Steady muscle gain'
    },
    {
      'range': '3000',
      'description': 'Bulk',
      'icon': Icons.fitness_center,
      'subtitle': 'Maximum muscle gain'
    },
  ];

  final PageController _pageController = PageController();
  final Duration _animationDuration = const Duration(milliseconds: 300);
  final Curve _animationCurve = Curves.easeInOut;

  // Add these validation state variables
  final Map<String, String?> _errors = {
    'age': null,
    'height': null,
    'weight': null,
  };

  // Validation functions
  String? _validateAge(String value) {
    if (value.isEmpty) {
      return 'Age is required';
    }
    final age = int.tryParse(value);
    if (age == null) {
      return 'Please enter a valid number';
    }
    if (age < 13 || age > 100) {
      return 'Age must be between 13 and 100';
    }
    return null;
  }

  String? _validateHeight(String value) {
    if (value.isEmpty) {
      return 'Height is required';
    }
    final height = double.tryParse(value);
    if (height == null) {
      return 'Please enter a valid number';
    }
    if (height < 100 || height > 250) {
      return 'Height must be between 100 and 250 cm';
    }
    return null;
  }

  String? _validateWeight(String value) {
    if (value.isEmpty) {
      return 'Weight is required';
    }
    final weight = double.tryParse(value);
    if (weight == null) {
      return 'Please enter a valid number';
    }
    if (weight < 30 || weight > 300) {
      return 'Weight must be between 30 and 300 kg';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    // Set default values
    heightController.text = '170';
    weightController.text = '70';
    ageController.text = '25';
    
    SharedPreferences.getInstance().then((prefs) {
      _authService = AuthService(prefs);
      _loadCurrentUser();
    });
  }

  Future<void> _loadCurrentUser() async {
    try {
      currentUser = await _authService.getCurrentUser();
      setState(() {});
    } catch (e) {
      print('Error loading current user: $e');
    }
  }

  void _changePage(int page) {
    if (activeStep == 0 && page == 1) {
      // Update profile first
      try {
        _authService.updateUserProfile(ageController.text, heightController.text, weightController.text);
      } catch (e) {
        print('Error updating profile: $e');
        // Continue showing BMI even if profile update fails
      }

      // Calculate BMI - ensure the values are properly parsed
      double height;
      double weight;
      
      try {
        height = double.parse(heightController.text) / 100;
        weight = double.parse(weightController.text);
      } catch (e) {
        // Use default values if parsing fails
        print('Error parsing height/weight: $e');
        height = 170 / 100;
        weight = 70;
      }
      
      double bmi = weight / (height * height);
      String bmiStatus = _getBMIStatus(bmi);
      String bmiMessage = _getBMIMessage(bmiStatus);
      
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (context) => BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFA),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(32),
                topRight: Radius.circular(32),
              ),
              border: Border.all(
                color: const Color(0xFFF3F4F6),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 6,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B82F6).withOpacity(0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF3B82F6).withOpacity(0.2),
                    ),
                  ),
                  child: const Icon(
                    Icons.monitor_weight_rounded,
                    color: const Color(0xFF111418),
                    size: 48,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Your BMI is',
                  style: TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${bmi.toStringAsFixed(1)} kg/m²',
                  style: const TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: _getBMIStatusColor(bmiStatus).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    bmiStatus,
                    style: TextStyle(
                      color: _getBMIStatusColor(bmiStatus),
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  bmiMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF5F6470),
                    fontSize: 16,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () {
                      Navigator.pop(context); // Close modal
                      setState(() {
                        activeStep = page;
                      });
                      _pageController.animateToPage(
                        page,
                        duration: _animationDuration,
                        curve: _animationCurve,
                      );
                    },
                    style: TextButton.styleFrom(
                      backgroundColor: const Color(0xFF3B82F6),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Continue',
                      style: TextStyle(
                        color: const Color(0xFF111418),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      // For other steps, just change the page directly
      setState(() {
        activeStep = page;
      });
      _pageController.animateToPage(
        page,
        duration: _animationDuration,
        curve: _animationCurve,
      );
    }
  }

  String _getBMIStatus(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  Color _getBMIStatusColor(String status) {
    switch (status) {
      case 'Underweight':
        return const Color(0xFFFCD34D); // Yellow
      case 'Normal':
        return const Color(0xFF10B981); // Green
      case 'Overweight':
        return const Color(0xFFF59E0B); // Orange
      case 'Obese':
        return const Color(0xFFEF4444); // Red
      default:
        return Colors.white;
    }
  }

  String _getBMIMessage(String status) {
    switch (status) {
      case 'Underweight':
        return 'A BMI of 18.5-24.9 indicates a healthy weight for your height. Consider gaining some weight through a balanced diet.';
      case 'Normal':
        return 'A BMI of 18.5-24.9 indicates that you are at a healthy weight for your height. By maintaining a healthy weight, you lower your risk of developing serious health problems.';
      case 'Overweight':
        return 'A BMI of 18.5-24.9 indicates a healthy weight for your height. Consider losing some weight through diet and exercise.';
      case 'Obese':
        return 'A BMI of 18.5-24.9 indicates a healthy weight for your height. It is recommended to consult with a healthcare provider about ways to lose weight.';
      default:
        return '';
    }
  }

  IconData _getStepIcon(int step) {
    switch (step) {
      case 1:
        return Icons.account_balance_wallet_rounded;
      case 2:
        return Icons.local_fire_department_rounded;
      case 3:
        return Icons.medical_services_rounded;
      default:
        return Icons.person_rounded;
    }
  }

  String _getStepCompletionTitle(int step) {
    switch (step) {
      case 1:
        return 'Budget Preferences Set!';
      case 2:
        return 'Calorie Goals Set!';
      case 3:
        return 'Almost There!';
      default:
        return 'Personal Info Saved!';
    }
  }

  String _getStepCompletionMessage(int step) {
    switch (step) {
      case 1:
        return 'Now, let\'s determine your daily calorie target to achieve your goals.';
      case 2:
        return 'Great! Finally, let us know about any dietary restrictions or medical conditions.';
      case 3:
        return 'Just one last step to complete your personalized nutrition plan!';
      default:
        return 'Great! Now let\'s set up your budget preferences for meal planning.';
    }
  }

  void _handleCompletion() async {
    if (_validateInputs()) {
      setState(() => _isLoading = true);
      
      try {
        // First update user preferences

        final userSettings = {
          'dailyCalorieGoal': targetCalories,
          'weeklyWeightGoal': 0,  // Default value
          'country': currentUser?.settings?.country ?? 'Croatia',  // Use current or default
          'countryCode': currentUser?.settings?.countryCode ?? 'HR',  // Use current or default
          'dailyBudget': _getSecondBudgetValue(selectedBudgetRange),
          'dietaryPreferences': [],  // Empty for now
          'dietaryRestrictions': selectedDiseases,  // Use medical conditions as restrictions
          'defaultTown': "Zagreb",  // Default value
        };

        await _authService.updateUserSettings(userSettings);

        if (mounted) {
          // Hide loading spinner
          setState(() => _isLoading = false);

          // Show success modal
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.transparent,
            isScrollControlled: true,
            builder: (context) => BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFA),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(32),
                  ),
                  border: Border.all(
                    color: const Color(0xFFF3F4F6),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 60,
                      height: 6,
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5E7EB),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B82F6).withOpacity(0.1),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF3B82F6).withOpacity(0.2),
                        ),
                      ),
                      child: Icon(
                        Icons.rocket_launch_rounded,
                        color: const Color(0xFF111418),
                        size: 48,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'You are All Set!',
                      style: TextStyle(
                        color: const Color(0xFF111418),
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Your personalized nutrition plan is ready.\nLets start your journey to better health!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFF5F6470),
                        fontSize: 16,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () {
                          Navigator.of(context).pop(); // Close modal
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LoginScreen(),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFF3B82F6),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Get Started',
                          style: TextStyle(
                            color: const Color(0xFF111418),
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          );
        }
      } catch (e) {
        // Hide loading spinner
        setState(() => _isLoading = false);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.all(16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              content: Text('Error: ${e.toString()}'),
            ),
          );
        }
      }
    }
  }

  bool _validateInputs() {
    String? errorMessage;

    // Validate Personal Info
    if (ageController.text.isEmpty || 
        heightController.text.isEmpty || 
        weightController.text.isEmpty) {
      errorMessage = 'Please fill in all personal information fields';
    } else {
      try {
        // Use tryParse instead of parse to avoid exceptions
        final age = int.tryParse(ageController.text);
        final height = double.tryParse(heightController.text);
        final weight = double.tryParse(weightController.text);

        if (age == null) {
          errorMessage = 'Please enter a valid number for age';
        } else if (age < 13 || age > 100) {
          errorMessage = 'Please enter a valid age between 13 and 100';
        }
        
        if (height == null) {
          errorMessage = 'Please enter a valid number for height';
        } else if (height < 100 || height > 250) {
          errorMessage = 'Please enter a valid height between 100 and 250 cm';
        }
        
        if (weight == null) {
          errorMessage = 'Please enter a valid number for weight';
        } else if (weight < 30 || weight > 300) {
          errorMessage = 'Please enter a valid weight between 30 and 300 kg';
        }
      } catch (e) {
        errorMessage = 'Please enter valid numbers for age, height, and weight';
      }
    }

    // Validate Budget
    if (selectedBudgetRange.isEmpty) {
      errorMessage = 'Please select a budget range';
    }

    // Validate Calorie Target
    if (selectedCalorieRange.isEmpty) {
      errorMessage = 'Please select a calorie target';
    }

    if (errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Row(
            children: [
              const Icon(Icons.warning, color: const Color(0xFF111418)),
              const SizedBox(width: 16),
              Expanded(child: Text(errorMessage)),
            ],
          ),
        ),
      );
      return false;
    }

    return true;
  }

  Widget getStepContent() {
    switch (activeStep) {
      case 0:
        return buildPersonalInfoStep();
      case 1:
        return buildBudgetStep();
      case 2:
        return buildCaloriesStep();
      case 3:
        return buildDiseaseStep();
      default:
        return const SizedBox();
    }
  }

  Widget buildPersonalInfoStep() {
    // Get current values with fallbacks
    double currentHeight = double.tryParse(heightController.text) ?? 170;
    double currentWeight = double.tryParse(weightController.text) ?? 70;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              const Text(
                "Tell us about yourself",
                style: TextStyle(
                  color: const Color(0xFF111418),
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),

              Text(
                "Help us create your personalized nutrition plan",
                style: TextStyle(
                  color: const Color(0xFF5F6470),
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              // Gender Toggle
              Center(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildGenderToggle('male'),
                      _buildGenderToggle('female'),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // Age Input
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Age',
                    style: TextStyle(
                      color: const Color(0xFF5F6470),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: ageController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      color: const Color(0xFF111418),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF3F4F6),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      hintText: 'Enter your age',
                      hintStyle: TextStyle(
                        color: const Color(0xFFC9CDD3),
                        fontSize: 16,
                      ),
                      suffixText: 'years',
                      suffixStyle: TextStyle(
                        color: const Color(0xFF5F6470),
                        fontSize: 16,
                      ),
                      errorText: _errors['age'],
                    ),
                    onChanged: (value) {
                      setState(() {
                        _errors['age'] = _validateAge(value);
                      });
                    },
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // Height Slider
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Height',
                        style: TextStyle(
                          color: const Color(0xFF5F6470),
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${heightController.text.isEmpty ? "0" : heightController.text} cm',
                        style: const TextStyle(
                          color: const Color(0xFF111418),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: const Color(0xFF3B82F6),
                      inactiveTrackColor: const Color(0xFFF3F4F6),
                      thumbColor: Colors.white,
                      overlayColor: const Color(0xFF3B82F6).withOpacity(0.2),
                      trackHeight: 4,
                    ),
                    child: Slider(
                      min: 100,
                      max: 250,
                      value: currentHeight.clamp(100, 250),
                      onChanged: (value) {
                        setState(() {
                          heightController.text = value.round().toString();
                          _errors['height'] = _validateHeight(heightController.text);
                        });
                      },
                    ),
                  ),
                  if (_errors['height'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _errors['height']!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 32),

              // Weight Slider
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Weight',
                        style: TextStyle(
                          color: const Color(0xFF5F6470),
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${weightController.text.isEmpty ? "0" : weightController.text} kg',
                        style: const TextStyle(
                          color: const Color(0xFF111418),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: const Color(0xFF3B82F6),
                      inactiveTrackColor: const Color(0xFFF3F4F6),
                      thumbColor: Colors.white,
                      overlayColor: const Color(0xFF3B82F6).withOpacity(0.2),
                      trackHeight: 4,
                    ),
                    child: Slider(
                      min: 30,
                      max: 300,
                      value: currentWeight.clamp(30, 300),
                      onChanged: (value) {
                        setState(() {
                          weightController.text = value.round().toString();
                          _errors['weight'] = _validateWeight(weightController.text);
                        });
                      },
                    ),
                  ),
                  if (_errors['weight'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _errors['weight']!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),


            ],
          ),
          buildNavigationButtons(),

        ],
      ),
    );
  }

  Widget _buildGenderToggle(String gender) {
    final bool isSelected = selectedGender == gender;
    final IconData genderIcon = gender == 'male' ? Icons.male_rounded : Icons.female_rounded;
    
    return GestureDetector(
      onTap: () => setState(() => selectedGender = gender),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF3B82F6) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              genderIcon,
              color: const Color(0xFF111418),
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              gender.capitalize(),
              style: const TextStyle(
                color: const Color(0xFF111418),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildBudgetStep() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          children: [
            const Text(
              "What's your daily budget?",
              style: TextStyle(
                color: const Color(0xFF111418),
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 30),
            ...budgetRanges.map((budget) => Padding(
              padding: const EdgeInsets.only(bottom: 16.0, left: 16, right: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selectedBudgetRange == budget['range']
                        ? const Color(0xFFE5E7EB)
                        : const Color(0xFFF3F4F6),
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: ListTile(
                    onTap: () {
                      setState(() {
                        selectedBudgetRange = budget['range'];
                      });
                    },
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: selectedBudgetRange == budget['range']
                            ? const Color(0xFFE5E7EB)
                            : const Color(0xFF3B82F6).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        budget['icon'] as IconData,
                        color: selectedBudgetRange == budget['range']
                            ? Colors.white
                            : const Color(0xFF3B82F6),
                        size: 24,
                      ),
                    ),
                    title: Text(
                      budget['range'],
                      style: TextStyle(
                        color: const Color(0xFF111418),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      budget['description'],
                      style: TextStyle(
                        color: const Color(0xFF5F6470),
                        fontSize: 14,
                      ),
                    ),
                    trailing: selectedBudgetRange == budget['range']
                        ? Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE5E7EB),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              color: const Color(0xFF111418),
                              size: 20,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
            )).toList(),
          ],
        ),
        buildNavigationButtons(),
      ],
    );
  }

  List<Map<String, dynamic>> _getCalorieRangesBasedOnBMI() {
    try {
      // Calculate BMI with validation
      double height = double.tryParse(heightController.text)! / 100; // Convert cm to m
      double weight = double.tryParse(weightController.text)!;
      int age = int.tryParse(ageController.text) ?? 25;
      
      double bmi = weight / (height * height);
      
      // Base calorie calculation (Mifflin-St Jeor Equation)
      double bmr;
      if (selectedGender == 'male') {
        bmr = (10 * weight) + (6.25 * (height * 100)) - (5 * age) + 5;
      } else {
        bmr = (10 * weight) + (6.25 * (height * 100)) - (5 * age) - 161;
      }
      
      // Activity factor (using moderate activity as default)
      double tdee = bmr * 1.55;
      
      if (bmi < 18.5) {
        // Underweight - Focus on weight gain
        return [
          {
            'range': '${tdee.round()}',
            'description': 'Maintenance',
            'icon': Icons.balance,
            'subtitle': 'Maintain current weight'
          },
          {
            'range': '${(tdee + 300).round()}',
            'description': 'Moderate Gain',
            'icon': Icons.trending_up,
            'subtitle': 'Steady weight gain'
          },
          {
            'range': '${(tdee + 500).round()}',
            'description': 'Bulk',
            'icon': Icons.fitness_center,
            'subtitle': 'Maximum weight gain'
          },
        ];
      } else if (bmi >= 25) {
        // Overweight/Obese - Focus on weight loss
        return [
          {
            'range': '${(tdee - 500).round()}',
            'description': 'Weight Loss',
            'icon': Icons.trending_down,
            'subtitle': 'Steady weight loss'
          },
          {
            'range': '${(tdee - 250).round()}',
            'description': 'Mild Weight Loss',
            'icon': Icons.trending_down,
            'subtitle': 'Gradual weight loss'
          },
          {
            'range': '${tdee.round()}',
            'description': 'Maintenance',
            'icon': Icons.balance,
            'subtitle': 'Maintain current weight'
          },
        ];
      } else {
        // Normal weight - Offer all options
        return [
          {
            'range': '${(tdee - 500).round()}',
            'description': 'Weight Loss',
            'icon': Icons.trending_down,
            'subtitle': 'Calorie deficit for weight loss'
          },
          {
            'range': '${tdee.round()}',
            'description': 'Maintenance',
            'icon': Icons.balance,
            'subtitle': 'Maintain current weight'
          },
          {
            'range': '${(tdee + 300).round()}',
            'description': 'Moderate Gain',
            'icon': Icons.trending_up,
            'subtitle': 'Steady muscle gain'
          },
          {
            'range': '${(tdee + 500).round()}',
            'description': 'Bulk',
            'icon': Icons.fitness_center,
            'subtitle': 'Maximum muscle gain'
          },
        ];
      }
    } catch (e) {
      // Return default ranges if calculation fails
      return [
        {
          'range': '2000',
          'description': 'Maintenance',
          'icon': Icons.balance,
          'subtitle': 'Maintain current weight'
        },
        {
          'range': '1500',
          'description': 'Weight Loss',
          'icon': Icons.trending_down,
          'subtitle': 'Calorie deficit for weight loss'
        },
        {
          'range': '2500',
          'description': 'Weight Gain',
          'icon': Icons.trending_up,
          'subtitle': 'Calorie surplus for weight gain'
        },
      ];
    }
  }

  Widget buildCaloriesStep() {
    final calorieRanges = _getCalorieRangesBasedOnBMI();
    
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          children: [
            const Text(
              "Daily Calorie Target",
              style: TextStyle(
                color: const Color(0xFF111418),
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _getBMIBasedCalorieMessage(),
              style: const TextStyle(
                color: const Color(0xFF5F6470),
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            ...calorieRanges.map((calorie) => Padding(
              padding: const EdgeInsets.only(bottom: 16.0, left: 16, right: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selectedCalorieRange == calorie['range']
                        ? const Color(0xFFE5E7EB)
                        : const Color(0xFFF3F4F6),
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: ListTile(
                    onTap: () {
                      setState(() {
                        selectedCalorieRange = calorie['range'];
                        targetCalories = int.parse(calorie['range']);
                      });
                    },
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: selectedCalorieRange == calorie['range']
                            ? const Color(0xFFE5E7EB)
                            : const Color(0xFF10B981).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        calorie['icon'] as IconData,
                        color: selectedCalorieRange == calorie['range']
                            ? Colors.white
                            : const Color(0xFF10B981),
                        size: 24,
                      ),
                    ),
                    title: Row(
                      children: [
                        Text(
                          calorie['range'],
                          style: const TextStyle(
                            color: const Color(0xFF111418),
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                        const Text(
                          ' kcal',
                          style: TextStyle(
                            color: const Color(0xFF5F6470),
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          calorie['description'],
                          style: const TextStyle(
                            color: const Color(0xFF111418),
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          calorie['subtitle'],
                          style: TextStyle(
                            color: const Color(0xFF5F6470),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    trailing: selectedCalorieRange == calorie['range']
                        ? Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE5E7EB),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              color: const Color(0xFF111418),
                              size: 20,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
            )),
          ],
        ),
        buildNavigationButtons(),
      ],
    );
  }

  String _getBMIBasedCalorieMessage() {
    try {
      double height = double.tryParse(heightController.text)! / 100;
      double weight = double.tryParse(weightController.text)!;
      double bmi = weight / (height * height);

      if (bmi < 18.5) {
        return "Based on your BMI, we recommend a calorie surplus to help you reach a healthy weight";
      } else if (bmi >= 25) {
        return "Based on your BMI, we recommend a calorie deficit to help you reach a healthy weight";
      } else {
        return "Select your daily calorie goal based on your fitness goals";
      }
    } catch (e) {
      return "Select your daily calorie goal based on your fitness goals";
    }
  }

  Widget buildDiseaseStep() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          children: [
            const Text(
              "Any Medical Conditions?",
              style: TextStyle(
                color: const Color(0xFF111418),
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Select all that apply",
              style: TextStyle(
                color: const Color(0xFF5F6470),
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            // Disease Cards
            ...commonDiseases.map((disease) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selectedDiseases.contains(disease)
                        ? const Color(0xFF3B82F6).withOpacity(0.5)
                        : const Color(0xFFF3F4F6),
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        if (disease == 'None') {
                          selectedDiseases = ['None'];
                          showOtherField = false;
                        } else {
                          selectedDiseases.remove('None');
                          if (selectedDiseases.contains(disease)) {
                            selectedDiseases.remove(disease);
                          } else {
                            selectedDiseases.add(disease);
                          }
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: selectedDiseases.contains(disease)
                                  ? const Color(0xFF3B82F6).withOpacity(0.2)
                                  : const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              disease == 'None' ? Icons.check_circle : Icons.medical_services,
                              color: selectedDiseases.contains(disease)
                                  ? const Color(0xFF3B82F6)
                                  : Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              disease,
                              style: TextStyle(
                                color: const Color(0xFF111418),
                                fontSize: 15,
                                fontWeight: selectedDiseases.contains(disease)
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                          if (selectedDiseases.contains(disease))
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF3B82F6).withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check,
                                color: Color(0xFF3B82F6),
                                size: 16,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )).toList(),
            
            // Other option with text field
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: showOtherField
                        ? const Color(0xFF3B82F6).withOpacity(0.5)
                        : const Color(0xFFF3F4F6),
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: Column(
                    children: [
                      InkWell(
                        onTap: () {
                          setState(() {
                            showOtherField = !showOtherField;
                            if (showOtherField) {
                              selectedDiseases.remove('None');
                            }
                          });
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: showOtherField
                                      ? const Color(0xFF3B82F6).withOpacity(0.2)
                                      : const Color(0xFFF3F4F6),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.add_circle_outline,
                                  color: showOtherField
                                      ? const Color(0xFF3B82F6)
                                      : Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Other',
                                  style: TextStyle(
                                    color: const Color(0xFF111418),
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              if (showOtherField)
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF3B82F6).withOpacity(0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check,
                                    color: Color(0xFF3B82F6),
                                    size: 16,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (showOtherField)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFF3B82F6).withOpacity(0.3),
                              ),
                            ),
                            child: TextField(
                              controller: otherDiseaseController,
                              style: const TextStyle(
                                color: const Color(0xFF111418),
                                fontSize: 15,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Enter your condition',
                                hintStyle: TextStyle(
                                  color: const Color(0xFF9AA0A6),
                                  fontSize: 15,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.all(12),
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
        buildNavigationButtons(),
      ],
    );
  }

  Widget buildNavigationButtons() {
    bool canProceed = false;

    // Validate current step
    switch (activeStep) {
      case 0: // Personal Info
        canProceed = ageController.text.isNotEmpty &&
            heightController.text.isNotEmpty &&
            weightController.text.isNotEmpty &&
            _errors['age'] == null &&
            _errors['height'] == null &&
            _errors['weight'] == null;
        break;
      case 1: // Budget
        canProceed = selectedBudgetRange.isNotEmpty;
        break;
      case 2: // Calories
        canProceed = selectedCalorieRange.isNotEmpty;
        break;
      case 3: // Medical Conditions
        canProceed = true; // Always allow completion as medical conditions are optional
        break;
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (activeStep > 0)
            Container(
              child: TextButton.icon(
                onPressed: () => _changePage(activeStep - 1),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: const Color(0xFF111418),
                  size: 20,
                ),
                label: const Text(
                  'Back',
                  style: TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFFE5E7EB),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            )
          else
            const SizedBox(width: 100),
          Container(
            decoration: BoxDecoration(
            ),
            child: TextButton(
              onPressed: canProceed
                  ? () {
                      if (activeStep < 3) {
                        _changePage(activeStep + 1);
                      } else {
                        _handleCompletion();
                      }
                    }
                  : null,
              style: TextButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFF3B82F6).withOpacity(0.5),
                disabledForegroundColor: const Color(0xFF9AA0A6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    activeStep < 3 ? 'Next' : 'Complete',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    activeStep < 3 ? Icons.arrow_forward_rounded : Icons.check_circle,
                    size: 20,
                    color: canProceed ? Colors.white : const Color(0xFF9AA0A6),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          color: const Color(0xFFFAFAFA),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Progress indicator at the top
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Row(
                          children: List.generate(
                            4,
                            (index) => Expanded(
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 2),
                                child: Stack(
                                  children: [
                                    Container(
                                      height: 4,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF3F4F6),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    child: AnimatedContainer(
                                      duration: _animationDuration,
                                      curve: _animationCurve,
                                      height: 4,
                                      width: activeStep >= index
                                          ? MediaQuery.of(context).size.width / 4 - 28
                                          : 0,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFAFAFA),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                    )
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _getStepTitle(activeStep),
                          style: const TextStyle(
                            color: const Color(0xFF111418),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${activeStep + 1}/4',
                            style: const TextStyle(
                              color: Color(0xFF3B82F6),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Existing PageView with updated container decorations
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    buildPersonalInfoStep(),
                    buildBudgetStep(),
                    buildCaloriesStep(),
                    buildDiseaseStep(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getStepTitle(int step) {
    switch (step) {
      case 0:
        return 'Personal Info';
      case 1:
        return 'Budget';
      case 2:
        return 'Calorie Target';
      case 3:
        return 'Medical Conditions';
      default:
        return '';
    }
  }

  Widget _buildMacroChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.3),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // Update the gender selection cards with modern design
  Widget _buildGenderCard(String gender) {
    final bool isSelected = selectedGender == gender;
    final IconData genderIcon = gender == 'male' ? Icons.male_rounded : Icons.female_rounded;
    final List<Color> gradientColors = isSelected
        ? (gender == 'male'
            ? [const Color(0xFF1E3A8A), const Color(0xFF0EA5E9)]
            : [const Color(0xFFF472B6), const Color(0xFFF43F5E)])
        : [const Color(0xFFF3F4F6), const Color(0xFFFAFAFA)];

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedGender = gender),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: const Color(0xFFFAFAFA),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFFE5E7EB)
                  : const Color(0xFFF3F4F6),
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: gradientColors[0].withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [],
          ),
          child: Column(
            children: [
              Icon(
                genderIcon,
                size: 48,
                color: isSelected ? Colors.white : const Color(0xFF5F6470),
              ),
              const SizedBox(height: 12),
              Text(
                gender.capitalize(),
                style: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFF5F6470),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getSecondBudgetValue(String budgetRange) {
    // Handle the case with the "+" format (e.g., "€40+")
    if (budgetRange.contains('+')) {
      // Just return the number before the plus
      return budgetRange.replaceAll(RegExp(r'[^\d]'), '');
    }
    
    // Handle the case with the range format (e.g., "€5-10")
    if (budgetRange.contains('-')) {
      final parts = budgetRange.split('-');
      if (parts.length == 2) {
        return parts[1].replaceAll(RegExp(r'[^\d]'), '');
      }
    }
    
    // Fallback - if format is unexpected, try to extract any numbers or return a default
    try {
      return budgetRange.replaceAll(RegExp(r'[^\d]'), '');
    } catch (e) {
      return '25'; // Default fallback value
    }
  }
}

// Add this extension for string capitalization
extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}
