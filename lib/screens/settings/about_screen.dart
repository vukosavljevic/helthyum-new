import 'package:flutter/material.dart';
import 'dart:ui';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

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
                      'About',
                      style: TextStyle(
                        color: const Color(0xFF111418),
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              const Color(0xFF3B82F6).withOpacity(0.2),
                              const Color(0xFF3B82F6).withOpacity(0.1),
                            ],
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF3B82F6).withOpacity(0.2),
                          ),
                        ),
                        child: const Icon(
                          Icons.restaurant_menu,
                          color: Color(0xFF3B82F6),
                          size: 48,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'NutritionApp',
                        style: TextStyle(
                          color: const Color(0xFF111418),
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Version 1.0.0',
                        style: TextStyle(
                          color: const Color(0xFF5F6470),
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 48),
                _buildSection(
                  'App Info',
                  [
                    _buildInfoItem(
                      'Terms of Service',
                      'Read our terms and conditions',
                      Icons.description_outlined,
                      () {},
                    ),
                    _buildInfoItem(
                      'Privacy Policy',
                      'Learn about your privacy',
                      Icons.privacy_tip_outlined,
                      () {},
                    ),
                    _buildInfoItem(
                      'Licenses',
                      'Third-party licenses',
                      Icons.article_outlined,
                      () {},
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _buildSection(
                  'Connect',
                  [
                    _buildInfoItem(
                      'Rate Us',
                      'Share your feedback',
                      Icons.star_outline,
                      () {},
                    ),
                    _buildInfoItem(
                      'Follow Us',
                      'Stay updated on social media',
                      Icons.people_outline,
                      () {},
                    ),
                    _buildInfoItem(
                      'Share App',
                      'Spread the word',
                      Icons.share_outlined,
                      () {},
                    ),
                  ],
                ),
                const SizedBox(height: 48),
                Center(
                  child: Text(
                    '© 2024 NutritionApp. All rights reserved.',
                    style: TextStyle(
                      color: const Color(0xFF9AA0A6),
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: const Color(0xFF111418),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ...children,
      ],
    );
  }

  Widget _buildInfoItem(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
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
                color: const Color(0xFF3B82F6).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: const Color(0xFF3B82F6),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: const Color(0xFF111418),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: const Color(0xFF5F6470),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: const Color(0xFF9AA0A6),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
} 