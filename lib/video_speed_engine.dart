import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class VideoSpeedEngine {
  static final Map<String, VideoPlayerController> _preloadedControllers = {};

  /// अर्को भिडियो पहिले नै ब्याकग्राउन्डमा लोड गरेर राख्ने
  static Future<void> preloadVideo(String url) async {
    if (url.isEmpty || _preloadedControllers.containsKey(url)) return;

    try {
      final controller = VideoPlayerController.networkUrl(Uri.parse(url));
      _preloadedControllers[url] = controller;
      await controller.initialize();
      controller.setLooping(true);
    } catch (e) {
      _preloadedControllers.remove(url);
    }
  }

  /// लोड भइसकेको कन्ट्रोलर तुरुन्तै लिने
  static VideoPlayerController? getPreloadedController(String url) {
    return _preloadedControllers.remove(url);
  }

  /// मेमोरी सफा राख्ने
  static void disposeAll() {
    for (var controller in _preloadedControllers.values) {
      controller.dispose();
    }
    _preloadedControllers.clear();
  }
}

/// TikTok स्टाइल Cyan-Pink गोलो लोडर (नेट स्लो हुँदा देखिने)
class TikTokSpeedLoader extends StatefulWidget {
  const TikTokSpeedLoader({super.key});

  @override
  State<TikTokSpeedLoader> createState() => _TikTokSpeedLoaderState();
}

class _TikTokSpeedLoaderState extends State<TikTokSpeedLoader>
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
                    color: Color(0xFF00F2EA), // TikTok Cyan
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
                    color: Color(0xFFFF0050), // TikTok Pink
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

/// इन्टरनेट नभएको बेला देखिने TikTok स्टाइल कार्ड र अटो-सेन्सर
class SmartNetworkBanner extends StatefulWidget {
  final Widget child;
  final VoidCallback? onRetry;

  const SmartNetworkBanner({
    super.key,
    required this.child,
    this.onRetry,
  });

  @override
  State<SmartNetworkBanner> createState() => _SmartNetworkBannerState();
}

class _SmartNetworkBannerState extends State<SmartNetworkBanner> {
  bool _isOffline = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _checkInternet();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _checkInternet());
  }

  Future<void> _checkInternet() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 3));
      final connected = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      if (mounted && _isOffline == connected) {
        setState(() => _isOffline = !connected);
        if (connected && widget.onRetry != null) {
          widget.onRetry!();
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

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_isOffline)
          Positioned(
            top: MediaQuery.of(context).padding.top + 56,
            left: 20,
            right: 20,
            child: Material(
              color: Colors.transparent,
              child: Container(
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
                        if (widget.onRetry != null) widget.onRetry!();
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
              ),
            ),
          ),
      ],
    );
  }
}
