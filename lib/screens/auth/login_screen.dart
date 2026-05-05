import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../viewmodels/meal_plan_viewmodel.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';
import '../main_screen.dart';
import '../../services/auth_service.dart';
import '../../widgets/streak_popup.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController(text: 'domagoj@gmail.com');
  final _passwordController = TextEditingController(text: '123123');
  bool _isPasswordVisible = false;
  late final AuthService _authService;
  bool _isLoading = false;


  // Add validation state
  final Map<String, String?> _errors = {
    'email': null,
    'password': null,
  };

  String? _validateEmail(String value) {
    if (value.isEmpty) {
      return 'Email is required';
    }
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  String? _validatePassword(String value) {
    if (value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      _authService = AuthService(prefs);
    });
  }


  // Show loading overlay instead of just a button spinner
  void _showLoadingOverlay() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 60, vertical: 24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  height: 40,
                  width: 40,
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                    strokeWidth: 3,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Logging in...',
                  style: TextStyle(
                    color: Color(0xFF111418),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Preparing your meal plans',
                  style: TextStyle(
                    color: Color(0xFF5F6470),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _login() async {
    // Validate input fields first
    bool isValid = _validateForm();
    if (!isValid) return;
    
    setState(() => _isLoading = true);
    
    // Show loading overlay instead of just a button spinner
    _showLoadingOverlay();
    
    try {
      await _authService.login(_emailController.text, _passwordController.text);
      
      bool isFirstLoginOfDay = await _authService.updateLastLoginAndCheckStreak();
      
      // Get user to determine streak count
      final user = await _authService.getCurrentUser();
      final streakCount = user?.currentStreak ?? 1;
      
      print("LOGIN: First login of day: $isFirstLoginOfDay, Streak count: $streakCount");
      
      // Initialize the MealPlanViewModel here
      final mealPlanViewModel = MealPlanViewModel();
      await mealPlanViewModel.initialize(_authService);
      
      if (mounted) {
        // Close the loading overlay
        Navigator.of(context).pop();
        
        // If it's first login of the day, show streak modal
        if (isFirstLoginOfDay && mounted) {
          // Show the streak popup
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (BuildContext context) {
              return StreakPopup(
                streak: streakCount,
                onClose: () {
                  Navigator.of(context).pop();
                  // Navigate to main screen after streak popup is closed
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MainScreen(
                        viewModel: mealPlanViewModel,
                      ),
                    ),
                  );
                },
              );
            },
          );
        } else {
          // If not first login, just navigate to main screen
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => MainScreen(
                viewModel: mealPlanViewModel,
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        // Close the loading overlay
        Navigator.of(context).pop();
        
        // Show error dialog
        _showErrorDialog(context, e.toString());
        
        // Reset loading state
        setState(() => _isLoading = false);
      }
    }
  }

  // Validate all form fields and return true if valid
  bool _validateForm() {
    final emailError = _validateEmail(_emailController.text);
    final passwordError = _validatePassword(_passwordController.text);
    
    setState(() {
      _errors['email'] = emailError;
      _errors['password'] = passwordError;
    });

    return emailError == null && passwordError == null;
  }

  // New method to show error dialog
  void _showErrorDialog(BuildContext context, String errorMessage) {
    // Convert technical error messages to user-friendly messages
    String userFriendlyMessage = errorMessage;
    
    // Check for specific error messages and provide more user-friendly alternatives
    if (errorMessage.contains("Invalid credentials") || 
        errorMessage.contains("Failed to connect") ||
        errorMessage.contains("Invalid email or password")) {
      userFriendlyMessage = "There is no user with that email or the password is incorrect.";
    } else if (errorMessage.contains("network") || errorMessage.contains("connection")) {
      userFriendlyMessage = "Unable to connect to the server. Please check your internet connection.";
    }
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.red.withOpacity(0.3),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Login Failed',
                  style: TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  userFriendlyMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF5F6470),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.red.withOpacity(0.2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Try Again',
                    style: TextStyle(
                      color: const Color(0xFF111418),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData prefixIcon,
    bool isPassword = false,
    Widget? suffixIcon,
  }) {
    final error = _errors[label.toLowerCase()];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: error != null ? Colors.red.withOpacity(0.5) : Colors.transparent,
            ),
          ),
          child: TextField(
            controller: controller,
            obscureText: isPassword && !_isPasswordVisible,
            style: const TextStyle(color: const Color(0xFF111418)),
            textAlign: TextAlign.start,
            textAlignVertical: TextAlignVertical.center,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: isPassword ? TextInputType.visiblePassword : TextInputType.emailAddress,
            autofillHints: null,
            onChanged: (value) {
              setState(() {
                if (isPassword) {
                  _errors['password'] = _validatePassword(value);
                } else {
                  _errors['email'] = _validateEmail(value);
                }
              });
            },
            decoration: InputDecoration(
              hintText: label,
              hintStyle: TextStyle(
                color: error != null ? Colors.red.withOpacity(0.7) : const Color(0xFF6B7079),
              ),
              prefixIcon: Icon(
                prefixIcon,
                color: error != null ? Colors.red.withOpacity(0.7) : const Color(0xFF6B7079),
              ),
              suffixIcon: suffixIcon,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 20), // Adjust padding if needed
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 16),
            child: Text(
              error,
              style: const TextStyle(
                color: Colors.red,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: Color(0xFFFFFFFF),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Centering the top content
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center, // Centers vertically
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Welcome Back!',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF111418),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Sign in to continue',
                        style: TextStyle(
                          fontSize: 16,
                          color: const Color(0xFF5F6470),
                        ),
                      ),
                      const SizedBox(height: 32),

                      _buildTextField(
                        controller: _emailController,
                        label: 'Email',
                        prefixIcon: Icons.email,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _passwordController,
                        label: 'Password',
                        prefixIcon: Icons.lock,
                        isPassword: true,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isPasswordVisible ? Icons.visibility_off : Icons.visibility,
                            color: _errors['password'] != null
                                ? Colors.red.withOpacity(0.7)
                                : const Color(0xFF6B7079),
                          ),
                          onPressed: () {
                            setState(() {
                              _isPasswordVisible = !_isPasswordVisible;
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ForgotPasswordScreen(),
                              ),
                            );
                          },
                          child: const Text(
                            'Forgot Password?',
                            style: TextStyle(color: const Color(0xFF111418)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Buttons at the bottom
                Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: TextButton(
                        onPressed: _isLoading ? null : _login,
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFF3B82F6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'LOGIN',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          "Don't have an account? ",
                          style: TextStyle(color: const Color(0xFF5F6470)),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const RegisterScreen(),
                              ),
                            );
                          },
                          child: const Text(
                            'Sign Up',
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
              ],
            ),
          ),
        ),
      ),
    );
  }
} 