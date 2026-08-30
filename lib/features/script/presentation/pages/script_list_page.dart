import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_selector/file_selector.dart';
import 'package:teleprompt/core/theme/app_colors.dart';
import 'package:teleprompt/features/script/data/models/script_model.dart';
import 'package:teleprompt/features/script/presentation/providers/script_provider.dart';
import 'package:teleprompt/features/premium/presentation/providers/subscription_provider.dart';
import 'package:teleprompt/features/premium/presentation/widgets/ad_banner.dart';

class ScriptListPage extends ConsumerStatefulWidget {
  const ScriptListPage({super.key});

  @override
  ConsumerState<ScriptListPage> createState() => _ScriptListPageState();
}

class _ScriptListPageState extends ConsumerState<ScriptListPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _handleImport() async {
    try {
      const XTypeGroup typeGroup = XTypeGroup(
        label: 'Text documents',
        extensions: <String>['txt', 'md'],
      );
      final XFile? file = await openFile(acceptedTypeGroups: <XTypeGroup>[typeGroup]);

      if (file != null) {
        final content = await file.readAsString();
        final fileName = file.name;
        
        final title = fileName.replaceAll(RegExp(r'\.(txt|md)$'), '');

        final newScript = ScriptModel()
          ..title = title
          ..content = content
          ..updatedAt = DateTime.now();

        final scriptId = await ref.read(scriptListProvider.notifier).addScript(newScript);
        if (mounted) {
          context.push('/editor?id=$scriptId');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to import file')),
        );
      }
    }
  }

  void _scrollToRecent() {
    // Assuming the "Recent Scripts" header is roughly around offset 300
    // We can just animate the scroll controller to the max extent or a specific offset.
    _scrollController.animateTo(
      350.0, 
      duration: const Duration(milliseconds: 500), 
      curve: Curves.easeInOut,
    );
  }

  void _showTemplates() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerHigh,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Script Templates',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 24),
              _buildTemplateTile(
                icon: Icons.play_arrow,
                title: 'YouTube Intro',
                description: 'Hook, intro, and call to action.',
                onTap: () => _createFromTemplate(
                  'YouTube Intro',
                  'Hey everyone, welcome back to the channel! Today we are talking about...\n\nBefore we dive in, make sure to hit that subscribe button.\n\nLet\'s get started!',
                ),
              ),
              _buildTemplateTile(
                icon: Icons.trending_up,
                title: 'Sales Pitch',
                description: 'Problem, solution, and urgency.',
                onTap: () => _createFromTemplate(
                  'Sales Pitch',
                  'Are you struggling with [Problem]?\n\nIntroducing [Product/Service]. It is designed to help you achieve [Result].\n\nAct now and get a special discount at the link below!',
                ),
              ),
              _buildTemplateTile(
                icon: Icons.present_to_all,
                title: 'Webinar Opening',
                description: 'Welcome and agenda setting.',
                onTap: () => _createFromTemplate(
                  'Webinar Opening',
                  'Hello and welcome to today\'s webinar. I am so glad you could join us.\n\nIn the next 45 minutes, we are going to cover:\n1. Topic 1\n2. Topic 2\n3. Topic 3\n\nStay until the end for a special Q&A session!',
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Future<void> _createFromTemplate(String title, String content) async {
    Navigator.pop(context); // Close bottom sheet
    final newScript = ScriptModel()
      ..title = title
      ..content = content
      ..updatedAt = DateTime.now();

    final scriptId = await ref.read(scriptListProvider.notifier).addScript(newScript);
    if (mounted) {
      context.push('/editor?id=$scriptId');
    }
  }

  Widget _buildTemplateTile({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.accent.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppColors.accent),
      ),
      title: Text(title, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
      subtitle: Text(description, style: const TextStyle(color: AppColors.textSecondary)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scripts = ref.watch(scriptListProvider);
    final isPremium = ref.watch(premiumProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                controller: _scrollController,
                slivers: [
                  // Mobile Header
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Good afternoon',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                'Alex Mercer', // Hardcoded for now as per plan
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () => context.push('/settings'),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainer,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.textPrimary.withValues(alpha: 0.1)),
                              ),
                              child: const Icon(Icons.person, color: AppColors.textPrimary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Main CTA Bento Card
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: GestureDetector(
                        onTap: () => context.push('/editor'),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.textPrimary.withValues(alpha: 0.05)),
                          ),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        AppColors.accent.withValues(alpha: 0.1),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceContainerLow,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: AppColors.textPrimary.withValues(alpha: 0.1)),
                                      ),
                                      child: const Icon(Icons.videocam, color: AppColors.accent),
                                    ),
                                    const SizedBox(height: 24),
                                    const Text(
                                      'Start a Teleprompter',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Turn your script into a smooth, hands-free performance with precise speed control and mirrored display.',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 32),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [AppColors.accent, AppColors.accent.withValues(alpha: 0.8)],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        borderRadius: BorderRadius.circular(30),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.accent.withValues(alpha: 0.4),
                                            blurRadius: 20,
                                            spreadRadius: 2,
                                            offset: const Offset(0, 4),
                                          )
                                        ],
                                        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.add, color: AppColors.textOnPrimary, size: 20),
                                          const SizedBox(width: 8),
                                          const Text(
                                            'New Script',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textOnPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Quick Actions
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 32, bottom: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(left: 20, right: 20, bottom: 16),
                            child: Text(
                              'QUICK ACTIONS',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 100,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              children: [
                                _buildQuickAction(Icons.add_circle, 'New', () => context.push('/editor')),
                                const SizedBox(width: 16),
                                _buildQuickAction(Icons.upload_file, 'Import', _handleImport),
                                const SizedBox(width: 16),
                                _buildQuickAction(Icons.dashboard_customize, 'Templates', _showTemplates),
                                const SizedBox(width: 16),
                                _buildQuickAction(Icons.history, 'Recent', _scrollToRecent),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Recent Scripts Header
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'RECENT SCRIPTS',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              letterSpacing: 1.2,
                            ),
                          ),
                          GestureDetector(
                            onTap: _scrollToRecent,
                            child: const Text(
                              'View All',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Script List
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: scripts.isEmpty
                        ? const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.only(top: 32),
                              child: Center(
                                child: Text(
                                  'No scripts yet. Create one to get started!',
                                  style: TextStyle(color: AppColors.textSecondary),
                                ),
                              ),
                            ),
                          )
                        : SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final script = scripts[index];
                                final wordCount = script.content.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).length;
                                final readTime = (wordCount / 150).ceil();
                                
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: Dismissible(
                                    key: Key(script.id.toString()),
                                    direction: DismissDirection.endToStart,
                                    background: Container(
                                      alignment: Alignment.centerRight,
                                      padding: const EdgeInsets.only(right: 24),
                                      decoration: BoxDecoration(
                                        color: AppColors.error.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Icon(Icons.delete_outline, color: AppColors.error),
                                    ),
                                    onDismissed: (_) async {
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          backgroundColor: AppColors.surface,
                                          title: const Text('Delete Script?'),
                                          content: Text('Delete "${script.title}"? This cannot be undone.'),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.pop(context, false),
                                              child: const Text('Cancel', style: TextStyle(color: AppColors.textPrimary)),
                                            ),
                                            TextButton(
                                              onPressed: () => Navigator.pop(context, true),
                                              child: const Text('Delete', style: TextStyle(color: AppColors.error)),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirm == true && context.mounted) {
                                        ref.read(scriptListProvider.notifier).deleteScript(script.id);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('${script.title} deleted')),
                                        );
                                      }
                                    },
                                    child: GestureDetector(
                                      onTap: () => context.push('/editor?id=${script.id}'),
                                      child: Container(
                                        padding: const EdgeInsets.all(20),
                                        decoration: BoxDecoration(
                                          color: AppColors.surface,
                                          borderRadius: BorderRadius.circular(20),
                                          border: Border.all(color: AppColors.textPrimary.withValues(alpha: 0.05)),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.2),
                                              blurRadius: 15,
                                              offset: const Offset(0, 5),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    script.title,
                                                    style: const TextStyle(
                                                      fontSize: 20,
                                                      fontWeight: FontWeight.w600,
                                                      color: AppColors.textPrimary,
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const Icon(Icons.more_vert, color: AppColors.textSecondary, size: 20),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'Last edited ${script.updatedAt.toString().substring(0, 10)}',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                            const SizedBox(height: 16),
                                            Container(
                                              padding: const EdgeInsets.only(top: 16),
                                              decoration: BoxDecoration(
                                                border: Border(top: BorderSide(color: AppColors.textPrimary.withValues(alpha: 0.05))),
                                              ),
                                              child: Row(
                                                children: [
                                                  const Icon(Icons.subject, color: AppColors.textSecondary, size: 16),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    '$wordCount words',
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: AppColors.textSecondary,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 24),
                                                  const Icon(Icons.schedule, color: AppColors.textSecondary, size: 16),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    '~$readTime min read',
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: AppColors.textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                              childCount: scripts.length,
                            ),
                          ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 40)),
                ],
              ),
            ),
            // Ads removed

          ],
        ),
      ),
    );
  }

  Widget _buildQuickAction(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.15), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.accent, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
