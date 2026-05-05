import 'package:flutter/material.dart';
import 'onboarding.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _hideSplash();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _hideSplash() async {
    await Future.delayed(const Duration(milliseconds: 1500));
    if (mounted) {
      await _animationController.forward();
      setState(() {
        _showSplashBackground = false;
      });
    }
  }

  bool _showSplashBackground = true;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Onboarding Screen (without its logo)
        OnboardingScreen(showLogo: false),
        
        // Fading background
        if (_showSplashBackground)
          AnimatedBuilder(
            animation: _fadeAnimation,
            builder: (context, child) {
              return Opacity(
                opacity: _fadeAnimation.value,
                child: Container(
                  color: Color(0xFFFFFFFF),
                ),
              );
            },
          ),
        
        // Logo in same position as onboarding screen
        SafeArea(
          child: Column(
            children: [
              Expanded(
                flex: 7,
                child: Center(
                  child: Container(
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
                  ),
                ),
              ),
              const Spacer(flex: 4), // Space for content and navigation
            ],
          ),
        ),
      ],
    );
  }
} 