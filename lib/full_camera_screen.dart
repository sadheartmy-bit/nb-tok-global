import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:audioplayers/audioplayers.dart';
import 'search_screen.dart';
import 'extra_features.dart';

class FullCameraScreen extends StatefulWidget {
  final Function(File file, bool isVideo, String soundName)? onMediaReady;
  final String? initialSong;
  final String? initialSongUrl;
  const FullCameraScreen({super.key, this.onMediaReady, this.initialSong, this.initialSongUrl});

  @override
  State<FullCameraScreen> createState() => _FullCameraScreenState();
}

class _FullCameraScreenState extends State<FullCameraScreen> {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  int _camIdx = 0;
  bool _ready = false, _recording = false, _flash = false, _grid = false, _playing = false;
  int _timerSec = 0, _maxSec = 15, _ms = 0, _filterIdx = 0;
  String _tab = '15s', _bottomTab = 'CAMERA', _sound = 'Add sound';
  String? _soundUrl;
  Timer? _timer;
  final AudioPlayer _player = AudioPlayer();

  final List<String> _modes = ['10m', '60s', '30s', '15s', 'PHOTO', 'TEXT'];
  final List<Map<String, dynamic>> _filters = [
    {'name': 'Normal', 'color': Colors.white24, 'm': <double>[1,0,0,0,0, 0,1,0,0,0, 0,0,1,0,0, 0,0,0,1,0]},
    {'name': 'Warm', 'color': Colors.orangeAccent, 'm': <double>[1.2,0,0,0,15, 0,1.05,0,0,5, 0,0,0.85,0,0, 0,0,0,1,0]},
    {'name': 'Cool', 'color': Colors.cyanAccent, 'm': <double>[0.85,0,0,0,0, 0,1.0,0,0,5, 0,0,1.25,0,15, 0,0,0,1,0]},
    {'name': 'Vivid', 'color': Colors.pinkAccent, 'm': <double>[1.3,0,0,0,-10, 0,1.3,0,0,-10, 0,0,1.3,0,-10, 0,0,0,1,0]},
    {'name': 'Golden', 'color': Colors.amber, 'm': <double>[1.25,0.1,0,0,12, 0,1.15,0,0,8, 0,0,0.8,0,0, 0,0,0,1,0]},
    {'name': 'Neon', 'color': Colors.purpleAccent, 'm': <double>[1.1,0,0.2,0,10, 0,0.9,0.2,0,5, 0.2,0,1.3,0,15, 0,0,0,1,0]},
    {'name': 'Vintage', 'color': Colors.brown, 'm': <double>[0.9,0.3,0.1,0,10, 0.2,0.8,0.1,0,10, 0.1,0.2,0.6,0,5, 0,0,0,1,0]},
    {'name': 'B&W', 'color': Colors.grey, 'm': <double>[0.33,0.59,0.11,0,0, 0.33,0.59,0.11,0,0, 0.33,0.59,0.11,0,0, 0,0,0,1,0]},
  ];

  @override
  void initState() {
    super.initState();
    _sound = widget.initialSong ?? 'Add sound';
    _soundUrl = widget.initialSongUrl;
    _initCam();
    if (_soundUrl != null && _soundUrl!.isNotEmpty) _playAudio();
  }

  Future<void> _playAudio() async {
    if (_soundUrl == null || _soundUrl!.isEmpty) return;
    try {
      await _player.stop();
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.play(UrlSource(_soundUrl!));
      if (mounted) setState(() => _playing = true);
    } catch (_) {}
  }

  Future<void> _stopAudio() async {
    try {
      await _player.stop();
      if (mounted) setState(() => _playing = false);
    } catch (_) {}
  }

