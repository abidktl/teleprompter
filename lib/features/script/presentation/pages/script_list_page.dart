import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:teleprompt/shared/widgets/glass_card.dart';
import 'package:teleprompt/core/theme/app_colors.dart';
import 'package:teleprompt/features/script/presentation/providers/script_provider.dart';
import 'package:teleprompt/features/premium/presentation/providers/subscription_provider.dart';
import 'package:teleprompt/features/premium/presentation/widgets/ad_banner.dart';

class ScriptListPage extends ConsumerWidget {
  const ScriptListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scripts = ref.watch(scriptListProvider);
    final isPremium = ref.watch(premiumProvider);

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverAppBar.large(
                  title: Row(
                    children: [
                      const Text('My Scripts'),
                      if (isPremium) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'PRO',
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  backgroundColor: AppColors.background,
                  actions: [
                    if (!isPremium)
                      TextButton.icon(
                        onPressed: () => context.push('/paywall'),
                        icon: const Icon(Icons.star, color: AppColors.accent, size: 16),
                        label: const Text('GO PRO', style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold)),
                      ),
                    IconButton(
                      icon: const Icon(Icons.settings_outlined),
                      onPressed: () => context.push('/settings'),
                    ),
                  ],
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: scripts.isEmpty
                      ? const SliverFillRemaining(
                          child: Center(
                            child: Text(
                              'No scripts yet. Create one to get started!',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final script = scripts[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Dismissible(
                                  key: Key(script.id.toString()),
                                  direction: DismissDirection.endToStart,
                                  background: Container(
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.only(right: 20),
                                    decoration: BoxDecoration(
                                      color: AppColors.error.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Icon(Icons.delete_outline, color: AppColors.error),
                                  ),
                                  onDismissed: (_) {
                                    ref.read(scriptListProvider.notifier).deleteScript(script.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('${script.title} deleted')),
                                    );
                                  },
                                  child: GlassCard(
                                    onTap: () {
                                      context.push('/editor?id=${script.id}');
                                    },
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 50,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            color: AppColors.primary.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Icon(
                                            Icons.description_outlined,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                script.title,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Modified: ${script.updatedAt.toString().substring(0, 10)}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Icon(
                                          Icons.chevron_right,
                                          color: AppColors.textSecondary,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                            childCount: scripts.length,
                          ),
                        ),
                ),
              ],
            ),
          ),
          if (!isPremium)
            const SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: AdBanner(),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/editor'),
        label: const Text('New Script'),
        icon: const Icon(Icons.add),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
    );
  }
}

