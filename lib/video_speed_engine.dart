import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class FastVideoCache {
  static final Map<String, VideoPlayerController> _cache = {};
  static const int _maxCacheSize = 4;

  static String optimizeVideoUrl(String url) {
    if (url.contains('cloudinary.com') && url.contains('/video/upload/') && !url.contains('q_auto')) {
      return url.replaceFirst('/video/upload/', '/video/upload/q_auto:good,f_auto,vc_auto/');
    }
    return url;
  }

  /// Preload next video in background for instant playback
  static Future<void> preloadNext(String url) async {
    if (url.isEmpty) return;
    final fastUrl = optimizeVideoUrl(url);
    if (_cache.containsKey(fastUrl)) return;

    if (_cache.length >= _maxCacheSize) {
      final oldestKey = _cache.keys.first;
      final oldestCtrl = _cache.remove(oldestKey);
      oldestCtrl?.dispose();
    }

    try {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(fastUrl),
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      _cache[fastUrl] = controller;
      await controller.initialize();
      await controller.setLooping(true);
    } catch (_) {
      _cache.remove(fastUrl);
    }
  }

  /// Retrieve preloaded controller or create an optimized new one
  static VideoPlayerController getController(String url) {
    final fastUrl = optimizeVideoUrl(url);
    final existing = _cache.remove(fastUrl);
    if (existing != null) {
      return existing;
    }
    return VideoPlayerController.networkUrl(
      Uri.parse(fastUrl),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
  }

  /// Dispose all cached controllers
  static void disposeAll() {
    for (var controller in _cache.values) {
      controller.dispose();
    }
    _cache.clear();
  }
}

/// TikTok style Cyan-Pink circular loader
class TikTokProSpinner extends StatefulWidget {
  const TikTokProSpinner({super.key});

  @override
  State<TikTokProSpinner> createState() => _TikTokProSpinnerState();
}

class _TikTokProSpinnerState extends State<TikTokProSpinner>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _animController,
        builder: (context, child) {
          final offset = (_animController.value - 0.5) * 18;
          return SizedBox(
            width: 48,
            height: 24,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: Offset(offset, 0),
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: const BoxDecoration(
                      color: Color(0xFF00F2EA),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(-offset, 0),
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF0050),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Auto network detector, offline banner, and buffering indicator
class TikTokNetIndicator extends StatefulWidget {
  final Widget? child;
  final VoidCallback? onRetry;
  final VoidCallback? onInternetRestored;
  final bool isVideoBuffering;

  const TikTokNetIndicator({
    super.key,
    this.child,
    this.onRetry,
    this.onInternetRestored,
    this.isVideoBuffering = false,
  });

  @override
  State<TikTokNetIndicator> createState() => _TikTokNetIndicatorState();
}

class _TikTokNetIndicatorState extends State<TikTokNetIndicator> {
  bool _isOffline = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _checkInternet();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _checkInternet());
  }

  void _triggerRestoreCallbacks() {
    if (widget.onRetry != null) widget.onRetry!();
    if (widget.onInternetRestored != null) widget.onInternetRestored!();
  }

  Future<void> _checkInternet() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 2));
      final connected = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      if (mounted && _isOffline == connected) {
        setState(() => _isOffline = !connected);
        if (connected) {
          _triggerRestoreCallbacks();
        }
      }
    } catch (_) {
      if (mounted && !_isOffline) {
        setState(() => _isOffline = true);
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Widget _buildOfflineCard() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 28),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: const Color(0xFF161616).withOpacity(0.95),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, color: Color(0xFFFF0050), size: 44),
            const SizedBox(height: 10),
            const Text(
              'No Internet Connection',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Turn on Wi-Fi or Mobile Data to watch videos.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () {
                _checkInternet();
                _triggerRestoreCallbacks();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF0050),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              icon: const Icon(Icons.refresh, color: Colors.white, size: 18),
              label: const Text(
                'Retry',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusOverlay(BuildContext context) {
    if (_isOffline) {
      return _buildOfflineCard();
    }
    if (widget.isVideoBuffering) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: TikTokProSpinner(),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.child == null) {
      return _buildStatusOverlay(context);
    }
    return Stack(
      children: [
        widget.child!,
        if (_isOffline) _buildOfflineCard(),
        if (!_isOffline && widget.isVideoBuffering)
          const Center(child: TikTokProSpinner()),
      ],
    );
  }
}
