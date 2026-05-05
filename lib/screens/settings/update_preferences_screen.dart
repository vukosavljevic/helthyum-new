import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/auth_service.dart';
import '../../models/user.dart';

class UpdatePreferencesScreen extends StatefulWidget {
  const UpdatePreferencesScreen({super.key});

  @override
  State<UpdatePreferencesScreen> createState() => _UpdatePreferencesScreenState();
}

class _UpdatePreferencesScreenState extends State<UpdatePreferencesScreen> {
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _budgetController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  
  // Dietary preferences
  bool _isVegetarian = false;
  bool _isVegan = false;
  bool _isPescatarian = false;
  
  // Allergies/restrictions
  List<String> _selectedAllergies = [];
  final TextEditingController _customAllergyController = TextEditingController();
  
  // Meal preferences
  bool _isLowCarb = false;
  bool _isHighProtein = false;
  bool _isGlutenFree = false;
  
  bool _isLoading = true;
  bool _isSaving = false;
  late final AuthService _authService;
  User? _user;
  
  final List<String> _availableAllergies = [
    'Nuts',
    'Dairy',
    'Seafood',
    'Eggs',
    'Soy',
    'Gluten',
    'Shellfish',
    'Wheat',
  ];

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    final prefs = await SharedPreferences.getInstance();
    _authService = AuthService(prefs);
    await _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      setState(() {
        _isLoading = true;
      });
      
      // Get user data from the auth service
      final user = await _authService.getUserProfile();
      
