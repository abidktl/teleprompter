import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:teleprompt/features/script/data/models/script_model.dart';
import 'package:teleprompt/features/script/presentation/providers/script_provider.dart';
import 'package:teleprompt/core/theme/app_colors.dart';
import 'package:teleprompt/shared/widgets/glass_card.dart';
import 'package:teleprompt/features/premium/presentation/providers/subscription_provider.dart';
import 'package:teleprompt/core/ads/ad_service.dart';
import 'package:teleprompt/features/premium/presentation/pages/paywall_page.dart';

class ScriptEditorPage extends ConsumerStatefulWidget {
  final int? scriptId;

  const ScriptEditorPage({super.key, this.scriptId});

  @override
  ConsumerState<ScriptEditorPage> createState() => _ScriptEditorPageState();
}

class _ScriptEditorPageState extends ConsumerState<ScriptEditorPage> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late ScriptModel _script;
  bool _isNew = true;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _contentController = TextEditingController();
    
    if (widget.scriptId != null) {
      _isNew = false;
      final scripts = ref.read(scriptListProvider);
      _script = scripts.firstWhere((s) => s.id == widget.scriptId);
      _titleController.text = _script.title;
      _contentController.text = _script.content;
    } else {
      _script = ScriptModel()
        ..title = 'New Script'
        ..content = ''
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now()
        ..fontSize = 32.0
        ..scrollSpeed = 50.0
        ..isMirrored = false
        ..fontColor = '0xFFFFFFFF';
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _save() {
    _script.title = _titleController.text;
    _script.content = _contentController.text;
    _script.updatedAt = DateTime.now();
    
    if (_isNew) {
      ref.read(scriptListProvider.notifier).addScript(_script);
      _isNew = false; // After first save, it's not new anymore
    } else {
      ref.read(scriptListProvider.notifier).updateScript(_script);
    }
  }

  Future<void> _checkAccessAndStart(VoidCallback onAuthorized) async {
    final isPremium = ref.read(premiumProvider);
    if (isPremium) {
      onAuthorized();
      return;
    }

    // If not premium, show choice dialog
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Premium Feature'),
        content: const Text('To use this professional feature, you can either watch a short ad or upgrade to Pro for an ad-free experience.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              if (mounted) {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const PaywallPage(),
                );
              }
            },
            child: const Text('UPGRADE PRO', style: TextStyle(color: AppColors.accent)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              if (!mounted) return;
              final adService = AdService();
              if (adService.isReady) {
                final success = await adService.showRewardedAd(onRewardEarned: () {
                  if (mounted) onAuthorized();
                });
                if (!success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not load ad. Please try again or upgrade to Pro.')),
                  );
                }
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ad is not ready yet. Please wait a moment.')),
                );
              }
            },
            child: const Text('WATCH AD'),
          ),
        ],
      ),
    );
  }

  void _startPrompter() {
    _checkAccessAndStart(() {
      _save();
      final queryParams = {
        'content': _contentController.text,
        'speed': _script.scrollSpeed.toString(),
        'fontSize': _script.fontSize.toString(),
        'mirrored': _script.isMirrored.toString(),
        'color': _script.fontColor ?? '0xFFFFFFFF',
      };
      final uri = Uri(path: '/prompter', queryParameters: queryParams);
      context.push(uri.toString());
    });
  }

  Future<void> limitOverlay() async {
    final bool isRunning = await FlutterOverlayWindow.isActive();
    if (isRunning) {
      await FlutterOverlayWindow.closeOverlay();
    }
  }

  Future<void> _startOverlay() async {
    _checkAccessAndStart(() async {
      if (!Platform.isAndroid) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Overlay Mode is only supported on Android.')),
        );
        return;
      }
      _save();

      await limitOverlay();

      final bool isGranted = await FlutterOverlayWindow.isPermissionGranted();
      if (!isGranted) {
        final bool? granted = await FlutterOverlayWindow.requestPermission();
        if (granted != true) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Overlay permission is required for this feature.')),
            );
          }
          return;
        }
      }
      
      await FlutterOverlayWindow.showOverlay(
        enableDrag: true,
        overlayTitle: _script.title.isEmpty ? "Teleprompter" : _script.title,
        overlayContent: 'Teleprompter Active',
        flag: OverlayFlag.defaultFlag,
        visibility: NotificationVisibility.visibilityPublic,
        positionGravity: PositionGravity.left,
        height: 700,
        width: WindowSize.matchParent,
      );

      await Future.delayed(const Duration(milliseconds: 500));
      await FlutterOverlayWindow.shareData({
        'content': _contentController.text,
        'speed': _script.scrollSpeed,
        'fontSize': _script.fontSize,
        'isMirrored': _script.isMirrored,
        'fontColor': _script.fontColor ?? '0xFFFFFFFF',
        'opacity': _script.overlayOpacity,
      });
    });
  }

  void _showSettings() {
    final isPremium = ref.read(premiumProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => GlassCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Script Settings',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              _buildSettingSlider(
                'Font Size',
                _script.fontSize,
                16,
                isPremium ? 100 : 50, // Limit to 50 for free users
                (val) {
                  setModalState(() => _script.fontSize = val);
                  setState(() {});
                },
                isLocked: !isPremium && _script.fontSize >= 50,
              ),
              const SizedBox(height: 16),
              _buildSettingSlider(
                'Scroll Speed',
                _script.scrollSpeed,
                10,
                300,
                (val) {
                  setModalState(() => _script.scrollSpeed = val);
                  setState(() {});
                },
              ),
              const SizedBox(height: 16),
              _buildSettingSlider(
                'Overlay Opacity',
                _script.overlayOpacity * 100,
                20,
                100,
                isPremium ? (val) {
                  setModalState(() => _script.overlayOpacity = val / 100);
                  setState(() {});
                } : null, // Disable for free
                isLocked: !isPremium,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Text('Text Color', style: TextStyle(color: AppColors.textSecondary)),
                  if (!isPremium) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.lock, color: AppColors.accent, size: 14),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              isPremium 
                ? _buildColorPicker((colorHex) {
                    setModalState(() => _script.fontColor = colorHex);
                    setState(() {});
                  })
                : GestureDetector(
                    onTap: () => context.push('/paywall'),
                    child: Opacity(
                      opacity: 0.5,
                      child: _buildColorPicker((_) {}),
                    ),
                  ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Mirror Mode'),
                subtitle: const Text('Reflect text for teleprompter glass'),
                value: _script.isMirrored,
                activeThumbColor: AppColors.accent,
                contentPadding: EdgeInsets.zero,
                onChanged: (val) {
                  setModalState(() => _script.isMirrored = val);
                  setState(() {});
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingSlider(String label, double value, double min, double max, ValueChanged<double>? onChanged, {bool isLocked = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(label, style: const TextStyle(color: AppColors.textSecondary)),
                if (isLocked) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.lock, color: AppColors.accent, size: 14),
                ],
              ],
            ),
            Text(value.toInt().toString(), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.accent)),
          ],
        ),
        Slider(
          value: value > max ? max : value,
          min: min,
          max: max,
          activeColor: isLocked ? AppColors.outline : AppColors.accent,
          inactiveColor: AppColors.accent.withValues(alpha: 0.2),
          onChanged: onChanged ?? (val) {
             context.push('/paywall');
          },
        ),
      ],
    );
  }

  Widget _buildColorPicker(ValueChanged<String> onSelected) {
    final colors = [
      '0xFFFFFFFF', // White
      '0xFFBB86FC', // Accent Purple
      '0xFF03DAC6', // Teal
      '0xFFFFD700', // Gold
      '0xFFFF4081', // Pink
      '0xFF00E5FF', // Cyan
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: colors.map((hex) {
        final color = Color(int.parse(hex));
        final isSelected = (_script.fontColor ?? '0xFFFFFFFF') == hex;
        return GestureDetector(
          onTap: () => onSelected(hex),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: isSelected ? Border.all(color: AppColors.textPrimary, width: 3) : null,
              boxShadow: isSelected ? [BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 8)] : null,
            ),
          ),
        );
      }).toList(),
    );
  }

  void _startCameraRecording() {
    _checkAccessAndStart(() {
      _save();
      final queryParams = {
        'content': _contentController.text,
        'speed': _script.scrollSpeed.toString(),
        'fontSize': _script.fontSize.toString(),
        'mirrored': _script.isMirrored.toString(),
        'color': _script.fontColor ?? '0xFFFFFFFF',
      };
      final uri = Uri(path: '/camera-prompter', queryParameters: queryParams);
      context.push(uri.toString());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(_isNew ? 'New Script' : 'Edit Script'),
        actions: [
          IconButton(
            icon: const Icon(Icons.remove_red_eye_outlined),
            onPressed: () {
               // Quick preview dialog
               showDialog(
                 context: context,
                 builder: (context) => AlertDialog(
                   backgroundColor: AppColors.surfaceContainerHigh,
                   content: SizedBox(
                     width: double.maxFinite,
                     child: SingleChildScrollView(
                       child: Text(
                         _contentController.text,
                         textAlign: TextAlign.center,
                         style: TextStyle(
                           fontSize: _script.fontSize,
                           color: Color(int.parse(_script.fontColor ?? '0xFFFFFFFF')),
                           height: 1.4,
                         ),
                       ),
                     ),
                   ),
                 ),
               );
            },
            tooltip: 'Live Preview',
          ),
          IconButton(
            icon: const Icon(Icons.tune),
            onPressed: _showSettings,
            tooltip: 'Settings',
          ),
          IconButton(
            icon: Icon(Icons.check, color: AppColors.accent),
            onPressed: () {
              _save();
              context.pop();
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.textPrimary.withValues(alpha: 0.05)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'Enter script title...',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.textPrimary.withValues(alpha: 0.05)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _contentController,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: const InputDecoration(
                    labelText: 'Content',
                    hintText: 'Type your speech here...',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(16),
                    alignLabelWithHint: true,
                  ),
                  onChanged: (val) => setState(() {}),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _startCameraRecording,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.error, AppColors.error.withValues(alpha: 0.7)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.error.withValues(alpha: 0.4),
                              blurRadius: 15,
                              offset: const Offset(0, 4),
                            )
                          ],
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.videocam, color: Colors.white, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Record Video',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _startPrompter,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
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
                              blurRadius: 15,
                              offset: const Offset(0, 4),
                            )
                          ],
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.play_arrow, color: Colors.white, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Prompter',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: _startOverlay,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: AppColors.accent.withValues(alpha: 0.3), width: 1.5),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.layers_outlined, color: AppColors.textPrimary, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Overlay',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