  Future<void> _initCam() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) await _setupCam(_cameras[_camIdx]);
    } catch (_) {}
  }

  Future<void> _setupCam(CameraDescription cam) async {
    final old = _controller;
    final next = CameraController(cam, ResolutionPreset.high, enableAudio: true);
    await old?.dispose();
    if (!mounted) return;
    setState(() => _ready = false);
    try {
      await next.initialize();
      if (mounted) setState(() { _controller = next; _ready = true; });
    } catch (_) {}
  }

  bool get _isFront => _cameras.isNotEmpty && _cameras[_camIdx].lensDirection == CameraLensDirection.front;
  bool get _isVideo => _tab != 'PHOTO';
  int get _sec => _ms ~/ 1000;
  double get _progress => (_ms / (_maxSec * 1000)).clamp(0.0, 1.0);

  void _flip() {
    if (_cameras.length < 2 || _recording) return;
    _camIdx = (_camIdx + 1) % _cameras.length;
    _setupCam(_cameras[_camIdx]);
  }

  Future<void> _toggleFlash() async {
    if (_controller == null || !_ready) return;
    _flash = !_flash;
    await _controller!.setFlashMode(_flash ? FlashMode.torch : FlashMode.off);
    setState(() {});
  }

  void _cycleTimer() {
    if (_recording) return;
    setState(() => _timerSec = _timerSec == 0 ? 3 : (_timerSec == 3 ? 10 : 0));
  }

  Future<void> _finishVideo() async {
    if (_controller == null || !_recording) return;
    _timer?.cancel();
    setState(() => _recording = false);
    final v = await _controller!.stopVideoRecording();
    await _stopAudio();
    if (mounted) setState(() => _ms = 0);
    _done(File(v.path), true, _isFront);
  }

  Future<void> _onCapture() async {
    if (_controller == null || !_ready) return;
    if (_tab == 'TEXT') { _pickGallery(); return; }
    if (!_isVideo) {
      final p = await _controller!.takePicture();
      await _stopAudio();
      _done(File(p.path), false, _isFront);
    } else if (!_recording) {
      if (_timerSec > 0) await Future.delayed(Duration(seconds: _timerSec));
      await _controller!.startVideoRecording();
      if (_soundUrl != null && _soundUrl!.isNotEmpty) await _playAudio();
      _ms = 0;
      _timer = Timer.periodic(const Duration(milliseconds: 100), (_) async {
        if (!mounted) return;
        setState(() => _ms += 100);
        if (_ms >= _maxSec * 1000) await _finishVideo();
      });
      setState(() => _recording = true);
    } else {
      await _finishVideo();
    }
  }
  Future<void> _pickGallery() async {
    if (_recording) return;
    final picked = await ImagePicker().pickMedia();
    if (picked != null) {
      await _stopAudio();
      final p = picked.path.toLowerCase();
      _done(File(picked.path), p.endsWith('.mp4') || p.endsWith('.mov') || p.endsWith('.avi'), false);
    }
  }

  void _done(File f, bool vid, bool front) {
    widget.onMediaReady?.call(f, vid, _sound);
    if (mounted) {
      Navigator.pop(context, {'file': f, 'isVideo': vid, 'sound': _sound, 'soundUrl': _soundUrl ?? '', 'isFront': front});
    }
  }

  Future<void> _pickSound() async {
    await _stopAudio();
    if (!mounted) return;
    final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen()));
    if (res != null && res is Map && mounted) {
      final t = res['trackName'] ?? 'Sound';
      final a = res['artistName'] ?? '';
      final u = res['previewUrl']?.toString() ?? '';
      setState(() { _sound = a.toString().isNotEmpty ? '$t - $a' : '$t'; _soundUrl = u; });
      if (u.isNotEmpty) await _playAudio();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _player.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        if (_ready && _controller != null)
          Center(child: AspectRatio(aspectRatio: 1 / _controller!.value.aspectRatio, child: Transform(alignment: Alignment.center, transform: _isFront ? Matrix4.rotationY(math.pi) : Matrix4.identity(), child: ColorFiltered(colorFilter: ColorFilter.matrix(_filters[_filterIdx]['m']), child: CameraPreview(_controller!)))))
        else const Center(child: CircularProgressIndicator(color: Color(0xFFFE2C55))),
        if (_grid) IgnorePointer(child: CustomPaint(size: Size.infinite, painter: _GridPainter())),
        SafeArea(child: Align(alignment: Alignment.topCenter, child: Padding(padding: const EdgeInsets.all(10), child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            IconButton(icon: const Icon(Icons.close, color: Colors.white, size: 28), onPressed: () async { await _stopAudio(); if (context.mounted) Navigator.pop(context); }),
            GestureDetector(onTap: _pickSound, child: Container(constraints: const BoxConstraints(maxWidth: 220), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white24)), child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(_playing ? Icons.volume_up : Icons.music_note, color: _playing ? const Color(0xFF00F2EA) : Colors.white, size: 18),
              const SizedBox(width: 6),
              Flexible(child: Text(_sound, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13))),
            ]))),
            const SizedBox(width: 44),
          ]),
          if (_recording) Container(margin: const EdgeInsets.only(top: 6), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFFE2C55), borderRadius: BorderRadius.circular(12)), child: Text('${(_sec ~/ 60).toString().padLeft(2, '0')}:${(_sec % 60).toString().padLeft(2, '0')} / ${(_maxSec ~/ 60).toString().padLeft(2, '0')}:${(_maxSec % 60).toString().padLeft(2, '0')}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
        ])))),
        Positioned(right: 10, top: 90, child: Container(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6), decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(22)), child: Column(children: [
          _sideBtn(Icons.flip_camera_ios, 'Flip', _flip),
          const SizedBox(height: 14),
          _sideBtn(_flash ? Icons.flash_on : Icons.flash_off, 'Flash', _toggleFlash),
          const SizedBox(height: 14),
          _sideBtn(Icons.timer, _timerSec == 0 ? 'Timer' : '${_timerSec}s', _cycleTimer),
          const SizedBox(height: 14),
          _sideBtn(_grid ? Icons.grid_on : Icons.grid_off, 'Grid', () => setState(() => _grid = !_grid)),
        ]))),
        Align(alignment: Alignment.bottomCenter, child: SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(height: 34, child: ListView.builder(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 24), itemCount: _modes.length, itemBuilder: (_, i) {
            final m = _modes[i], sel = _tab == m;
            return GestureDetector(
              onTap: () {
                if (_recording) return;
                setState(() {
                  _tab = m;
                  _maxSec = m == '10m' ? 600 : (m == '60s' ? 60 : (m == '30s' ? 30 : 15));
                });
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 6),
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(color: sel ? Colors.white24 : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                child: Text(m, style: TextStyle(color: sel ? Colors.white : Colors.white60, fontWeight: sel ? FontWeight.bold : FontWeight.normal, fontSize: 13)),
              ),
            );
          })),
          const SizedBox(height: 8),
          SizedBox(height: 86, child: Row(children: [
            const SizedBox(width: 16),
            GestureDetector(onTap: _pickGallery, child: Column(mainAxisSize: MainAxisSize.min, children: [Container(width: 46, height: 46, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white, width: 1.5)), child: const Icon(Icons.photo_library, color: Colors.white)), const SizedBox(height: 4), const Text('Gallery', style: TextStyle(color: Colors.white, fontSize: 11))])),
            const SizedBox(width: 14),
            GestureDetector(
              onTap: _onCapture,
              child: SizedBox(
                width: 82,
                height: 82,
                child: Stack(alignment: Alignment.center, children: [
                  SizedBox(
                    width: 80,
                    height: 80,
                    child: CircularProgressIndicator(
                      value: _recording ? _progress : 0.0,
                      strokeWidth: 5,
                      backgroundColor: _isVideo ? const Color(0xFFFE2C55).withOpacity(0.35) : Colors.white,
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFE2C55)),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: _recording ? 32 : 62,
                    height: _recording ? 32 : 62,
                    decoration: BoxDecoration(
                      color: _isVideo ? const Color(0xFFFE2C55) : Colors.white,
                      borderRadius: BorderRadius.circular(_recording ? 8 : 31),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: ListView.builder(scrollDirection: Axis.horizontal, itemCount: _filters.length, itemBuilder: (ctx, i) {
              final f = _filters[i], act = _filterIdx == i;
              return GestureDetector(onTap: () => setState(() => _filterIdx = i), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6), child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 44, height: 44, decoration: BoxDecoration(shape: BoxShape.circle, color: f['color'], border: Border.all(color: act ? const Color(0xFFFE2C55) : Colors.white70, width: act ? 3 : 1.5)), child: const Icon(Icons.auto_awesome, color: Colors.white, size: 18)),
                const SizedBox(height: 3),
                Text(f['name'], style: TextStyle(color: act ? const Color(0xFFFE2C55) : Colors.white70, fontSize: 10)),
              ])));
            })),
          ])),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: ['CAMERA', 'CREATE'].map((m) => GestureDetector(onTap: () {
            setState(() => _bottomTab = m);
            if (m == 'CREATE') {
              showModalBottomSheet(context: context, backgroundColor: Colors.transparent, builder: (ctx) => TemplatesSheet(onSelectTemplate: (song, effect, cap) async {
                await _stopAudio();
                if (!mounted) return;
                setState(() { _sound = song; final idx = _filters.indexWhere((e) => e['name'] == effect); if (idx != -1) _filterIdx = idx; _bottomTab = 'CAMERA'; });
              })).then((val) { if (mounted) setState(() => _bottomTab = 'CAMERA'); });
            }
          }, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6), child: Text(m == 'CREATE' ? 'CREATE (Templates)' : 'CAMERA', style: TextStyle(color: _bottomTab == m ? Colors.white : Colors.white54, fontWeight: _bottomTab == m ? FontWeight.bold : FontWeight.normal, fontSize: 13))))).toList()),
        ]))),
      ]),
    );
  }

  Widget _sideBtn(IconData icon, String label, VoidCallback onTap) => GestureDetector(onTap: onTap, child: Column(children: [Icon(icon, color: Colors.white, size: 25), const SizedBox(height: 3), Text(label, style: const TextStyle(color: Colors.white, fontSize: 11))]));
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white24..strokeWidth = 1;
    canvas.drawLine(Offset(size.width / 3, 0), Offset(size.width / 3, size.height), p);
    canvas.drawLine(Offset(2 * size.width / 3, 0), Offset(2 * size.width / 3, size.height), p);
    canvas.drawLine(Offset(0, size.height / 3), Offset(size.width, size.height / 3), p);
    canvas.drawLine(Offset(0, 2 * size.height / 3), Offset(size.width, 2 * size.height / 3), p);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
