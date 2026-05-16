import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:teleprompt/core/theme/app_colors.dart';
import 'package:teleprompt/features/premium/presentation/providers/subscription_provider.dart';
import 'package:teleprompt/shared/widgets/glass_card.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(premiumProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Premium Status Card
          GlassCard(
            padding: const EdgeInsets.all(20),
            onTap: isPremium ? null : () => context.push('/paywall'),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: isPremium ? AppColors.success.withValues(alpha: 0.2) : AppColors.accent.withValues(alpha: 0.2),
                  child: Icon(
                    isPremium ? Icons.verified_user : Icons.star,
                    color: isPremium ? AppColors.success : AppColors.accent,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isPremium ? 'Pro Member' : 'Upgrade to Pro',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        isPremium ? 'Enjoy your ad-free experience!' : 'Unlock all features and remove ads',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (!isPremium) const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
          ),
          
          const SizedBox(height: 32),
          _buildSectionHeader('Account'),
          _buildSettingsTile(
            icon: Icons.restore,
            title: 'Restore Purchases',
            onTap: () => ref.read(premiumProvider.notifier).restore(),
          ),
          
          const SizedBox(height: 24),
          _buildSectionHeader('General'),
          _buildSettingsTile(
            icon: Icons.info_outline,
            title: 'About Teleprompt',
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'Teleprompt Pro',
                applicationVersion: '1.0.0',
                applicationIcon: const Icon(Icons.stars, color: AppColors.accent),
              );
            },
          ),
          _buildSettingsTile(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy',
            onTap: () {},
          ),
          _buildSettingsTile(
            icon: Icons.description_outlined,
            title: 'Terms of Service',
            onTap: () {},
          ),
          
          const SizedBox(height: 24),
          _buildSectionHeader('Help & Feedback'),
          _buildSettingsTile(
            icon: Icons.mail_outline,
            title: 'Contact Support',
            onTap: () {},
          ),
          _buildSettingsTile(
            icon: Icons.star_outline,
            title: 'Rate App',
            onTap: () {},
          ),
          
          const SizedBox(height: 40),
          const Center(
            child: Text(
              'Version 1.0.0 (Build 1)',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: AppColors.accent,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSettingsTile({required IconData icon, required String title, required VoidCallback onTap}) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textPrimary),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textSecondary),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
    );
  }
}
