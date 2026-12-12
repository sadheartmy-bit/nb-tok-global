import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// 1. Super-Fast Video Pre-loader Cache
class FastVideoCache {
  static final Map<String, VideoPlayerController> _pool = {};

  static VideoPlayerController getController(String url) {
    if (_pool.containsKey(url) && _pool[url]!.value.isInitialized) {
      return _pool[url]!;
    }
    final ctrl = VideoPlayerController.networkUrl(Uri.parse(url));
    _pool[url] = ctrl;
    return ctrl;
  }

  /// Pre-load next video in background so it plays instantly on swipe
  static Future<void> preloadNext(String? nextUrl) async {
    if (nextUrl == null || nextUrl.isEmpty || _pool.containsKey(nextUrl)) return;
    try {
      final ctrl = VideoPlayerController.networkUrl(Uri.parse(nextUrl));
      _pool[nextUrl] = ctrl;
      await ctrl.initialize();
      ctrl.setLooping(true);
    } catch (_) {
      _pool.remove(nextUrl);
    }
  }
}

/// 2. TikTok Style Professional Dual-Color Spinner (Cyan + Pink)
class TikTokProSpinner extends StatefulWidget {
  const TikTokProSpinner({super.key});
  @override
  State<TikTokProSpinner> createState() => _TikTokProSpinnerState();
}

class _TikTokProSpinnerState extends State<TikTokProSpinner> with SingleTickerProviderStateMixin {
  late AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.black54,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white12),
      ),
      child: RotationTransition(
        turns: _anim,
        child: SizedBox(
          width: 34,
          height: 34,
          child: ShaderMask(
            shaderCallback: (rect) => const SweepGradient(
              colors: [Colors.cyanAccent, Colors.pinkAccent, Colors.transparent],
            ).createShader(rect),
            child: const CircularProgressIndicator(
              strokeWidth: 3.5,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

/// 3. Automatic Network Monitor (Hidden when fast, Spinner when slow, Card when offline)
class TikTokNetIndicator extends StatefulWidget {
  final bool isVideoBuffering;
  final VoidCallback onInternetRestored;

  const TikTokNetIndicator({
    super.key,
    required this.isVideoBuffering,
    required this.onInternetRestored,
  });

  @override
  State<TikTokNetIndicator> createState() => _TikTokNetIndicatorState();
}

class _TikTokNetIndicatorState extends State<TikTokNetIndicator> {
  Timer? _timer;
  bool _isOffline = false;
  bool _isSlow = false;

  @override
  void initState() {
    super.initState();
    _checkConnection();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _checkConnection());
  }

  Future<void> _checkConnection() async {
    final sw = Stopwatch()..start();
    try {
      final res = await InternetAddress.lookup('google.com').timeout(const Duration(seconds: 3));
      sw.stop();
      final online = res.isNotEmpty && res[0].rawAddress.isNotEmpty;
      if (online) {
        final wasOffline = _isOffline;
        if (mounted) {
          setState(() {
            _isOffline = false;
            _isSlow = sw.elapsedMilliseconds > 1600;
          });
        }
        if (wasOffline) widget.onInternetRestored();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isOffline = true;
          _isSlow = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 1. Offline -> Show TikTok style clean centered card
    if (_isOffline) {
      return Center(
        child: GestureDetector(
          onTap: _checkConnection,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.wifi_off_rounded, color: Colors.white70, size: 36),
                SizedBox(height: 10),
                Text(
                  'No internet connection',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 4),
                Text(
                  'Tap to retry',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // 2. Slow Internet or Video Buffering -> Show Pro Spinning Loader
    if (_isSlow || widget.isVideoBuffering) {
      return const Center(child: TikTokProSpinner());
    }

    // 3. Fast & Playing -> Completely Clean Screen
    return const SizedBox.shrink();
  }
}
