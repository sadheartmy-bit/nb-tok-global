import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';

class FullCameraScreen extends StatefulWidget {
  final Function(File file, bool isVideo, String soundName)? onMediaReady;
  const FullCameraScreen({super.key, this.onMediaReady});

  @override
  State<FullCameraScreen> createState() => _FullCameraScreenState();
}

class _FullCameraScreenState extends State<FullCameraScreen> {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  int _selectedCameraIdx = 0;
  bool _isCameraReady = false;
  bool _isVideoMode = true;
  bool _isRecording = false;
  bool _isFlashOn = false;
  int _seconds = 0;
  Timer? _timer;
  String _selectedSound = 'Add Sound';
  int _selectedFilterIndex = 0;

  final List<Map<String, dynamic>> _filters = [
    {'name': 'Normal', 'matrix': <double>[1,0,0,0,0, 0,1,0,0,0, 0,0,1,0,0, 0,0,0,1,0]},
    {'name': 'Warm', 'matrix': <double>[1.2,0,0,0,15, 0,1.05,0,0,5, 0,0,0.85,0,0, 0,0,0,1,0]},
    {'name': 'Cool', 'matrix': <double>[0.85,0,0,0,0, 0,1.0,0,0,5, 0,0,1.25,0,15, 0,0,0,1,0]},
    {'name': 'B&W', 'matrix': <double>[0.33,0.59,0.11,0,0, 0.33,0.59,0.11,0,0, 0.33,0.59,0.11,0,0, 0,0,0,1,0]},
    {'name': 'Vivid', 'matrix': <double>[1.3,0,0,0,-10, 0,1.3,0,0,-10, 0,0,1.3,0,-10, 0,0,0,1,0]},
    {'name': 'Vintage', 'matrix': <double>[0.9,0.3,0.1,0,10, 0.2,0.8,0.1,0,10, 0.1,0.2,0.6,0,5, 0,0,0,1,0]},
  ];

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        await _setupCameraController(_cameras[_selectedCameraIdx]);
      }
    } catch (e) {
      debugPrint('Camera error: $e');
    }
  }

  Future<void> _setupCameraController(CameraDescription camera) async {
    final prevController = _controller;
    final newController = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: true,
    );
    await prevController?.dispose();
    if (!mounted) return;
    setState(() => _isCameraReady = false);
    try {
      await newController.initialize();
      if (!mounted) return;
      setState(() {
        _controller = newController;
        _isCameraReady = true;
      });
    } catch (e) {
      debugPrint('Controller init error: $e');
    }
  }

  void _flipCamera() {
    if (_cameras.length < 2 || _isRecording) return;
    _selectedCameraIdx = (_selectedCameraIdx + 1) % _cameras.length;
    _setupCameraController(_cameras[_selectedCameraIdx]);
  }

  Future<void> _toggleFlash() async {
    if (_controller == null || !_isCameraReady) return;
    _isFlashOn = !_isFlashOn;
    await _controller!.setFlashMode(_isFlashOn ? FlashMode.torch : FlashMode.off);
    setState(() {});
  }

  void _startTimer() {
    _seconds = 0;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _seconds++);
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _seconds = 0;
  }

  String _formatTime(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }
  Future<void> _onCaptureTap() async {
    if (_controller == null || !_isCameraReady) return;

    if (!_isVideoMode) {
      final XFile photo = await _controller!.takePicture();
      _handleCapturedMedia(File(photo.path), false);
    } else {
      if (!_isRecording) {
        await _controller!.startVideoRecording();
        _startTimer();
        setState(() => _isRecording = true);
      } else {
        final XFile video = await _controller!.stopVideoRecording();
        _stopTimer();
        setState(() => _isRecording = false);
        _handleCapturedMedia(File(video.path), true);
      }
    }
  }

  Future<void> _pickFromGallery() async {
    if (_isRecording) return;
    final picker = ImagePicker();
    final XFile? picked = await picker.pickMedia();
    if (picked != null) {
      final path = picked.path.toLowerCase();
      final isVid = path.endsWith('.mp4') || path.endsWith('.mov') || path.endsWith('.avi');
      _handleCapturedMedia(File(picked.path), isVid);
    }
  }

  void _handleCapturedMedia(File file, bool isVideo) {
    if (widget.onMediaReady != null) {
      widget.onMediaReady!(file, isVideo, _selectedSound);
    }
    Navigator.pop(context, {'file': file, 'isVideo': isVideo, 'sound': _selectedSound});
  }

  void _pickSoundSheet() {
    final sounds = ['Original Sound 🎤', 'Nepal Vibes 🎵', 'Dubai Night Beat 🎶', 'Trending Viral Mix 🔥'];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Select Sound 🎵', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...sounds.map((s) => ListTile(
            leading: const Icon(Icons.music_note, color: Color(0xFFFE2C55)),
            title: Text(s, style: const TextStyle(color: Colors.white)),
            onTap: () {
              setState(() => _selectedSound = s);
              Navigator.pop(context);
            },
          )),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFront = _cameras.isNotEmpty && _cameras[_selectedCameraIdx].lensDirection == CameraLensDirection.front;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_isCameraReady && _controller != null)
            Transform(
              alignment: Alignment.center,
              transform: isFront ? Matrix4.rotationY(math.pi) : Matrix4.identity(),
              child: ColorFiltered(
                colorFilter: ColorFilter.matrix(_filters[_selectedFilterIndex]['matrix']),
                child: CameraPreview(_controller!),
              ),
            )
          else
            const Center(child: CircularProgressIndicator(color: Color(0xFFFE2C55))),

          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white, size: 30),
                          onPressed: () => Navigator.pop(context),
                        ),
                        GestureDetector(
                          onTap: _pickSoundSheet,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                            child: Row(
                              children: [
                                const Icon(Icons.music_note, color: Colors.white, size: 18),
                                const SizedBox(width: 6),
                                Text(_selectedSound, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    if (_isRecording)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFFFE2C55), borderRadius: BorderRadius.circular(12)),
                        child: Text(_formatTime(_seconds), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
              ),
            ),
          ),

          Positioned(
            right: 12,
            top: 110,
            child: Column(
              children: [
                _sideTool(Icons.flip_camera_ios, 'Flip', _flipCamera),
                const SizedBox(height: 18),
                _sideTool(_isFlashOn ? Icons.flash_on : Icons.flash_off, 'Flash', _toggleFlash),
                const SizedBox(height: 18),
                _sideTool(Icons.auto_awesome, _filters[_selectedFilterIndex]['name'], () {
                  setState(() => _selectedFilterIndex = (_selectedFilterIndex + 1) % _filters.length);
                }),
              ],
            ),
          ),

          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _modeTab('Photo', !_isVideoMode, () => setState(() => _isVideoMode = false)),
                      const SizedBox(width: 24),
                      _modeTab('Video', _isVideoMode, () => setState(() => _isVideoMode = true)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      GestureDetector(
                        onTap: _pickFromGallery,
                        child: Column(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                              child: const Icon(Icons.photo_library, color: Colors.white),
                            ),
                            const SizedBox(height: 4),
                            const Text('Gallery', style: TextStyle(color: Colors.white, fontSize: 12)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: _onCaptureTap,
                        child: Container(
                          width: 78,
                          height: 78,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: _isVideoMode ? const Color(0xFFFE2C55) : Colors.white, width: 4),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: _isVideoMode ? const Color(0xFFFE2C55) : Colors.white,
                              borderRadius: BorderRadius.circular(_isRecording ? 10 : 40),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 44),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sideTool(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _modeTab(String title, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        if (!_isRecording) onTap();
      },
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              color: active ? Colors.white : Colors.white60,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
              fontSize: 15,
            ),
          ),
          if (active)
            Container(
              margin: const EdgeInsets.only(top: 4),
              width: 6,
              height: 6,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            ),
        ],
      ),
    );
  }
}
