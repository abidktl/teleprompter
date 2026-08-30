import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:teleprompt/core/theme/app_colors.dart';
import 'package:teleprompt/features/premium/presentation/providers/subscription_provider.dart';
import 'package:teleprompt/shared/widgets/glass_card.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(premiumProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Premium Status Card
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isPremium 
                  ? [AppColors.success.withValues(alpha: 0.2), AppColors.success.withValues(alpha: 0.05)]
                  : [AppColors.accent.withValues(alpha: 0.3), AppColors.accent.withValues(alpha: 0.05)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isPremium 
                  ? AppColors.success.withValues(alpha: 0.3)
                  : AppColors.accent.withValues(alpha: 0.3),
              ),
              boxShadow: [
                BoxShadow(
                  color: isPremium 
                    ? AppColors.success.withValues(alpha: 0.1)
                    : AppColors.accent.withValues(alpha: 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 5),
                )
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: isPremium ? null : () => context.push('/paywall'),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isPremium ? AppColors.success.withValues(alpha: 0.2) : AppColors.accent.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isPremium ? Icons.verified_user : Icons.star,
                          color: isPremium ? AppColors.success : AppColors.accent,
                          size: 28,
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
                            const SizedBox(height: 4),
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
              ),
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
            onTap: () => _launchUrl('https://yourdomain.com/privacy'),
          ),
          _buildSettingsTile(
            icon: Icons.description_outlined,
            title: 'Terms of Service',
            onTap: () => _launchUrl('https://yourdomain.com/terms'),
          ),

          const SizedBox(height: 24),
          _buildSectionHeader('Help & Feedback'),
          _buildSettingsTile(
            icon: Icons.mail_outline,
            title: 'Contact Support',
            onTap: () => _launchUrl('mailto:support@yourdomain.com'),
          ),
          _buildSettingsTile(
            icon: Icons.star_outline,
            title: 'Rate App',
            onTap: () => _launchUrl('https://play.google.com/store/apps/details?id=com.yourdomain.teleprompt'),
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

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _buildSettingsTile({required IconData icon, required String title, required VoidCallback onTap}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textPrimary.withValues(alpha: 0.05)),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.accent, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textSecondary),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
