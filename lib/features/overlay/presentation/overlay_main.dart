import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:teleprompt/core/theme/app_colors.dart';

@pragma("vm:entry-point")
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: OverlayPrompter(),
    ),
  );
}

class OverlayPrompter extends StatefulWidget {
  const OverlayPrompter({super.key});

  @override
  State<OverlayPrompter> createState() => _OverlayPrompterState();
}

class _OverlayPrompterState extends State<OverlayPrompter> {
  late ScrollController _scrollController;
  Timer? _countdownTimer;
  Timer? _hideControlsTimer;

  bool _isPlaying = false;
  int _countdown = 0;
  bool _showControls = true;

  double _speed = 40.0;
  double _fontSize = 24.0;
  double _opacity = 0.85;
  bool _isMirrored = false;
  String _fontColor = '0xFFFFFFFF';
  String _content = "No script content loaded...";

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();

    // Listen for data from the main app
    FlutterOverlayWindow.overlayListener.listen((data) {
      if (data is String) {
        setState(() {
          _content = data;
        });
      } else if (data is Map) {
        setState(() {
          if (data.containsKey('content')) {
            _content = data['content'].toString();
          }
          if (data.containsKey('speed')) {
            _speed = double.tryParse(data['speed'].toString()) ?? 40.0;
          }
          if (data.containsKey('fontSize')) {
            _fontSize = double.tryParse(data['fontSize'].toString()) ?? 24.0;
          }
          if (data.containsKey('isMirrored')) {
            _isMirrored =
                data['isMirrored'] == true ||
                data['isMirrored'].toString() == 'true';
          }
          if (data.containsKey('fontColor')) {
            _fontColor = data['fontColor'].toString();
          }
          if (data.containsKey('opacity')) {
            _opacity = double.tryParse(data['opacity'].toString()) ?? 0.85;
          }

          // If the main app sends initial dimensions, we can use them here
          if (data.containsKey('width')) {
            _currentWidth =
                double.tryParse(data['width'].toString()) ?? _currentWidth;
          }
          if (data.containsKey('height')) {
            _currentHeight =
                double.tryParse(data['height'].toString()) ?? _currentHeight;
          }
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Initialize with screen size if not already set
    if (_currentWidth == 400) {
      _currentWidth = MediaQuery.of(context).size.width;
      _currentHeight = 700; // Matching ScriptEditorPage default
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _hideControlsTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _togglePlay() {
    setState(() {
      if (_isPlaying) {
        _isPlaying = false;
        _countdown = 0;
        _countdownTimer?.cancel();
        _scrollController.jumpTo(_scrollController.offset); // Stop animation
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
      _hideControlsTimer = Timer(const Duration(seconds: 4), () {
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
      _speed = (_speed + delta).clamp(5.0, 400.0);
      if (_isPlaying && _countdown == 0) _startScrolling();
    });
  }

  Widget _buildHeader() {
    return AnimatedOpacity(
      opacity: _showControls
          ? 1.0
          : 0.05, // Keep slightly visible so user knows where it is
      duration: const Duration(milliseconds: 300),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Close Button
            GestureDetector(
              onTap: () => FlutterOverlayWindow.closeOverlay(),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: AppColors.textPrimary, size: 20),
              ),
            ),

            // Drag Handle indicator (Middle)
            const Icon(Icons.maximize, color: AppColors.textSecondary),

            // Opacity Toggle Button
            GestureDetector(
              onTap: () {
                setState(() {
                  _opacity = (_opacity == 0.85) ? 0.3 : 0.85;
                });
              },
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _opacity > 0.5 ? Icons.opacity : Icons.visibility_off,
                  color: AppColors.textPrimary,
                  size: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomControls() {
    return AnimatedOpacity(
      opacity: _showControls ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 300),
      child: Container(
        padding: const EdgeInsets.only(bottom: 12, top: 4),
        decoration: const BoxDecoration(
          color: AppColors.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Extra Settings Row (Speed, Font Size)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildMiniLabelledControl(
                    "Speed",
                    _speed.toInt().toString(),
                    () => _adjustSpeed(-5),
                    () => _adjustSpeed(5),
                  ),
                  _buildMiniLabelledControl(
                    "Size",
                    _fontSize.toInt().toString(),
                    () => setState(
                      () => _fontSize = (_fontSize - 2).clamp(12, 100),
                    ),
                    () => setState(
                      () => _fontSize = (_fontSize + 2).clamp(12, 100),
                    ),
                  ),
                ],
              ),
            ),

            // Playback Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _iconAction(
                  Icons.flip,
                  () => setState(() => _isMirrored = !_isMirrored),
                ),
                _iconAction(Icons.refresh, () {
                  _scrollController.jumpTo(0);
                  if (_isPlaying) _togglePlay();
                }),

                // Play/Pause
                GestureDetector(
                  onTap: _togglePlay,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: AppColors.textPrimary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isPlaying ? Icons.pause : Icons.play_arrow,
                      color: AppColors.background,
                      size: 24,
                    ),
                  ),
                ),

                // Color preset cycle
                _iconAction(Icons.palette, () {
                  final colors = [
                    '0xFFFFFFFF',
                    '0xFFBB86FC',
                    '0xFF03DAC6',
                    '0xFFFFD700',
                  ];
                  int currentIdx = colors.indexOf(_fontColor);
                  int nextIdx =
                      (currentIdx >= 0 ? currentIdx + 1 : 0) % colors.length;
                  setState(() => _fontColor = colors[nextIdx]);
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniLabelledControl(
    String label,
    String value,
    VoidCallback onMinus,
    VoidCallback onPlus,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onMinus,
          child: const Icon(Icons.remove, color: AppColors.textSecondary, size: 14),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        GestureDetector(
          onTap: onPlus,
          child: const Icon(Icons.add, color: AppColors.textSecondary, size: 14),
        ),
      ],
    );
  }

  Widget _iconAction(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Icon(icon, color: AppColors.textPrimary, size: 24),
    );
  }

  Widget _buildContentScroll() {
    Widget content = SingleChildScrollView(
      controller: _scrollController,
      physics: const NeverScrollableScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 250),
        child: Text(
          _content,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _getFontColor(),
            fontSize: _fontSize,
            fontWeight: FontWeight.bold,
            height: 1.4,
          ),
        ),
      ),
    );

    if (_isMirrored) {
      content = Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(-1.0, 1.0, 1.0),
        child: content,
      );
    }

    return content;
  }

  Color _getFontColor() {
    try {
      if (_fontColor.startsWith('0x')) {
        return Color(int.parse(_fontColor));
      } else if (_fontColor.startsWith('#')) {
        return Color(int.parse(_fontColor.replaceFirst('#', '0xFF')));
      }
      return Color(int.parse('0x$_fontColor'));
    } catch (e) {
      return Colors.white;
    }
  }

  double _currentWidth = 400; // Default estimate
  double _currentHeight = 700; // Default estimate
  double _baseWidth = 400;
  double _baseHeight = 700;

  // Adding Resize Handle to the Stack in build method
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.background.withValues(alpha: _opacity),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.textPrimary.withValues(alpha: 0.12), width: 1.5),
          boxShadow: [
            BoxShadow(color: AppColors.background.withValues(alpha: 0.8), blurRadius: 15, spreadRadius: 5),
          ],
        ),
        child: Stack(
          children: [
            // Pinch-to-resize on the whole overlay (no tap handler here)
            Positioned.fill(
              child: GestureDetector(
                onScaleStart: (details) {
                  _baseWidth = _currentWidth;
                  _baseHeight = _currentHeight;
                },
                onScaleUpdate: (details) {
                  if (details.pointerCount < 2) return; // Only pinch

                  setState(() {
                    _currentWidth = (_baseWidth * details.scale).clamp(
                      200.0,
                      1080.0,
                    );
                    _currentHeight = (_baseHeight * details.scale).clamp(
                      200.0,
                      1920.0,
                    );
                  });

                  FlutterOverlayWindow.resizeOverlay(
                    _currentWidth.toInt(),
                    _currentHeight.toInt(),
                    true,
                  );
                },
                behavior: HitTestBehavior.translucent,
                child: const SizedBox.expand(),
              ),
            ),

            Column(
              children: [
                // Top Header (Always clickable for close/settings)
                _buildHeader(),

                // Script Content
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Content area - tap to toggle controls visibility
                      GestureDetector(
                        onTap: _onInteraction,
                        behavior: HitTestBehavior.translucent,
                        child: _buildContentScroll(),
                      ),

                      // Focus zone (Professional look)
                      IgnorePointer(
                        child: Container(
                          height: 50,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.accent.withValues(alpha: 0.0),
                                AppColors.accent.withValues(alpha: 0.15),
                                AppColors.accent.withValues(alpha: 0.0),
                              ],
                            ),
                            border: Border.symmetric(
                              horizontal: BorderSide(
                                color: AppColors.textPrimary.withValues(alpha: 0.24),
                                width: 1,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Countdown
                      if (_countdown > 0)
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(30),
                            decoration: BoxDecoration(
                              color: AppColors.background.withValues(alpha: 0.45),
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.textPrimary, width: 2),
                            ),
                            child: Text(
                              '$_countdown',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 50,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Bottom Controls
                _buildBottomControls(),
              ],
            ),

            // Professional Resize Handle (Bottom Right)
            if (_showControls)
              Positioned(
                bottom: 5,
                right: 5,
                child: GestureDetector(
                  onPanUpdate: (details) {
                    setState(() {
                      _currentWidth += details.delta.dx;
                      _currentHeight += details.delta.dy;

                      // Clamping
                      _currentWidth = _currentWidth.clamp(200.0, 1080.0);
                      _currentHeight = _currentHeight.clamp(200.0, 1920.0);
                    });

                    FlutterOverlayWindow.resizeOverlay(
                      _currentWidth.toInt(),
                      _currentHeight.toInt(),
                      true,
                    );
                  },
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.textPrimary.withValues(alpha: 0.12),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(15),
                        bottomRight: Radius.circular(20),
                      ),
                    ),
                    child: const Icon(
                      Icons.south_east,
                      color: AppColors.textSecondary,
                      size: 16,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