      if (user != null) {
        // Set the initial values based on current user data
        _heightController.text = user.height?.toString() ?? '175';
        _weightController.text = user.weight?.toString() ?? '68';
        _ageController.text = user.age?.toString() ?? '30';
        
        if (user.settings != null) {
          _budgetController.text = user.settings!.dailyBudget.toString();
          
          // Check dietary preferences
          _isVegetarian = user.settings!.dietaryPreferences.contains('Vegetarian');
          _isVegan = user.settings!.dietaryPreferences.contains('Vegan');
          _isPescatarian = user.settings!.dietaryPreferences.contains('Pescatarian');
          
          // Check dietary restrictions (allergies)
          _selectedAllergies = user.settings!.dietaryRestrictions.where(
            (restriction) => _availableAllergies.contains(restriction)
          ).toList();
          
          // Add any custom allergies that aren't in our predefined list
          for (final restriction in user.settings!.dietaryRestrictions) {
            if (!_availableAllergies.contains(restriction) && !_selectedAllergies.contains(restriction)) {
              _selectedAllergies.add(restriction);
            }
          }
          
          // Check meal preferences
          _isLowCarb = user.settings!.dietaryPreferences.contains('Low Carb');
          _isHighProtein = user.settings!.dietaryPreferences.contains('High Protein');
          _isGlutenFree = user.settings!.dietaryPreferences.contains('Gluten Free');
        }
        
        setState(() {
          _user = user;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading user data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _savePreferences() async {
    try {
      setState(() {
        _isSaving = true;
      });
      
      // Prepare dietary preferences
      List<String> dietaryPreferences = [];
      if (_isVegetarian) dietaryPreferences.add('Vegetarian');
      if (_isVegan) dietaryPreferences.add('Vegan');
      if (_isPescatarian) dietaryPreferences.add('Pescatarian');
      if (_isLowCarb) dietaryPreferences.add('Low Carb');
      if (_isHighProtein) dietaryPreferences.add('High Protein');
      if (_isGlutenFree) dietaryPreferences.add('Gluten Free');
      
      // Prepare user settings
      final settings = {
        'dailyCalorieGoal': _user?.settings?.dailyCalorieGoal ?? 2000,
        'weeklyWeightGoal': _user?.settings?.weeklyWeightGoal ?? 0,
        'country': _user?.settings?.country ?? 'Croatia',
        'countryCode': _user?.settings?.countryCode ?? 'HR',
        'defaultTown': _user?.settings?.defaultTown ?? 'Zagreb',
        'dailyBudget': _budgetController.text,
        'dietaryPreferences': dietaryPreferences,
        'dietaryRestrictions': _selectedAllergies,
      };
      
      // Try to update personal profile first, then settings
      bool profileUpdateSuccess = true;
      try {
        // Validate input values before sending to API
        String ageText = _ageController.text.trim();
        String heightText = _heightController.text.trim();
        String weightText = _weightController.text.trim();
        
        // Make sure values are not empty and contain only digits
        if (ageText.isEmpty || heightText.isEmpty || weightText.isEmpty) {
          throw Exception('Please fill in all personal details fields');
        }
        
        // Make sure values can be parsed as numbers
        int? age = int.tryParse(ageText);
        int? height = int.tryParse(heightText);
        int? weight = int.tryParse(weightText);
        
        if (age == null || height == null || weight == null) {
          throw Exception('Personal details must be valid numbers');
        }
        
        // Update user profile (height, weight, age)
        await _authService.updateUserProfile(
          ageText,
          heightText,
          weightText,
        );
      } catch (e) {
        print('Error updating profile: $e');
        profileUpdateSuccess = false;
      }
      
      // Update user settings even if profile update failed
      await _authService.updateUserSettings(settings);
      
      // Reload user data to get the updated values
      await _loadUserData();
      
      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(profileUpdateSuccess 
              ? 'Preferences updated successfully!' 
              : 'Preferences updated partially. Profile update failed.'),
            backgroundColor: profileUpdateSuccess ? Colors.green : Colors.orange,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } catch (e) {
      print('Error saving preferences: $e');
      
      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating preferences: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _addCustomAllergy() {
    final allergy = _customAllergyController.text.trim();
    if (allergy.isNotEmpty && !_selectedAllergies.contains(allergy)) {
      setState(() {
        _selectedAllergies.add(allergy);
        _customAllergyController.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Color(0xFFFFFFFF),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: const Color(0xFF3B82F6),
              ),
              SizedBox(height: 16),
              Text(
                'Loading preferences...',
                style: TextStyle(
                  color: const Color(0xFF111418),
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    return Scaffold(
      backgroundColor: Color(0xFFFFFFFF),
      appBar: AppBar(
        backgroundColor: Color(0xFFFFFFFF),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: const Color(0xFF111418)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Your Preferences',
          style: TextStyle(
            color: const Color(0xFF111418),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          _isSaving 
            ? Padding(
                padding: const EdgeInsets.all(8.0),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: const Color(0xFF111418),
                      strokeWidth: 2,
                    ),
                  ),
                ),
              )
            : TextButton(
                onPressed: _savePreferences,
                child: Text(
                  'Save',
                  style: TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Personal Details Card
              _buildCard(
                title: 'Personal Details',
                icon: Icons.person,
                color: const Color(0xFF3B82F6),
                child: Column(
                  children: [
                    // Age Field
                    _buildInputField(
                      label: 'Age',
                      controller: _ageController,
                      unit: 'years',
                      keyboardType: TextInputType.number,
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Height Field
                    _buildInputField(
                      label: 'Height',
                      controller: _heightController,
                      unit: 'cm',
                      keyboardType: TextInputType.number,
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Weight Field
                    _buildInputField(
                      label: 'Weight',
                      controller: _weightController,
                      unit: 'kg',
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Budget Preference Card
              _buildCard(
                title: 'Budget Preference',
                icon: Icons.account_balance_wallet,
                color: const Color(0xFF10B981),
                child: _buildInputField(
                  label: 'Daily Budget',
                  controller: _budgetController,
                  unit: (_user?.settings?.country == 'Croatia' || _user?.settings?.countryCode == 'HR') ? 'EUR' : 'USD',
                  keyboardType: TextInputType.number,
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Dietary Preferences Card
              _buildCard(
                title: 'Dietary Preferences',
                icon: Icons.restaurant_menu,
                color: const Color(0xFFF59E0B),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Diet Type
                    _buildToggleOption(
                      title: 'Vegetarian',
                      subtitle: 'No meat or fish',
                      value: _isVegetarian,
                      onChanged: (value) {
                        setState(() {
                          _isVegetarian = value;
                          // If turning on vegetarian, turn off pescatarian as they're exclusive
                          if (value && _isPescatarian) {
                            _isPescatarian = false;
                          }
                          // If turning on vegetarian, turn off vegan (as vegan includes vegetarian)
                          if (!value && _isVegan) {
                            _isVegan = false;
                          }
                        });
                      },
                    ),
                    
                    const SizedBox(height: 12),
                    
                    _buildToggleOption(
                      title: 'Vegan',
                      subtitle: 'No animal products',
                      value: _isVegan,
                      onChanged: (value) {
                        setState(() {
                          _isVegan = value;
                          // If turning on vegan, turn on vegetarian and off pescatarian
                          if (value) {
                            _isVegetarian = true;
                            _isPescatarian = false;
                          }
                        });
                      },
                    ),
                    
                    const SizedBox(height: 12),
                    
                    _buildToggleOption(
                      title: 'Pescatarian',
                      subtitle: 'Fish but no meat',
                      value: _isPescatarian,
                      onChanged: (value) {
                        setState(() {
                          _isPescatarian = value;
                          // If turning on pescatarian, turn off vegetarian and vegan
                          if (value) {
                            _isVegetarian = false;
                            _isVegan = false;
                          }
                        });
                      },
                    ),
                    
                    const Divider(color: const Color(0xFFC9CDD3), height: 32),
                    
                    // Meal Preferences Section
                    Text(
                      'Nutrition Focus',
                      style: TextStyle(
                        color: const Color(0xDD111418),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Low Carb Toggle
                    _buildToggleOption(
                      title: 'Low Carb',
                      subtitle: 'Reduced carbohydrates',
                      value: _isLowCarb,
                      onChanged: (value) {
                        setState(() {
                          _isLowCarb = value;
                        });
                      },
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // High Protein Toggle
                    _buildToggleOption(
                      title: 'High Protein',
                      subtitle: 'Emphasis on protein-rich foods',
                      value: _isHighProtein,
                      onChanged: (value) {
                        setState(() {
                          _isHighProtein = value;
                        });
                      },
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Gluten Free Toggle
                    _buildToggleOption(
                      title: 'Gluten Free',
                      subtitle: 'No gluten-containing ingredients',
                      value: _isGlutenFree,
                      onChanged: (value) {
                        setState(() {
                          _isGlutenFree = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Allergies Card
              _buildCard(
                title: 'Dietary Restrictions & Allergies',
                icon: Icons.health_and_safety,
                color: const Color(0xFFEF4444),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select all that apply:',
                      style: TextStyle(
                        color: const Color(0xCC111418),
                        fontSize: 14,
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Allergies Chips
                    Wrap(
                      spacing: 10,
                      runSpacing: 12,
                      children: _availableAllergies.map((allergy) {
                        final isSelected = _selectedAllergies.contains(allergy);
                        
                        return _buildWhiteAllergyChip(
                          allergy: allergy, 
                          isSelected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedAllergies.add(allergy);
                              } else {
                                _selectedAllergies.remove(allergy);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Custom allergies section
                    Text(
                      'Your added restrictions:',
                      style: TextStyle(
                        color: const Color(0xCC111418),
                        fontSize: 14,
                      ),
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Custom allergies display
                    _selectedAllergies.where((allergy) => !_availableAllergies.contains(allergy)).isEmpty
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: _buildNoneChip(),
                      )
                    : Wrap(
                        spacing: 10,
                        runSpacing: 12,
                        children: _selectedAllergies
                            .where((allergy) => !_availableAllergies.contains(allergy))
                            .map((customAllergy) {
                          return _buildWhiteAllergyChip(
                            allergy: customAllergy, 
                            isSelected: true,
                            isCustom: true,
                            onSelected: (selected) {
                              if (!selected) {
                                setState(() {
                                  _selectedAllergies.remove(customAllergy);
                                });
                              }
                            },
                          );
                        }).toList(),
                      ),
                    
                    const SizedBox(height: 16),
                    
                    // Add custom allergy field
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _customAllergyController,
                            style: TextStyle(color: const Color(0xFF111418)),
                            decoration: InputDecoration(
                              hintText: 'Add custom restriction',
                              hintStyle: TextStyle(color: const Color(0xFF9AA0A6)),
                              filled: true,
                              fillColor: const Color(0xFFF5F6F8),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444).withOpacity(0.7),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: IconButton(
                            onPressed: _addCustomAllergy,
                            icon: Icon(
                              Icons.add,
                              color: const Color(0xFF111418),
                            ),
                            padding: EdgeInsets.all(14),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildCard({
    required String title,
    required IconData icon,
    required Color color,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A2234),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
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
                const SizedBox(width: 12),
                Text(
                  title,
                  style: TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          
          // Card content
          Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ],
      ),
    );
  }
  
  Widget _buildWhiteAllergyChip({
    required String allergy, 
    required bool isSelected,
    bool isCustom = false,
    required Function(bool) onSelected,
  }) {
    return FilterChip(
      selected: isSelected,
      showCheckmark: false,
      label: Text(
        allergy,
        style: TextStyle(
          color: const Color(0xFF111418),
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      backgroundColor: Color(0xFFF3F4F6),
      selectedColor: const Color(0xFF3B82F6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(50),
        side: BorderSide(
          color: isSelected ? const Color(0xFF3B82F6) : const Color(0xFF9AA0A6),
          width: 1,
        ),
      ),
      onSelected: onSelected,
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    );
  }
  
  Widget _buildNoneChip() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(
          color: const Color(0xFF9AA0A6),
          width: 1,
        ),
      ),
      child: Text(
        'None',
        style: TextStyle(
          color: const Color(0xFF111418),
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
  
  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    required String unit,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFF3F4F6),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              color: const Color(0xCC111418),
              fontSize: 16,
            ),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: const Color(0xFF111418),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: '0',
                hintStyle: TextStyle(
                  color: const Color(0xFFC9CDD3),
                  fontSize: 18,
                ),
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
            ),
          ),
          SizedBox(width: 8),
          Text(
            unit,
            style: TextStyle(
              color: const Color(0xFF9AA0A6),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildToggleOption({
    required String title,
    String? subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: value 
            ? Colors.white.withOpacity(0.12)
            : Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: value 
              ? const Color(0xFF3B82F6).withOpacity(0.5)
              : Colors.transparent,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 16,
                    fontWeight: value ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: const Color(0xFF6B7079),
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFF3B82F6),
            activeTrackColor: const Color(0xFF3B82F6).withOpacity(0.3),
            inactiveThumbColor: const Color(0xCC111418),
            inactiveTrackColor: const Color(0xFFF3F4F6),
          ),
        ],
      ),
    );
  }
  
  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    _budgetController.dispose();
    _ageController.dispose();
    _customAllergyController.dispose();
    super.dispose();
  }
} 