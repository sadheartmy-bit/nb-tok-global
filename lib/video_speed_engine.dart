import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class FastVideoCache {
  static final Map<String, VideoPlayerController> _cache = {};

  /// Preload next video in background
  static Future<void> preloadNext(String url) async {
    if (url.isEmpty || _cache.containsKey(url)) return;

    try {
      final controller = VideoPlayerController.networkUrl(Uri.parse(url));
      _cache[url] = controller;
      await controller.initialize();
      controller.setLooping(true);
    } catch (e) {
      _cache.remove(url);
    }
  }

  /// Retrieve preloaded controller or create a new one
  static VideoPlayerController getController(String url) {
    final existing = _cache.remove(url);
    if (existing != null) {
      return existing;
    }
    return VideoPlayerController.networkUrl(Uri.parse(url));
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
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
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
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _checkInternet());
  }

  void _triggerRestoreCallbacks() {
    if (widget.onRetry != null) widget.onRetry!();
    if (widget.onInternetRestored != null) widget.onInternetRestored!();
  }

  Future<void> _checkInternet() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 3));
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

  Widget _buildBanner(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E).withOpacity(0.95),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: Colors.white70, size: 22),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'No internet connection',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Check your connection and try again.',
                  style: TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              _checkInternet();
              _triggerRestoreCallbacks();
            },
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFFF0050),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            child: const Text(
              'Retry',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusOverlay(BuildContext context) {
    if (_isOffline) {
      return _buildBanner(context);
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
        if (_isOffline)
          Positioned(
            top: MediaQuery.of(context).padding.top + 56,
            left: 0,
            right: 0,
            child: Material(
              color: Colors.transparent,
              child: _buildBanner(context),
            ),
          ),
        if (!_isOffline && widget.isVideoBuffering)
          const Center(child: TikTokProSpinner()),
      ],
    );
  }
}
