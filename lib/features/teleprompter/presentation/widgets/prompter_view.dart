import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:teleprompt/core/theme/app_colors.dart';
import 'package:teleprompt/shared/widgets/glass_card.dart';

class PrompterView extends StatefulWidget {
  final String content;
  final double initialSpeed; 
  final double initialFontSize;
  final bool initialIsMirrored;
  final String initialFontColor;
  final VoidCallback? onComplete;

  const PrompterView({
    super.key,
    required this.content,
    this.initialSpeed = 50.0,
    this.initialFontSize = 32.0,
    this.initialIsMirrored = false,
    this.initialFontColor = '0xFFFFFFFF',
    this.onComplete,
  });

  @override
  State<PrompterView> createState() => _PrompterViewState();
}

class _PrompterViewState extends State<PrompterView> {
  late ScrollController _scrollController;
  late FocusNode _focusNode;
  Timer? _countdownTimer;
  Timer? _hideControlsTimer;
  
  bool _isPlaying = false;
  int _countdown = 0;
  bool _showControls = true;
  
  late double _speed;
  late double _fontSize;
  late bool _isMirrored;
  late String _fontColor;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _focusNode = FocusNode();
    _speed = widget.initialSpeed;
    _fontSize = widget.initialFontSize;
    _isMirrored = widget.initialIsMirrored;
    _fontColor = widget.initialFontColor;
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _hideControlsTimer?.cancel();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _togglePlay() {
    setState(() {
      if (_isPlaying) {
        _isPlaying = false;
        _countdown = 0;
        _countdownTimer?.cancel();
        _scrollController.jumpTo(_scrollController.offset);
        _showControls = true;
        _hideControlsTimer?.cancel();
      } else {
        _startCountdown();
      }
    });
  }

