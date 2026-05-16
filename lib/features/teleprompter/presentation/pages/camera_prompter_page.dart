import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:teleprompt/shared/widgets/glass_card.dart';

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
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isRecording = false;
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
    _initializeCamera();
  }

  Future<void> _initializeCamera({CameraDescription? camera}) async {
    _cameras = await availableCameras();
    if (_cameras != null && _cameras!.isNotEmpty) {
      final selectedCamera = camera ?? _cameras!.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => _cameras!.first,
      );
      
      if (_cameraController != null) {
        await _cameraController!.dispose();
      }

      _cameraController = CameraController(
        selectedCamera,
        ResolutionPreset.veryHigh, // 1080p provides a professional, consistent high framerate without dropping frames
        enableAudio: true,
      );
      
      await _cameraController!.initialize();
      if (mounted) setState(() {});
    }
  }

  void _switchCamera() {
    if (_cameras == null || _cameras!.isEmpty) return;
    
    final currentLens = _cameraController!.description.lensDirection;
    final newCamera = _cameras!.firstWhere(
      (c) => c.lensDirection != currentLens,
      orElse: () => _cameras!.first,
    );
    
    _initializeCamera(camera: newCamera);
  }

  double _calculateCameraScale(BuildContext context) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return 1.0;
    final size = MediaQuery.of(context).size;
    final deviceRatio = size.width / size.height;
    final isPortrait = MediaQuery.of(context).orientation == Orientation.portrait;
    final cameraRatio = isPortrait ? (1 / _cameraController!.value.aspectRatio) : _cameraController!.value.aspectRatio;
    
    if (deviceRatio > cameraRatio) {
      return deviceRatio / cameraRatio;
    } else {
      return cameraRatio / deviceRatio;
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _scrollController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _toggleRecording() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;

    if (_isRecording) {
      final file = await _cameraController!.stopVideoRecording();
      setState(() {
        _isRecording = false;
        _recordingDuration = 0;
      });
      _timer?.cancel();
      _togglePlay(forceStop: true);
      
      try {
        final appDir = await getApplicationDocumentsDirectory();
        final fileName = 'Teleprompter_${DateTime.now().millisecondsSinceEpoch}.mp4';
        final savedFile = await File(file.path).copy('${appDir.path}/$fileName');
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(child: Text('Saved in app: $fileName')),
                ],
              ),
              backgroundColor: Colors.green.shade700,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error saving video: $e'), backgroundColor: Colors.red),
          );
        }
      }
    } else {
      await _cameraController!.prepareForVideoRecording();
      await _cameraController!.startVideoRecording();
      setState(() => _isRecording = true);
      _startDurationTimer();
      _startCountdown(); // Start the countdown, which then starts scrolling
    }
  }

  Timer? _timer;
  int _recordingDuration = 0;
  void _startDurationTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && _isRecording) {
        setState(() => _recordingDuration++);
      }
    });
  }

  String _formatDuration(int seconds) {
    final mins = (seconds / 60).floor().toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return "$mins:$secs";
  }

  void _togglePlay({bool forceStop = false}) {
    if (forceStop) {
      setState(() {
        _isPlaying = false;
        _countdown = 0;
        _countdownTimer?.cancel();
        _scrollController.jumpTo(_scrollController.offset);
      });
      return;
    }

    setState(() {
      if (_isPlaying) {
        _isPlaying = false;
        _countdown = 0;
        _countdownTimer?.cancel();
        _scrollController.jumpTo(_scrollController.offset);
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

  @override
  Widget build(BuildContext context) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Full Screen Camera Preview (Perfected Scaling)
          Positioned.fill(
            child: _cameraController!.value.isInitialized
                ? Container(
                    color: Colors.black,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return Transform.scale(
                          scale: _calculateCameraScale(context),
                          child: Center(
                            child: Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.rotationY(_cameraController!.description.lensDirection == CameraLensDirection.front ? 3.14159 : 0),
                              child: CameraPreview(_cameraController!),
                            ),
                          ),
                        );
                      },
                    ),
                  )
                : const Center(child: CircularProgressIndicator(color: Colors.white)),
          ),

          // Professional Grid (Rule of Thirds)
          Positioned.fill(
            child: IgnorePointer(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Stack(
                    children: [
                      Positioned(top: constraints.maxHeight / 3, left: 0, right: 0, child: Container(height: 1, color: Colors.white.withOpacity(0.15))),
                      Positioned(top: 2 * constraints.maxHeight / 3, left: 0, right: 0, child: Container(height: 1, color: Colors.white.withOpacity(0.15))),
                      Positioned(left: constraints.maxWidth / 3, top: 0, bottom: 0, child: Container(width: 1, color: Colors.white.withOpacity(0.15))),
                      Positioned(left: 2 * constraints.maxWidth / 3, top: 0, bottom: 0, child: Container(width: 1, color: Colors.white.withOpacity(0.15))),
                    ],
                  );
                }
              ),
            ),
          ),
          
          // Professional Ultra-Soft Vignette
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.4), // Very soft top
                    Colors.black.withOpacity(0.0), // Crystal clear middle
                    Colors.black.withOpacity(0.5), // Subtle bottom
                  ],
                  stops: const [0.0, 0.4, 1.0],
                ),
              ),
            ),
          ),

          // Prompter Text Area with Focus Zone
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
                          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 300), // Reduced vertical padding
                          child: Text(
                            widget.content,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: _fontSize,
                              color: Color(int.parse(_fontColor)),
                              fontWeight: FontWeight.w600, // Slightly cleaner weight
                              height: 1.5,
                              shadows: [
                                Shadow(color: Colors.black.withOpacity(0.8), blurRadius: 10, offset: const Offset(0, 4)),
                              ],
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
                                Colors.blueAccent.withOpacity(0.0),
                                Colors.blueAccent.withOpacity(0.1),
                                Colors.blueAccent.withOpacity(0.0),
                              ],
                            ),
                            border: Border.symmetric(
                              horizontal: BorderSide(color: Colors.white24, width: 0.5),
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

          // Top Info Bar (Professional look)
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
                      icon: const Icon(Icons.close, color: Colors.white, size: 28),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black38,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.hd, color: Colors.white70, size: 16),
                          const SizedBox(width: 6),
                          const Text('1080p HD', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (_isRecording)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.3), blurRadius: 10)],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.fiber_manual_record, color: Colors.white, size: 14),
                        const SizedBox(width: 8),
                        Text(_formatDuration(_recordingDuration), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  )
                else
                  const Text('READY', style: TextStyle(color: Colors.white54, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              ],
            ),
          ),

          // Countdown
          if (_countdown > 0)
            Center(
              child: Container(
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: Colors.black45,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Text(
                  '$_countdown',
                  style: const TextStyle(color: Colors.white, fontSize: 80, fontWeight: FontWeight.bold),
                ),
              ),
            ),

          // Modern Glass Controls
          Positioned(
            bottom: 40,
            left: 30,
            right: 30,
            child: GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Back
                  IconButton(
                    icon: const Icon(Icons.flip_camera_ios_outlined, color: Colors.white),
                    onPressed: _switchCamera,
                    tooltip: 'Switch Camera',
                  ),
                  
                  // Primary Record Button
                  GestureDetector(
                    onTap: _toggleRecording,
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
                          width: _isRecording ? 30 : 54,
                          height: _isRecording ? 30 : 54,
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(_isRecording ? 8 : 30),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Mini Settings
                  IconButton(
                    icon: const Icon(Icons.tune, color: Colors.white),
                    onPressed: () {
                      // Show mini overlay settings
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
