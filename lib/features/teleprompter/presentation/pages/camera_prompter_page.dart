import 'dart:async';
import 'dart:io';
import 'package:camerawesome/camerawesome_plugin.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:teleprompt/shared/widgets/glass_card.dart';
import 'package:teleprompt/core/theme/app_colors.dart';

class CameraPrompterPage extends StatefulWidget {
  final String content;
  final double initialSpeed;
  final double initialFontSize;
  final bool initialIsMirrored;
  final String initialFontColor;

  const CameraPrompterPage({
    super.key,
    required this.content,
    this.initialSpeed = 50.0,
    this.initialFontSize = 32.0,
    this.initialIsMirrored = false,
    this.initialFontColor = '0xFFFFFFFF',
  });

  @override
  State<CameraPrompterPage> createState() => _CameraPrompterPageState();
}

class _CameraPrompterPageState extends State<CameraPrompterPage> {
  late ScrollController _scrollController;

  bool _isPlaying = false;
  int _countdown = 0;
  Timer? _countdownTimer;

  late double _speed;
  late double _fontSize;
  late bool _isMirrored;
  late String _fontColor;

  @override
  void initState() {
    super.initState();
    _speed = widget.initialSpeed;
    _fontSize = widget.initialFontSize;
    _isMirrored = widget.initialIsMirrored;
    _fontColor = widget.initialFontColor;
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _togglePlay({bool forceStop = false}) {
    if (forceStop) {
      setState(() {
        _isPlaying = false;
        _countdown = 0;
        _countdownTimer?.cancel();
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(_scrollController.offset);
        }
      });
      return;
    }

    setState(() {
      if (_isPlaying) {
        _isPlaying = false;
        _countdown = 0;
        _countdownTimer?.cancel();
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(_scrollController.offset);
        }
      } else {
        _startCountdown();
      }
    });
  }

  void _startCountdown() {
    setState(() {
      _countdown = 3;
      _isPlaying = true;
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

  void _showCameraSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: GlassCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Teleprompter Settings',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                _buildSettingSlider('Font Size', _fontSize, 16, 100, (val) {
                  setModalState(() => _fontSize = val);
                  setState(() {});
                }),
                const SizedBox(height: 16),
                _buildSettingSlider('Scroll Speed', _speed, 10, 300, (val) {
                  setModalState(() => _speed = val);
                  setState(() {});
                }),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text(
                      'Text Color',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(width: 8),
                    _buildColorPicker((colorHex) {
                      setModalState(() => _fontColor = colorHex);
                      setState(() {});
                    }),
                  ],
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Mirror Mode'),
                  subtitle: const Text('Reflect text for teleprompter glass'),
                  value: _isMirrored,
                  activeThumbColor: Colors.white,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (val) {
                    setModalState(() => _isMirrored = val);
                    setState(() {});
                  },
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showVideoSavedDialog(String filePath) {
    final fileName = filePath.split('/').last;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black87,
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 28),
            const SizedBox(width: 8),
            const Text('Video Saved', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(fileName, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 16),
            const Text(
              'Tap Share to send the video to other apps.',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.share, size: 18),
            label: const Text('Share'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
            ),
            onPressed: () async {
              Navigator.pop(context);
              await SharePlus.instance.share(
                ShareParams(files: [XFile(filePath)], text: 'Teleprompter recording'),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSettingSlider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: Colors.white70)),
            Text(
              value.toInt().toString(),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          activeColor: Colors.white,
          inactiveColor: Colors.white24,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildColorPicker(ValueChanged<String> onSelected) {
    final colors = [
      '0xFFFFFFFF', // White
      '0xFFBB86FC', // Purple
      '0xFF03DAC6', // Teal
      '0xFFFFD700', // Gold
      '0xFFFF4081', // Pink
      '0xFF00E5FF', // Cyan
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: colors.map((hex) {
        final color = Color(int.parse(hex));
        final isSelected = _fontColor == hex;
        return GestureDetector(
          onTap: () => onSelected(hex),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: isSelected
                  ? Border.all(color: Colors.white, width: 3)
                  : null,
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.4),
                        blurRadius: 8,
                      ),
                    ]
                  : null,
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CameraAwesomeBuilder.custom(
        saveConfig: SaveConfig.video(
          pathBuilder: (sensors) async {
            final appDir = await getApplicationDocumentsDirectory();
            final filePath = '${appDir.path}/Teleprompter_${DateTime.now().millisecondsSinceEpoch}.mp4';
            return SingleCaptureRequest(filePath, sensors.first);
          },
        ),
        builder: (cameraState, preview) {
          return Stack(
            children: [
              // 1. Professional Grid (Rule of Thirds)
              Positioned.fill(
                child: IgnorePointer(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        children: [
                          Positioned(
                            top: constraints.maxHeight / 3,
                            left: 0,
                            right: 0,
                            child: Container(
                              height: 1,
                              color: AppColors.textPrimary.withValues(alpha: 0.15),
                            ),
                          ),
                          Positioned(
                            top: 2 * constraints.maxHeight / 3,
                            left: 0,
                            right: 0,
                            child: Container(
                              height: 1,
                              color: AppColors.textPrimary.withValues(alpha: 0.15),
                            ),
                          ),
                          Positioned(
                            left: constraints.maxWidth / 3,
                            top: 0,
                            bottom: 0,
                            child: Container(
                              width: 1,
                              color: AppColors.textPrimary.withValues(alpha: 0.15),
                            ),
                          ),
                          Positioned(
                            left: 2 * constraints.maxWidth / 3,
                            top: 0,
                            bottom: 0,
                            child: Container(
                              width: 1,
                              color: AppColors.textPrimary.withValues(alpha: 0.15),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),

              // 2. Professional Ultra-Soft Vignette
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.4), // Very soft top
                          Colors.black.withValues(alpha: 0.0), // Crystal clear middle
                          Colors.black.withValues(alpha: 0.5), // Subtle bottom
                        ],
                        stops: const [0.0, 0.4, 1.0],
                      ),
                    ),
                  ),
                ),
              ),

              // 3. Prompter Text Area with Focus Zone
              Positioned.fill(
                child: Column(
                  children: [
                    const SizedBox(height: 120),
                    Expanded(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SingleChildScrollView(
                            controller: _scrollController,
                            physics: const NeverScrollableScrollPhysics(),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 40,
                                vertical: 300,
                              ),
                              child: Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.rotationY(_isMirrored ? 3.14159 : 0),
                                child: Text(
                                  widget.content,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: _fontSize,
                                    color: Color(int.parse(_fontColor)),
                                    fontWeight: FontWeight.w600,
                                    height: 1.5,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black.withValues(alpha: 0.8),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Professional Reading Focus Zone
                          IgnorePointer(
                            child: Container(
                              height: 60,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.accent.withValues(alpha: 0.0),
                                    AppColors.accent.withValues(alpha: 0.1),
                                    AppColors.accent.withValues(alpha: 0.0),
                                  ],
                                ),
                                border: const Border.symmetric(
                                  horizontal: BorderSide(
                                    color: Colors.white24,
                                    width: 0.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 180),
                  ],
                ),
              ),

              // 4. Top Info Bar
              Positioned(
                top: 50,
                left: 15,
                right: 20,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 28,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.textPrimary.withValues(alpha: 0.12)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.hd, color: Colors.white70, size: 16),
                              SizedBox(width: 6),
                              Text(
                                '1080p HD',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    StreamBuilder<MediaCapture?>(
                      stream: cameraState.captureState$,
                      builder: (context, snapshot) {
                        final captureState = snapshot.data;
                        final isRecording = captureState?.status == MediaCaptureStatus.capturing;
                        
                        if (isRecording) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.error.withValues(alpha: 0.3),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(
                                  Icons.fiber_manual_record,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'REC',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          );
                        } else {
                          return const Text(
                            'READY',
                            style: TextStyle(
                              color: Colors.white54,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          );
                        }
                      }
                    ),
                  ],
                ),
              ),

              // 5. Countdown
              if (_countdown > 0)
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(40),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerHigh,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.textPrimary, width: 2),
                    ),
                    child: Text(
                      '$_countdown',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 80,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

              // 6. Modern Glass Controls
              Positioned(
                bottom: 40,
                left: 30,
                right: 30,
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Switch Camera
                      AwesomeCameraSwitchButton(
                        state: cameraState,
                        iconBuilder: () => const Icon(Icons.flip_camera_ios_outlined, color: Colors.white),
                        onSwitchTap: (state) {
                          state.switchCameraSensor();
                        },
                      ),

                      // Primary Record Button
                      StreamBuilder<MediaCapture?>(
                        stream: cameraState.captureState$,
                        builder: (context, snapshot) {
                          final isRecording = snapshot.data?.status == MediaCaptureStatus.capturing;
                          
                          return GestureDetector(
                            onTap: () async {
                              if (isRecording) {
                                await cameraState.when(
                                  onVideoRecordingMode: (state) => state.stopRecording(),
                                );
                                _togglePlay(forceStop: true);
                                if (snapshot.data?.captureRequest != null) {
                                  // captureRequest has path or multiple paths
                                  final request = snapshot.data!.captureRequest;
                                  if (request.when(single: (s) => s.file != null, multiple: (m) => false) ?? false) {
                                      _showVideoSavedDialog(request.when(single: (s) => s.file!.path)!);
                                  }
                                }
                              } else {
                                await cameraState.when(
                                  onVideoMode: (state) => state.startRecording(),
                                );
                                _startCountdown(); // Start the countdown, which then starts scrolling
                              }
                            },
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 70,
                                  height: 70,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 3),
                                  ),
                                ),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: isRecording ? 30 : 54,
                                  height: isRecording ? 30 : 54,
                                  decoration: BoxDecoration(
                                    color: AppColors.error,
                                    borderRadius: BorderRadius.circular(
                                      isRecording ? 8 : 30,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                      ),

                      // Mini Settings
                      IconButton(
                        icon: const Icon(Icons.tune, color: Colors.white),
                        onPressed: _showCameraSettings,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
