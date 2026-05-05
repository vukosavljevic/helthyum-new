import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main_screen.dart';
import '../../services/auth_service.dart';
import '../started_screen.dart';
import 'package:country_picker/country_picker.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  late final AuthService _authService;
  bool _isLoading = false;
  String? selectedCountryCode;
  String? selectedCountryName;

  // Add validation state
  final Map<String, String?> _errors = {
    'name': null,
    'email': null,
    'password': null,
    'confirmPassword': null,
    'country': null,
  };

  String? _validateName(String value) {
    if (value.isEmpty) {
      return 'Name is required';
    }
    if (value.length < 2) {
      return 'Name must be at least 2 characters';
    }
    return null;
  }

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

  String? _validateConfirmPassword(String value) {
    if (value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != _passwordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  String? _validateCountry(String? countryCode) {
    if (countryCode == null || countryCode.isEmpty) {
      return 'Please select your country';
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

  Future<void> _register() async {
    // Validate all fields
    final nameError = _validateName(_nameController.text);
    final emailError = _validateEmail(_emailController.text);
    final passwordError = _validatePassword(_passwordController.text);
    final confirmPasswordError = _validateConfirmPassword(_confirmPasswordController.text);
    final countryError = _validateCountry(selectedCountryCode);
    
    setState(() {
      _errors['name'] = nameError;
      _errors['email'] = emailError;
      _errors['password'] = passwordError;
      _errors['confirmPassword'] = confirmPasswordError;
      _errors['country'] = countryError;
    });

    if (nameError != null || emailError != null || 
        passwordError != null || confirmPasswordError != null ||
        countryError != null) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = await _authService.register(
        _nameController.text,
        _emailController.text,
        _passwordController.text,
        selectedCountryName ?? "",
        selectedCountryCode ?? "",
      );
      
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const NSStarted()),
        );
      }
    } catch (e) {
      if (mounted) {
        // Show error in modal dialog instead of in the email field
        _showErrorDialog(context, e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // New method to show error dialog
  void _showErrorDialog(BuildContext context, String errorMessage) {
    // Convert technical error messages to user-friendly messages
    String userFriendlyMessage = errorMessage;
    
    // Check for specific error messages and provide more user-friendly alternatives
    if (errorMessage.contains("email already exists") ||
        errorMessage.contains("already registered") || errorMessage.contains("User already exists")) {
      userFriendlyMessage = "This email is already registered. Please use a different email or try logging in.";
    } else if (errorMessage.contains("network") || errorMessage.contains("connection") || 
               errorMessage.contains("Failed to connect")) {
      userFriendlyMessage = "Unable to connect to the server. Please check your internet connection.";
    } else if (errorMessage.contains("invalid email")) {
      userFriendlyMessage = "Please enter a valid email address.";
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
                  'Registration Failed',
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
            obscureText: isPassword && (label == 'Password' ? !_isPasswordVisible : !_isConfirmPasswordVisible),
            style: const TextStyle(color: const Color(0xFF111418)),
            textAlign: TextAlign.start,
            textAlignVertical: TextAlignVertical.center,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: isPassword 
                ? TextInputType.visiblePassword 
                : (label.toLowerCase() == 'email' 
                    ? TextInputType.emailAddress 
                    : TextInputType.text),
            autofillHints: null,
            onChanged: (value) {
              setState(() {
                switch (label.toLowerCase()) {
                  case 'Username':
                    _errors['name'] = _validateName(value);
                    break;
                  case 'email':
                    _errors['email'] = _validateEmail(value);
                    break;
                  case 'password':
                    _errors['password'] = _validatePassword(value);
                    // Also validate confirm password when password changes
                    if (_confirmPasswordController.text.isNotEmpty) {
                      _errors['confirmPassword'] = _validateConfirmPassword(_confirmPasswordController.text);
                    }
                    break;
                  case 'confirm password':
                    _errors['confirmPassword'] = _validateConfirmPassword(value);
                    break;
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
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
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
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Create Account',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF111418),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Sign up to get started',
                            style: TextStyle(
                              fontSize: 16,
                              color: const Color(0xFF5F6470),
                            ),
                          ),
                          const SizedBox(height: 40),

                          // Name field
                          _buildTextField(
                            controller: _nameController,
                            label: 'Username',
                            prefixIcon: Icons.person,
                          ),
                          const SizedBox(height: 16),

                          // Country Selection
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3F4F6),
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                    color: _errors['country'] != null ? Colors.red.withOpacity(0.5) : Colors.transparent,
                                  ),
                                ),
                                child: InkWell(
                                  onTap: () {
                                    showCountryPicker(
                                      context: context,
                                      showPhoneCode: false,
                                      countryListTheme: CountryListThemeData(
                                        backgroundColor: Color(0xFFF3F4F6),
                                        textStyle: const TextStyle(color: const Color(0xFF111418)),
                                        searchTextStyle: const TextStyle(color: const Color(0xFF111418)),
                                        bottomSheetHeight: 500,
                                        borderRadius: const BorderRadius.only(
                                          topLeft: Radius.circular(20.0),
                                          topRight: Radius.circular(20.0),
                                        ),
                                        inputDecoration: InputDecoration(
                                          hintText: 'Search country',
                                          hintStyle: TextStyle(color: const Color(0xFF9AA0A6)),
                                          prefixIcon: const Icon(Icons.search, color: const Color(0xFF111418)),
                                          filled: true,
                                          fillColor: const Color(0xFFF3F4F6),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(12),
                                            borderSide: BorderSide.none,
                                          ),
                                        ),
                                      ),
                                      onSelect: (Country country) {
                                        setState(() {
                                          selectedCountryCode = country.countryCode;
                                          selectedCountryName = country.name;
                                          _errors['country'] = null;
                                        });
                                      },
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.location_on,
                                          color: _errors['country'] != null ? Colors.red.withOpacity(0.7) : const Color(0xFF6B7079),
                                        ),
                                        const SizedBox(width: 12),
                                        if (selectedCountryCode != null) ...[
                                          Text(
                                            getCountryFlag(selectedCountryCode!),
                                            style: const TextStyle(fontSize: 24),
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        Expanded(
                                          child: Text(
                                            selectedCountryName ?? 'Select your country',
                                            style: TextStyle(
                                              color: selectedCountryName != null
                                                  ? Colors.white
                                                  : const Color(0xFF6B7079),
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                        Icon(
                                          Icons.arrow_drop_down,
                                          color: _errors['country'] != null ? Colors.red.withOpacity(0.7) : const Color(0xFF6B7079),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (_errors['country'] != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8, left: 16),
                                  child: Text(
                                    _errors['country']!,
                                    style: const TextStyle(
                                      color: Colors.red,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Email field
                          _buildTextField(
                            controller: _emailController,
                            label: 'Email',
                            prefixIcon: Icons.email,
                          ),
                          const SizedBox(height: 16),

                          // Password field
                          _buildTextField(
                            controller: _passwordController,
                            label: 'Password',
                            prefixIcon: Icons.lock,
                            isPassword: true,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _isPasswordVisible ? Icons.visibility_off : Icons.visibility,
                                color: _errors['password'] != null ? Colors.red.withOpacity(0.7) : const Color(0xFF6B7079),
                              ),
                              onPressed: () {
                                setState(() {
                                  _isPasswordVisible = !_isPasswordVisible;
                                });
                              },
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Confirm Password field
                          _buildTextField(
                            controller: _confirmPasswordController,
                            label: 'Confirm Password',
                            prefixIcon: Icons.lock,
                            isPassword: true,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _isConfirmPasswordVisible ? Icons.visibility_off : Icons.visibility,
                                color: _errors['confirmPassword'] != null ? Colors.red.withOpacity(0.7) : const Color(0xFF6B7079),
                              ),
                              onPressed: () {
                                setState(() {
                                  _isConfirmPasswordVisible = !_isConfirmPasswordVisible;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Fixed bottom section with buttons
                Column(
                  children: [
                    const SizedBox(height: 32),
                    // Sign Up button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: TextButton(
                        onPressed: _isLoading ? null : _register,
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
                        child: _isLoading
                            ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                            : const Text(
                          'SIGN UP',
                          style: TextStyle(
                            color: const Color(0xFF111418),
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Sign In link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Already have an account? ',
                          style: TextStyle(color: const Color(0xFF5F6470)),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          child: const Text(
                            'Sign In',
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

  String getCountryFlag(String countryCode) {
    final flag = countryCode.toUpperCase().replaceAllMapped(
      RegExp(r'[A-Z]'),
      (match) => String.fromCharCode(match.group(0)!.codeUnitAt(0) + 127397),
    );
    return flag;
  }
} 