  void _cycleTimer() {
    if (_isRecording) return;
    setState(() {
      if (_timerCountdown == 0) {
        _timerCountdown = 3;
      } else if (_timerCountdown == 3) {
        _timerCountdown = 10;
      } else {
        _timerCountdown = 0;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 900),
        content: Text(_timerCountdown == 0 ? 'Timer Off' : 'Timer set to ${_timerCountdown}s'),
      ),
    );
  }

  void _startRecordingTimer() {
    _seconds = 0;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted) return;
      setState(() => _seconds++);
      if (_seconds >= _maxDurationSec && _isRecording) {
        await _stopAndFinishVideo();
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _seconds = 0;
  }

  String _formatTime(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  Future<void> _stopAndFinishVideo() async {
    if (_controller == null || !_isRecording) return;
    final XFile video = await _controller!.stopVideoRecording();
    _stopTimer();
    await _stopSelectedAudio();
    setState(() => _isRecording = false);
    _done(File(video.path), true, _isFront);
  }

  Future<void> _onCaptureTap() async {
    if (_controller == null || !_isCameraReady) return;
    if (_selectedCaptureTab == 'TEXT') {
      _openTextPostDialog();
      return;
    }
    if (!_isVideoMode) {
      final XFile photo = await _controller!.takePicture();
      await _stopSelectedAudio();
      _done(File(photo.path), false, _isFront);
    } else if (!_isRecording) {
      if (_timerCountdown > 0) {
        for (int i = _timerCountdown; i > 0; i--) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              duration: const Duration(milliseconds: 850),
              content: Text('Starting in $i...', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          );
          await Future.delayed(const Duration(seconds: 1));
        }
      }
      await _controller!.startVideoRecording();
      if (_selectedSoundUrl != null && _selectedSoundUrl!.isNotEmpty) {
        await _playSelectedAudio();
      }
      _startRecordingTimer();
      setState(() => _isRecording = true);
    } else {
      await _stopAndFinishVideo();
    }
  }

  Future<void> _pickFromGallery() async {
    if (_isRecording) return;
    final XFile? picked = await ImagePicker().pickMedia();
    if (picked != null) {
      await _stopSelectedAudio();
      final p = picked.path.toLowerCase();
      final isVid = p.endsWith('.mp4') || p.endsWith('.mov') || p.endsWith('.avi') || p.endsWith('.mkv');
      _done(File(picked.path), isVid, false);
    }
  }

  void _done(File file, bool isVideo, bool isFront) {
    widget.onMediaReady?.call(file, isVideo, _selectedSound);
    Navigator.pop(context, {
      'file': file,
      'isVideo': isVideo,
      'sound': _selectedSound,
      'soundUrl': _selectedSoundUrl ?? '',
      'isFront': isFront,
    });
  }

  Future<void> _openSoundPicker() async {
    await _stopSelectedAudio();
    if (!mounted) return;
    final selected = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SearchScreen()),
    );
    if (selected != null && selected is Map && mounted) {
      final track = selected['trackName'] ?? 'Sound';
      final artist = selected['artistName'] ?? '';
      final preview = selected['previewUrl']?.toString() ?? '';
      setState(() {
        _selectedSound = artist.toString().isNotEmpty ? '$track - $artist' : '$track';
        _selectedSoundUrl = preview;
      });
      if (preview.isNotEmpty) {
        await _playSelectedAudio();
      }
    }
  }

  void _openTextPostDialog() {
    final txtCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text('Create Text Story', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: txtCtrl,
          maxLines: 4,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Write your thoughts, quotes, or status...',
            hintStyle: TextStyle(color: Colors.white38),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFE2C55)),
            onPressed: () {
              Navigator.pop(ctx);
              _pickFromGallery();
            },
            child: const Text('Choose Background Photo', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _bgAudioPlayer.dispose();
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
          if (_showGrid)
            IgnorePointer(
              child: CustomPaint(
                size: Size.infinite,
                painter: _CameraGridPainter(),
              ),
            ),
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
                          onPressed: () async {
                            await _stopSelectedAudio();
                            if (context.mounted) Navigator.pop(context);
                          },
                        ),
                        GestureDetector(
                          onTap: _openSoundPicker,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 220),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _isAudioPlaying ? Icons.volume_up : Icons.music_note,
                                  color: _isAudioPlaying ? const Color(0xFF00F2EA) : Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    _selectedSound == 'Add sound' ? 'Add sound' : _selectedSound,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                                  ),
                                ),
                                if (_selectedSound != 'Add sound') ...[
                                  const SizedBox(width: 6),
                                  const Text('Change', style: TextStyle(color: Color(0xFFFE2C55), fontSize: 11, fontWeight: FontWeight.bold)),
                                ],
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
                        child: Text(
                          '${_formatTime(_seconds)} / ${_formatTime(_maxDurationSec)}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 10,
            top: 90,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(22)),
              child: Column(
                children: [
                  _rightBtn(Icons.flip_camera_ios, 'Flip', _flipCamera),
                  const SizedBox(height: 14),
                  _rightBtn(_isFlashOn ? Icons.flash_on : Icons.flash_off, 'Flash', _toggleFlash),
                  const SizedBox(height: 14),
                  _rightBtn(Icons.timer, _timerCountdown == 0 ? 'Timer' : '${_timerCountdown}s', _cycleTimer),
                  const SizedBox(height: 14),
                  _rightBtn(_showGrid ? Icons.grid_on : Icons.grid_off, 'Grid', () => setState(() => _showGrid = !_showGrid)),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 36,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      itemCount: _captureModes.length,
                      itemBuilder: (context, idx) {
                        final mode = _captureModes[idx];
                        final selected = _selectedCaptureTab == mode;
                        return GestureDetector(
                          onTap: () {
                            if (_isRecording) return;
                            setState(() {
                              _selectedCaptureTab = mode;
                              if (mode == '10m') _maxDurationSec = 600;
                              if (mode == '60s') _maxDurationSec = 60;
                              if (mode == '15s') _maxDurationSec = 15;
                            });
                          },
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: selected ? Colors.white24 : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              mode,
                              style: TextStyle(
                                color: selected ? Colors.white : Colors.white60,
                                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 90,
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        GestureDetector(
                          onTap: _pickFromGallery,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: Colors.white24,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.white, width: 1.5),
                                ),
                                child: const Icon(Icons.photo_library, color: Colors.white),
                              ),
                              const SizedBox(height: 4),
                              const Text('Gallery', style: TextStyle(color: Colors.white, fontSize: 11)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        GestureDetector(
                          onTap: _onCaptureTap,
                          child: Container(
                            width: 78,
                            height: 78,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _isVideoMode ? const Color(0xFFFE2C55) : Colors.white,
                                width: 4,
                              ),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: _isVideoMode ? const Color(0xFFFE2C55) : Colors.white,
                                borderRadius: BorderRadius.circular(_isRecording ? 10 : 40),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: _filters.length,
                            itemBuilder: (context, idx) {
                              final f = _filters[idx];
                              final active = _selectedFilterIndex == idx;
                              return GestureDetector(
                                onTap: () => setState(() => _selectedFilterIndex = idx),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: f['color'] as Color,
                                          border: Border.all(
                                            color: active ? const Color(0xFFFE2C55) : Colors.white70,
                                            width: active ? 3 : 1.5,
                                          ),
                                        ),
                                        child: const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        f['name'],
                                        style: TextStyle(
                                          color: active ? const Color(0xFFFE2C55) : Colors.white70,
                                          fontSize: 10,
                                          fontWeight: active ? FontWeight.bold : FontWeight.normal,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: ['CAMERA', 'CREATE'].map((m) {
                      final active = _bottomMode == m;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _bottomMode = m);
                          if (m == 'CREATE') {
                            showModalBottomSheet(
                              context: context,
                              backgroundColor: Colors.transparent,
                              builder: (ctx) => TemplatesSheet(
                                onSelectTemplate: (song, effect, caption) async {
                                  await _stopSelectedAudio();
                                  if (!mounted) return;
                                  setState(() {
                                    _selectedSound = song;
                                    final fIdx = _filters.indexWhere((e) => e['name'] == effect);
                                    if (fIdx != -1) _selectedFilterIndex = fIdx;
                                    _bottomMode = 'CAMERA';
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Template applied: $song ($effect)')),
                                  );
                                },
                              ),
                            ).then((value) {
                              if (mounted) setState(() => _bottomMode = 'CAMERA');
                            });
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                            Text(
                              m == 'CREATE' ? 'CREATE (Templates)' : 'CAMERA',
                              style: TextStyle(
                                color: active ? Colors.white : Colors.white54,
                                fontWeight: active ? FontWeight.bold : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: active ? Colors.white : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _rightBtn(IconData icon, String label, VoidCallback onTap) => GestureDetector(
  onTap: onTap,
  child: Column(
    children: [
      Icon(icon, color: Colors.white, size: 26),
      const SizedBox(height: 3),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
    ],
  ),
);
}

class _CameraGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    canvas.drawLine(Offset(size.width / 3, 0), Offset(size.width / 3, size.height), paint);
    canvas.drawLine(Offset(2 * size.width / 3, 0), Offset(2 * size.width / 3, size.height), paint);
    canvas.drawLine(Offset(0, size.height / 3), Offset(size.width, size.height / 3), paint);
    canvas.drawLine(Offset(0, 2 * size.height / 3), Offset(size.width, 2 * size.height / 3), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