  void _startCountdown() {
    setState(() {
      _countdown = 3;
      _isPlaying = true;
      _showControls = true;
    });
    
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_countdown > 1) {
          _countdown--;
        } else {
          _countdown = 0;
          _countdownTimer?.cancel();
          _startScrolling();
          _resetHideTimer();
        }
      });
    });
  }

  void _startScrolling() {
    if (!_scrollController.hasClients) return;
    
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentOffset = _scrollController.offset;
    
    if (currentOffset >= maxScroll) {
      setState(() => _isPlaying = false);
      widget.onComplete?.call();
      return;
    }

    final remainingDistance = maxScroll - currentOffset;
    final durationInMs = (remainingDistance / _speed * 1000).toInt();
    
    _scrollController.animateTo(
      maxScroll,
      duration: Duration(milliseconds: durationInMs),
      curve: Curves.linear,
    );
  }

  void _resetHideTimer() {
    _hideControlsTimer?.cancel();
    if (_isPlaying && _countdown == 0) {
      _hideControlsTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _showControls = false);
      });
    }
  }

  void _onInteraction() {
    if (!_showControls) {
      setState(() => _showControls = true);
    }
    _resetHideTimer();
  }

  void _adjustSpeed(double delta) {
    setState(() {
      _speed = (_speed + delta).clamp(10.0, 300.0);
      if (_isPlaying && _countdown == 0) _startScrolling();
    });
    _onInteraction();
  }

  void _adjustFontSize(double delta) {
    setState(() {
      _fontSize = (_fontSize + delta).clamp(16.0, 100.0);
    });
    _onInteraction();
  }

  @override
  Widget build(BuildContext context) {
    Widget textContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 400),
      child: Text(
        widget.content,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: _fontSize,
          color: Color(int.parse(_fontColor)),
          fontWeight: FontWeight.w600,
          height: 1.5,
        ),
      ),
    );

    if (_isMirrored) {
      textContent = Transform(
        alignment: Alignment.center,
        transform: Matrix4.rotationY(3.14159),
        child: textContent,
      );
    }

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.space || 
              event.logicalKey == LogicalKeyboardKey.mediaPlayPause ||
              event.logicalKey == LogicalKeyboardKey.enter) {
            _togglePlay();
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.arrowUp ||
                     event.logicalKey == LogicalKeyboardKey.pageUp) {
            _adjustSpeed(10);
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.arrowDown ||
                     event.logicalKey == LogicalKeyboardKey.pageDown) {
            _adjustSpeed(-10);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GestureDetector(
        onTap: _onInteraction,
        behavior: HitTestBehavior.translucent,
        child: Stack(
          children: [
            SingleChildScrollView(
              controller: _scrollController,
              physics: const NeverScrollableScrollPhysics(),
              child: textContent,
            ),
            
            // Gradient overlays for focus
            IgnorePointer(
              child: Stack(
                children: [
                  _buildGradientOverlay(Alignment.topCenter, [AppColors.background, AppColors.background.withValues(alpha: 0)]),
                  _buildGradientOverlay(Alignment.bottomCenter, [AppColors.background, AppColors.background.withValues(alpha: 0)]),
                ],
              ),
            ),
            
            // Focus Indicator
            Center(
              child: Container(
                height: 50,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.05),
                  border: Border.symmetric(
                    horizontal: BorderSide(color: AppColors.accent.withValues(alpha: 0.3), width: 1),
                  ),
                ),
              ),
            ),

            // Countdown Overlay
            if (_countdown > 0)
              Center(
                child: Container(
                  padding: const EdgeInsets.all(40),
                  decoration: BoxDecoration(
                    color: AppColors.background.withValues(alpha: 0.8),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.accent, width: 3),
                  ),
                  child: Text(
                    '$_countdown',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 80,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

            // Controls Panel
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              bottom: _showControls ? 40 : -200,
              left: 20,
              right: 20,
              child: GlassCard(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildControlGroup(
                          "Speed",
                          _speed.toInt().toString(),
                          onMinus: () => _adjustSpeed(-10),
                          onPlus: () => _adjustSpeed(10),
                        ),
                        _buildControlGroup(
                          "Size",
                          _fontSize.toInt().toString(),
                          onMinus: () => _adjustFontSize(-4),
                          onPlus: () => _adjustFontSize(4),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildIconButton(
                          icon: _isMirrored ? Icons.flip : Icons.flip_outlined,
                          isActive: _isMirrored,
                          onPressed: () {
                            setState(() => _isMirrored = !_isMirrored);
                            _onInteraction();
                          },
                        ),
                        const SizedBox(width: 32),
                        GestureDetector(
                          onTap: _togglePlay,
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _isPlaying ? Icons.pause : Icons.play_arrow,
                              color: AppColors.background,
                              size: 40,
                            ),
                          ),
                        ),
                        const SizedBox(width: 32),
                        _buildIconButton(
                          icon: Icons.refresh,
                          onPressed: () {
                            setState(() {
                              _scrollController.jumpTo(0);
                              if (_isPlaying) _togglePlay();
                            });
                            _onInteraction();
                          },
                        ),
                        const SizedBox(width: 32),
                         _buildIconButton(
                          icon: Icons.palette,
                          onPressed: () {
                            final colors = ['0xFFFFFFFF', '0xFFBB86FC', '0xFF03DAC6', '0xFFFFD700', '0xFFFF4081'];
                            int currentIdx = colors.indexOf(_fontColor);
                            int nextIdx = (currentIdx >= 0 ? currentIdx + 1 : 0) % colors.length;
                            setState(() => _fontColor = colors[nextIdx]);
                            _onInteraction();
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            // Back Button
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              top: _showControls ? 60 : -100,
              left: 20,
              child: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.textPrimary, size: 28),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    ));
  }

  Widget _buildIconButton({required IconData icon, bool isActive = false, required VoidCallback onPressed}) {
    return IconButton(
      icon: Icon(icon, color: isActive ? AppColors.accent : AppColors.textSecondary, size: 28),
      onPressed: onPressed,
    );
  }

  Widget _buildGradientOverlay(Alignment alignment, List<Color> colors) {
    return Positioned(
      top: alignment == Alignment.topCenter ? 0 : null,
      bottom: alignment == Alignment.bottomCenter ? 0 : null,
      left: 0,
      right: 0,
      height: 300,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: alignment,
            end: alignment == Alignment.topCenter ? Alignment.bottomCenter : Alignment.topCenter,
            colors: colors,
          ),
        ),
      ),
    );
  }

  Widget _buildControlGroup(String label, String value, {required VoidCallback onMinus, required VoidCallback onPlus}) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Row(
          children: [
            _buildSmallButton(Icons.remove, onMinus),
            Container(
              width: 50,
              alignment: Alignment.center,
              child: Text(
                value,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            _buildSmallButton(Icons.add, onPlus),
          ],
        ),
      ],
    );
  }

  Widget _buildSmallButton(IconData icon, VoidCallback onPressed) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.textPrimary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.textPrimary, size: 20),
      ),
    );
  }
}

