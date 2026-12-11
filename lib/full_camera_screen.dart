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
    } catch (_) {}
  }

  Future<void> _setupCameraController(CameraDescription camera) async {
    final prev = _controller;
    final next = CameraController(camera, ResolutionPreset.high, enableAudio: true);
    await prev?.dispose();
    if (!mounted) return;
    setState(() => _isCameraReady = false);
    try {
      await next.initialize();
      if (!mounted) return;
      setState(() {
        _controller = next;
        _isCameraReady = true;
      });
    } catch (_) {}
  }

  bool get _isFront => _cameras.isNotEmpty && _cameras[_selectedCameraIdx].lensDirection == CameraLensDirection.front;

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
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _seconds++));
  }

  void _stopTimer() {
    _timer?.cancel();
    _seconds = 0;
  }

  String _formatTime(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  Future<void> _onCaptureTap() async {
    if (_controller == null || !_isCameraReady) return;
    if (!_isVideoMode) {
      final XFile photo = await _controller!.takePicture();
      _done(File(photo.path), false, _isFront);
    } else if (!_isRecording) {
      await _controller!.startVideoRecording();
      _startTimer();
      setState(() => _isRecording = true);
    } else {
      final XFile video = await _controller!.stopVideoRecording();
      _stopTimer();
      setState(() => _isRecording = false);
      _done(File(video.path), true, _isFront);
    }
  }

  Future<void> _pickFromGallery() async {
    if (_isRecording) return;
    final XFile? picked = await ImagePicker().pickMedia();
    if (picked != null) {
      final p = picked.path.toLowerCase();
      _done(File(picked.path), p.endsWith('.mp4') || p.endsWith('.mov') || p.endsWith('.avi'), false);
    }
  }

  void _done(File file, bool isVideo, bool isFront) {
    widget.onMediaReady?.call(file, isVideo, _selectedSound);
    Navigator.pop(context, {'file': file, 'isVideo': isVideo, 'sound': _selectedSound, 'isFront': isFront});
  }

  void _pickSoundSheet() {
    final sounds = ['Original Sound 🎤', 'Nepal Vibes 🎵', 'Dubai Night Beat 🎶', 'Trending Viral Mix 🔥'];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (_) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Select Sound 🎵', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ...sounds.map((s) => ListTile(
            leading: const Icon(Icons.music_note, color: Color(0xFFFE2C55)),
            title: Text(s, style: const TextStyle(color: Colors.white)),
            onTap: () { setState(() => _selectedSound = s); Navigator.pop(context); },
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
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_isCameraReady && _controller != null)
            Center(
              child: AspectRatio(
                aspectRatio: 1 / _controller!.value.aspectRatio,
                child: Transform(
                  alignment: Alignment.center,
                  transform: _isFront ? Matrix4.rotationY(math.pi) : Matrix4.identity(),
                  child: ColorFiltered(
                    colorFilter: ColorFilter.matrix(_filters[_selectedFilterIndex]['matrix']),
                    child: CameraPreview(_controller!),
                  ),
                ),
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
                        IconButton(icon: const Icon(Icons.close, color: Colors.white, size: 30), onPressed: () => Navigator.pop(context)),
                        GestureDetector(
                          onTap: _pickSoundSheet,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                            child: Row(children: [
                              const Icon(Icons.music_note, color: Colors.white, size: 18),
                              const SizedBox(width: 6),
                              Text(_selectedSound, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                            ]),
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
            left: 12,
            top: 130,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(22)),
              child: Column(
                children: [
                  _leftBtn(Icons.photo_camera, 'Photo', !_isVideoMode, () => setState(() => _isVideoMode = false)),
                  const SizedBox(height: 16),
                  _leftBtn(Icons.videocam, 'Video', _isVideoMode, () => setState(() => _isVideoMode = true)),
                ],
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: 130,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(22)),
              child: Column(
                children: [
                  _rightBtn(Icons.flip_camera_ios, 'Flip', _flipCamera),
                  const SizedBox(height: 16),
                  _rightBtn(_isFlashOn ? Icons.flash_on : Icons.flash_off, 'Flash', _toggleFlash),
                  const SizedBox(height: 16),
                  _rightBtn(Icons.auto_awesome, _filters[_selectedFilterIndex]['name'], () => setState(() => _selectedFilterIndex = (_selectedFilterIndex + 1) % _filters.length)),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 32),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  GestureDetector(
                    onTap: _pickFromGallery,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: 46, height: 46, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white, width: 1.5)), child: const Icon(Icons.photo_library, color: Colors.white)),
                        const SizedBox(height: 4),
                        const Text('Gallery', style: TextStyle(color: Colors.white, fontSize: 12)),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: _onCaptureTap,
                    child: Container(
                      width: 80,
                      height: 80,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _isVideoMode ? const Color(0xFFFE2C55) : Colors.white, width: 4)),
                      child: Container(decoration: BoxDecoration(color: _isVideoMode ? const Color(0xFFFE2C55) : Colors.white, borderRadius: BorderRadius.circular(_isRecording ? 10 : 40))),
                    ),
                  ),
                  const SizedBox(width: 46),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _leftBtn(IconData icon, String label, bool active, VoidCallback onTap) => GestureDetector(
    onTap: () { if (!_isRecording) onTap(); },
    child: Column(children: [
      Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: active ? const Color(0xFFFE2C55) : Colors.transparent, shape: BoxShape.circle), child: Icon(icon, color: Colors.white, size: 24)),
      const SizedBox(height: 4),
      Text(label, style: TextStyle(color: active ? Colors.white : Colors.white70, fontSize: 11, fontWeight: active ? FontWeight.bold : FontWeight.normal)),
    ]),
  );

  Widget _rightBtn(IconData icon, String label, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Column(children: [
      Icon(icon, color: Colors.white, size: 26),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
    ]),
  );
}
