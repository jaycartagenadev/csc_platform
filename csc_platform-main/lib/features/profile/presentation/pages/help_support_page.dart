import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Page for help and support options
class HelpSupportPage extends StatelessWidget {
  const HelpSupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Help & Support'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Search FAQs
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search FAQs...',
                border: InputBorder.none,
                icon: Icon(Icons.search, color: Colors.grey.shade500),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Quick help section
          _buildSectionTitle('Quick Help'),
          const SizedBox(height: 12),
          _buildHelpCard(
            context,
            icon: Icons.play_circle_outline,
            title: 'Getting Started',
            subtitle: 'Learn the basics of CSC Platform',
            onTap: () {},
          ),
          _buildHelpCard(
            context,
            icon: Icons.event_outlined,
            title: 'Event Registration',
            subtitle: 'How to register for events',
            onTap: () {},
          ),
          _buildHelpCard(
            context,
            icon: Icons.how_to_vote_outlined,
            title: 'Voting Guide',
            subtitle: 'How to participate in elections',
            onTap: () {},
          ),
          _buildHelpCard(
            context,
            icon: Icons.folder_outlined,
            title: 'Accessing Files',
            subtitle: 'Download and view documents',
            onTap: () {},
          ),

          const SizedBox(height: 24),

          // FAQs section
          _buildSectionTitle('Frequently Asked Questions'),
          const SizedBox(height: 12),
          _buildFaqItem(
            context,
            question: 'How do I reset my password?',
            answer: 'Go to Profile > Edit Profile > Change Password. Enter your current password and set a new one.',
          ),
          _buildFaqItem(
            context,
            question: 'Why can\'t I vote in an election?',
            answer: 'Elections are only available during the voting period. Make sure the election is active and you haven\'t already voted.',
          ),
          _buildFaqItem(
            context,
            question: 'How do I check in to an event?',
            answer: 'You can check in by scanning the QR code at the event venue or using manual check-in if available.',
          ),
          _buildFaqItem(
            context,
            question: 'Can I access files offline?',
            answer: 'Downloaded files are available offline. Look for the download icon on documents to save them for offline access.',
          ),

          const SizedBox(height: 24),

          // Contact support section
          _buildSectionTitle('Contact Support'),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.1),
                  AppColors.primaryLight.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.headset_mic_outlined,
                  size: 48,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Need more help?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Our support team is here to help you',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.email_outlined),
                        label: const Text('Email'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.chat_outlined),
                        label: const Text('Chat'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // App info
          Center(
            child: Column(
              children: [
                Text(
                  'CSC Platform v1.0.0',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '© 2025 Campus Student Council',
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 12,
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

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildHelpCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primary),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade500,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Colors.grey.shade400,
        ),
      ),
    );
  }

  Widget _buildFaqItem(
    BuildContext context, {
    required String question,
    required String answer,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Text(
          question,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        children: [
          Text(
            answer,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
