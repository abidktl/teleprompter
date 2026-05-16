import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:teleprompt/core/theme/app_colors.dart';
import 'package:teleprompt/shared/widgets/glass_card.dart';
import 'package:teleprompt/features/premium/presentation/providers/subscription_provider.dart';

class PaywallPage extends ConsumerStatefulWidget {
  const PaywallPage({super.key});

  @override
  ConsumerState<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends ConsumerState<PaywallPage> {
  Offerings? _offerings;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchOfferings();
  }

  Future<void> _fetchOfferings() async {
    try {
      final offerings = await Purchases.getOfferings();
      if (mounted) {
        setState(() {
          _offerings = offerings;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1A1A1E), Color(0xFF0F0F12), Color(0xFF2D1B4E)],
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.topLeft,
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        const SizedBox(height: 20),
                        const Icon(Icons.stars_rounded, color: AppColors.accent, size: 80),
                        const SizedBox(height: 24),
                        const Text(
                          'Unlock Pro Features',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Elevate your content creation with professional tools.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
                        ),
                        
                        const SizedBox(height: 40),
                        _buildFeatureRow(Icons.block, 'Remove All Advertisements'),
                        _buildFeatureRow(Icons.tune, 'Unlock Advanced Script Settings'),
                        _buildFeatureRow(Icons.cloud_upload, 'Unlimited Cloud Sync (Coming Soon)'),
                        _buildFeatureRow(Icons.support_agent, 'Priority Premium Support'),
                        
                        const SizedBox(height: 40),
                        
                        if (_isLoading)
                          const CircularProgressIndicator()
                        else if (_offerings?.current != null)
                          ..._offerings!.current!.availablePackages.map((package) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _buildPackageCard(package),
                            );
                          })
                        else
                          const Text('No subscription plans available at the moment.'),
                          
                        const SizedBox(height: 24),
                        TextButton(
                          onPressed: () => ref.read(premiumProvider.notifier).restore(),
                          child: const Text('Restore Purchases', style: TextStyle(color: AppColors.accent)),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppColors.accent, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPackageCard(Package package) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      onTap: () async {
        final success = await ref.read(premiumProvider.notifier).purchase(package);
        if (success && mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                package.storeProduct.title.split('(').first.trim(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                package.storeProduct.description,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
          Text(
            package.storeProduct.priceString,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }
}
