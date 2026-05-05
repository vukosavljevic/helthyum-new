import 'package:flutter/material.dart';
import 'package:nutrition_main/screens/auth/register_screen.dart';
import 'package:nutrition_main/screens/started_screen.dart';
import '../constants/colors.dart';
import '../constants/app_theme.dart';
import 'auth/login_screen.dart';
import 'dart:ui' as ui;

class OnboardingScreen extends StatefulWidget {
  final bool showLogo;
  
  const OnboardingScreen({
    super.key,
    this.showLogo = true,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, dynamic>> _pages = [
    {
      'title': 'Personalized Meal Plans',
      'description': 'Get custom meal plans tailored to your goals and preferences',
    },
    {
      'title': 'Track Your Progress',
      'description': 'Monitor your nutrition and stay on track with your goals',
    },
    {
      'title': 'Expert Guidance',
      'description': 'Access professional nutrition advice and meal recommendations',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: Color(0xFFFFFFFF),
        child: SafeArea(
          child: Column(
            children: [
              // Logo section
              Expanded(
                flex: 5, // 5/10 of the screen
                child: Center(
                  child: widget.showLogo
                      ? Container(
                          width: 240,
                          height: 240,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAFAFA),
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Image.asset(
                              'assets/logo.png',
                              color: const Color(0xFF3B82F6),
                            ),
                          ),
                        )
                      : const SizedBox(), // Empty when splash logo is shown
                ),
              ),
              
              // Content section (titles and descriptions)
              Expanded(
                flex: 3, // 3/10 of the screen
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() {
                      _currentPage = index;
                    });
                  },
                  itemCount: _pages.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Text(
                            _pages[index]['title'],
                            style: AppText.display(
                              size: 32,
                              weight: FontWeight.w400,
                              color: AppColors.textPrimary,
                              height: 1.1,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            _pages[index]['description'],
                            style: AppText.display(
                              size: 18,
                              weight: FontWeight.w400,
                              color: AppColors.textSecondary,
                              height: 1.3,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              
              // Bottom navigation section
              Padding(
                padding: const EdgeInsets.all(40),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: List.generate(
                        _pages.length,
                        (index) => Container(
                          margin: const EdgeInsets.only(right: 8),
                          height: 8,
                          width: _currentPage == index ? 24 : 8,
                          decoration: BoxDecoration(
                            color: _currentPage == index
                                ? const Color(0xFF3B82F6)
                                : const Color(0xFFE5E7EB),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        if (_currentPage < _pages.length - 1) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        } else {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LoginScreen(),
                            ),
                          );
                        }
                      },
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
                      child: Text(
                        _currentPage < _pages.length - 1 ? 'Next' : 'Get Started',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
