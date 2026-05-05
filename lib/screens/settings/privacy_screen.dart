import 'package:flutter/material.dart';
import 'dart:ui';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFFFFFF),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back,
                        color: const Color(0xFF111418),
                      ),
                    ),
                    const Text(
                      'Privacy',
                      style: TextStyle(
                        color: const Color(0xFF111418),
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Header Section
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF3B82F6).withOpacity(0.2),
                        const Color(0xFF3B82F6).withOpacity(0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF3B82F6).withOpacity(0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF3B82F6).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.shield_outlined,
                          color: const Color(0xFF3B82F6),
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Your Privacy Matters',
                        style: TextStyle(
                          color: const Color(0xFF111418),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'We\'re committed to protecting your personal information and being transparent about how we use it.',
                        style: TextStyle(
                          color: const Color(0xFF5F6470),
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                _buildSection(
                  'Data We Collect',
                  Icons.folder_outlined,
                  const Color(0xFF3B82F6),
                  'Information you provide when using our services, including account details and preferences.',
                  [
                    'Account information',
                    'Profile details',
                    'Usage preferences',
                    'Meal plans and history',
                    'Device information',
                  ],
                ),
                const SizedBox(height: 24),
                _buildSection(
                  'How We Use Your Data',
                  Icons.analytics_outlined,
                  const Color(0xFF10B981),
                  'We use your data to improve our services, personalize your experience, and maintain security.',
                  [
                    'Personalize your experience',
                    'Improve our services',
                    'Send important updates',
                    'Maintain account security',
                    'Provide customer support',
                  ],
                ),
                const SizedBox(height: 24),
                _buildSection(
                  'Data Sharing',
                  Icons.share_outlined,
                  const Color(0xFFF59E0B),
                  'We never sell your personal data. Sharing occurs only with your consent or as required by law.',
                  [
                    'With your explicit consent',
                    'For legal requirements',
                    'With service providers',
                    'For app functionality',
                  ],
                ),
                const SizedBox(height: 24),
                _buildSection(
                  'Security Measures',
                  Icons.security_outlined,
                  const Color(0xFFEF4444),
                  'We employ industry-standard security measures to protect your information.',
                  [
                    'Encryption in transit',
                    'Secure data storage',
                    'Regular security audits',
                    'Access controls',
                    'Continuous monitoring',
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSection(
    String title,
    IconData icon,
    Color color,
    String description,
    List<String> items,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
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
                style: const TextStyle(
                  color: const Color(0xFF111418),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: TextStyle(
              color: const Color(0xFF5F6470),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),
          ...items.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: color.withOpacity(0.7),
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  item,
                  style: TextStyle(
                    color: const Color(0xFF5F6470),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }
} 