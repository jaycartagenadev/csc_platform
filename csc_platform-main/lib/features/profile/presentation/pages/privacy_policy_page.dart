import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Page for displaying privacy policy
class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Privacy Policy'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary,
                  AppColors.primaryDark,
                ],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.privacy_tip_outlined,
                  size: 48,
                  color: Colors.white,
                ),
                SizedBox(height: 12),
                Text(
                  'Your Privacy Matters',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Last updated: December 2025',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Sections
          _buildSection(
            title: '1. Information We Collect',
            content: '''
We collect information you provide directly to us, such as:
• Account information (name, email, student ID)
• Profile information (phone number, profile picture)
• Event attendance and participation data
• Voting records (anonymized)
• App usage data and preferences

We automatically collect certain information when you use the app, including device information, usage statistics, and error logs.''',
          ),

          _buildSection(
            title: '2. How We Use Your Information',
            content: '''
We use the information we collect to:
• Provide, maintain, and improve our services
• Process event registrations and attendance
• Facilitate voting in elections
• Send you notifications about events and announcements
• Respond to your comments and questions
• Monitor and analyze usage patterns''',
          ),

          _buildSection(
            title: '3. Information Sharing',
            content: '''
We do not sell, trade, or rent your personal information to third parties. We may share your information only in the following circumstances:
• With your consent
• To comply with legal obligations
• To protect the rights and safety of the CSC and its members
• With service providers who assist in our operations''',
          ),

          _buildSection(
            title: '4. Data Security',
            content: '''
We implement appropriate technical and organizational measures to protect your personal information against unauthorized access, alteration, disclosure, or destruction. This includes:
• Encryption of data in transit and at rest
• Regular security assessments
• Access controls and authentication
• Secure data storage practices''',
          ),

          _buildSection(
            title: '5. Your Rights',
            content: '''
You have the right to:
• Access your personal information
• Correct inaccurate data
• Request deletion of your data
• Opt-out of certain communications
• Export your data in a portable format

To exercise these rights, please contact our support team.''',
          ),

          _buildSection(
            title: '6. Data Retention',
            content: '''
We retain your personal information for as long as your account is active or as needed to provide you services. We may retain certain information as required by law or for legitimate business purposes.''',
          ),

          _buildSection(
            title: '7. Children\'s Privacy',
            content: '''
Our services are intended for university students and staff. We do not knowingly collect personal information from children under 13 years of age.''',
          ),

          _buildSection(
            title: '8. Changes to This Policy',
            content: '''
We may update this privacy policy from time to time. We will notify you of any changes by posting the new policy on this page and updating the "Last updated" date.''',
          ),

          _buildSection(
            title: '9. Contact Us',
            content: '''
If you have any questions about this Privacy Policy, please contact us:
• Email: privacy@cscplatform.edu
• Address: Campus Student Council Office
• Phone: (123) 456-7890''',
          ),

          const SizedBox(height: 24),

          // Consent acknowledgment
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle, color: AppColors.success),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'By using CSC Platform, you agree to this Privacy Policy.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required String content,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content.trim(),
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
