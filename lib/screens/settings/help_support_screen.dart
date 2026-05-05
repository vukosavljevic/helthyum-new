import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:url_launcher/url_launcher.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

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
                      'Help & Support',
                      style: TextStyle(
                        color: const Color(0xFF111418),
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                _buildInfoSection(context),
                const SizedBox(height: 24),
                _buildSection(
                  'Contact Us',
                  [
                    _buildContactOption(
                      'Email Support',
                      'Get help via email',
                      Icons.email_outlined,
                      () => _showEmailModal(context),
                    ),
                    _buildContactOption(
                      'FAQ',
                      'Frequently asked questions',
                      Icons.help_outline,
                      () => _showFaqModal(context),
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

  Widget _buildInfoSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'About Our Support',
            style: TextStyle(
              color: const Color(0xFF111418),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Welcome to our support center!\n\nWe\'re here to help you make the most of your healthy meal planning journey. Our app is designed to simplify your nutrition planning while saving you valuable time.\n\nWhether you have questions about features, subscriptions, or need technical assistance, our dedicated support team is ready to help.',
            style: TextStyle(
              color: const Color(0xFF5F6470),
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                Icons.access_time,
                size: 16,
                color: const Color(0xFF5F6470),
              ),
              const SizedBox(width: 8),
              Text(
                'Response time: Within 24 hours',
                style: TextStyle(
                  color: const Color(0xFF5F6470),
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.calendar_today,
                size: 16,
                color: const Color(0xFF5F6470),
              ),
              const SizedBox(width: 8),
              Text(
                'Available: Monday - Friday',
                style: TextStyle(
                  color: const Color(0xFF5F6470),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEmailModal(BuildContext context) {
    final TextEditingController subjectController = TextEditingController();
    final TextEditingController messageController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Color(0xFFF3F4F6),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            top: 24,
            left: 24,
            right: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Contact Support',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF111418),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: subjectController,
                style: const TextStyle(color: const Color(0xFF111418)),
                decoration: InputDecoration(
                  hintText: 'Subject',
                  hintStyle: TextStyle(color: const Color(0xFF9AA0A6)),
                  filled: true,
                  fillColor: const Color(0xFFF3F4F6),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: messageController,
                style: const TextStyle(color: const Color(0xFF111418)),
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: 'Your message',
                  hintStyle: TextStyle(color: const Color(0xFF9AA0A6)),
                  filled: true,
                  fillColor: const Color(0xFFF3F4F6),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    // Show quick feedback
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Opening email client...'),
                        duration: Duration(seconds: 1),
                        backgroundColor: Color(0xFF3B82F6),
                      ),
                    );
                    
                    Navigator.pop(context); // Close modal first
                    // Save data from controllers
                    final subject = subjectController.text;
                    final body = messageController.text;
                    
                    // Slight delay to ensure modal is closed
                    Future.delayed(const Duration(milliseconds: 200), () {
                      _sendEmail(
                        context: context,
                        subject: subject,
                        body: body,
                      );
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Send Email'),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  void _showFaqModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Color(0xFFF3F4F6),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFC9CDD3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Frequently Asked Questions',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF111418),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      children: [
                        _buildFaqItem(
                          'What is the main goal of this app?',
                          'Our app is designed to make healthy meal planning simple and efficient.\n\nKey Benefits:\n• Save time on meal planning\n• Maintain a balanced diet easily\n• Track nutritional intake\n• Get personalized recommendations\n\nOur mission is to make healthy eating accessible and sustainable for everyone.',
                        ),
                        _buildFaqItem(
                          'What subscription plans are available?',
                          'Free Plan:\n• Basic meal planning\n• Simple food tracking\n• Essential nutritional information\n\nPremium Plan (€6/month):\n• All free features\n• Advanced meal planning tools\n• Detailed nutrition analytics\n• Premium-only features',
                        ),
                        _buildFaqItem(
                          'What features are included in the Premium plan?',
                          '• Personalized meal recommendations\n• Advanced nutrition tracking and analytics\n• Custom meal plan generation\n• Extensive recipe database\n• Priority customer support\n• Ad-free experience\n• Detailed meal prep guides\n• Smart shopping lists',
                        ),
                        _buildFaqItem(
                          'How do I set my nutrition goals?',
                          '1. Go to the "Profile" tab\n2. Select "Preferences"\n3. Customize your goals for:\n   • Daily calories\n   • Protein intake\n   • Carbohydrates\n   • Fats',
                        ),
                        _buildFaqItem(
                          'Is my data secure?',
                          'Yes, your data security is our top priority!\n\nOur Security Measures:\n• Industry-standard encryption\n• Secure server storage\n• Regular security audits\n• No third-party sharing without consent\n\nYou have full control:\n• Export your data anytime\n• Delete your data permanently\n• Manage privacy settings',
                        ),
                        _buildFaqItem(
                          'How can I get the most out of the app?',
                          '1. Daily Habits:\n   • Set up your nutrition goals\n   • Track meals regularly\n   • Plan meals in advance\n\n2. Use Key Features:\n   • Recipe suggestions\n   • Meal planning tools\n   • Shopping lists\n\n3. Stay Engaged:\n   • Enable notifications\n   • Join our community\n   • Check weekly insights',
                        ),
                        _buildFaqItem(
                          'How do I cancel my subscription?',
                          'To cancel your Premium subscription:\n\niOS Users:\n1. Open the App Store\n2. Tap your profile icon\n3. Select "Subscriptions"\n4. Find our app and tap "Cancel Subscription"\n\nAndroid Users:\n1. Open the Google Play Store\n2. Tap your profile icon\n3. Select "Payments & subscriptions"\n4. Find our app under "Subscriptions"\n5. Tap "Cancel subscription"\n\nNote: Your premium features will remain active until the end of your current billing period.',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFaqItem(String question, String answer) {
    return ExpansionTile(
      title: Text(
        question,
        style: const TextStyle(
          color: const Color(0xFF111418),
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      collapsedIconColor: const Color(0xFF5F6470),
      iconColor: Colors.white,
      tilePadding: const EdgeInsets.symmetric(horizontal: 24.0),
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 24, right: 24, bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: answer.split('\n').map((line) {
              if (line.startsWith('•')) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '• ',
                        style: TextStyle(
                          color: const Color(0xFF5F6470),
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          line.substring(2),
                          style: TextStyle(
                            color: const Color(0xFF5F6470),
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              } else if (line.startsWith('   •')) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4.0, left: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '• ',
                        style: TextStyle(
                          color: const Color(0xFF5F6470),
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          line.substring(5),
                          style: TextStyle(
                            color: const Color(0xFF5F6470),
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              } else if (line.startsWith('1.') || line.startsWith('2.') || line.startsWith('3.')) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: Text(
                    line,
                    style: TextStyle(
                      color: const Color(0xFF5F6470),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                );
              } else if (line.isEmpty) {
                return const SizedBox(height: 8);
              } else {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: Text(
                    line,
                    style: TextStyle(
                      color: const Color(0xFF5F6470),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                );
              }
            }).toList(),
          ),
        ),
      ],
    );
  }

  Future<void> _sendEmail({required BuildContext context, required String subject, required String body}) async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'domagojv2005@gmail.com',
      query: 'subject=$subject&body=$body',
    );
    
    try {
      // Attempt to launch URL with external application mode
      final launched = await launchUrl(
        emailUri,
        mode: LaunchMode.externalApplication,
      );
      
      if (!launched && context.mounted) {
        // Show error message if email client can't be launched
        showDialog(
          context: context,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              backgroundColor: Color(0xFFF3F4F6),
              title: const Text(
                'Error',
                style: TextStyle(color: const Color(0xFF111418)),
              ),
              content: const Text(
                'Could not open email client. Please try again later.',
                style: TextStyle(color: const Color(0xFF5F6470)),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('OK', style: TextStyle(color: Color(0xFF3B82F6))),
                ),
              ],
            );
          },
        );
      }
    } catch (e) {
      // Handle any exceptions
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              backgroundColor: Color(0xFFF3F4F6),
              title: const Text(
                'Error',
                style: TextStyle(color: const Color(0xFF111418)),
              ),
              content: Text(
                'An error occurred: $e',
                style: const TextStyle(color: const Color(0xFF5F6470)),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('OK', style: TextStyle(color: Color(0xFF3B82F6))),
                ),
              ],
            );
          },
        );
      }
    }
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFF3F4F6),
        ),
      ),
      child: TextField(
        style: const TextStyle(color: const Color(0xFF111418)),
        decoration: InputDecoration(
          hintText: 'Search for help',
          hintStyle: TextStyle(color: const Color(0xFF9AA0A6)),
          border: InputBorder.none,
          icon: Icon(
            Icons.search,
            color: const Color(0xFF9AA0A6),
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

  Widget _buildHelpItem(String title, String subtitle, IconData icon) {
    return Container(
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
    );
  }

  Widget _buildContactOption(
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