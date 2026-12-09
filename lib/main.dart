import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:share_plus/share_plus.dart';

void main() => runApp(const NBTokApp());

class NBTokApp extends StatelessWidget {
  const NBTokApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NB Tok',
      theme: ThemeData.dark(),
      home: const VideoFeedScreen(),
    );
  }
}

class VideoFeedScreen extends StatefulWidget {
  const VideoFeedScreen({super.key});

  @override
  State<VideoFeedScreen> createState() => _VideoFeedScreenState();
}

class _VideoFeedScreenState extends State<VideoFeedScreen> {
  final List<String> videoUrls = [
    'https://googleapis.com',
    'https://googleapis.com',
    'https://googleapis.com',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        scrollDirection: Axis.vertical,
        itemCount: videoUrls.length,
        itemBuilder: (context, index) {
          return VideoPlayerItem(url: videoUrls[index], index: index + 1);
        },
      ),
    );
  }
}

class VideoPlayerItem extends StatefulWidget {
  final String url;
  final int index;
  const VideoPlayerItem({super.key, required this.url, required this.index});

  @override
  State<VideoPlayerItem> createState() => _VideoPlayerItemState();
}

class _VideoPlayerItemState extends State<VideoPlayerItem> {
  late VideoPlayerController _controller;
  bool isStarred = false;
  int starCount = 1200;
  final List<String> comments = ['दामी छ NB Tok! 🔥', 'कति राम्रो भिडियो ❤️'];
  final TextEditingController _commentController = TextEditingController();
  final List<String> quickStickers = ['🔥', '❤️', '😂', '👏', '⭐', '😍', '🎉', '🙌'];

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) {
        if (mounted) {
          setState(() {});
          _controller.setVolume(1.0);
          _controller.play();
          _controller.setLooping(true);
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    _commentController.dispose();
    super.dispose();
  }
  void _openCommentBox() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 15,
                right: 15,
                top: 15,
              ),
              child: SizedBox(
                height: 380,
                child: Column(
                  children: [
                    Text(
                      '${comments.length} Comments',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const Divider(),
                    Expanded(
                      child: ListView.builder(
                        itemCount: comments.length,
                        itemBuilder: (context, i) => ListTile(
                          leading: const CircleAvatar(child: Icon(Icons.person)),
                          title: Text(comments[i]),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 45,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: quickStickers.map((sticker) {
                          return GestureDetector(
                            onTap: () {
                              _commentController.text += sticker;
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(sticker, style: const TextStyle(fontSize: 26)),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _commentController,
                            decoration: const InputDecoration(
                              hintText: 'कमेन्ट वा स्टिकर लेख्नुहोस्...',
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.send, color: Colors.amber),
                          onPressed: () {
                            if (_commentController.text.trim().isNotEmpty) {
                              setModalState(() {
                                comments.add(_commentController.text.trim());
                                _commentController.clear();
                              });
                              setState(() {});
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _controller.value.isInitialized
            ? GestureDetector(
                onTap: () {
                  setState(() {
                    _controller.value.isPlaying
                        ? _controller.pause()
                        : _controller.play();
                  });
                },
                child: Center(
                  child: AspectRatio(
                    aspectRatio: _controller.value.aspectRatio,
                    child: VideoPlayer(_controller),
                  ),
                ),
              )
            : const Center(child: CircularProgressIndicator(color: Colors.amber)),
        Positioned(
          top: 50,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Text('Following', style: TextStyle(color: Colors.white70, fontSize: 16)),
              SizedBox(width: 20),
              Text(
                'For You',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        Positioned(
          bottom: 30,
          left: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '@nbtok_creator_${widget.index}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 8),
              const Text('NB Tok Global! स्टार दिनुहोस् ⭐ र सेयर गर्नुहोस्'),
            ],
          ),
        ),
        Positioned(
          bottom: 40,
          right: 15,
          child: Column(
            children: [
              IconButton(
                icon: Icon(
                  Icons.star_rounded,
                  color: isStarred ? Colors.amber : Colors.white,
                  size: 42,
                ),
                onPressed: () {
                  setState(() {
                    isStarred = !isStarred;
                    isStarred ? starCount++ : starCount--;
                  });
                },
              ),
              Text('$starCount', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 18),
              IconButton(
                icon: const Icon(Icons.comment, color: Colors.white, size: 35),
                onPressed: _openCommentBox,
              ),
              Text('${comments.length}'),
              const SizedBox(height: 18),
              IconButton(
                icon: const Icon(Icons.share, color: Colors.white, size: 35),
                onPressed: () {
                  Share.share('NB Tok एपमा यो रमाइलो भिडियो हेर्नुहोस्! ${widget.url}');
                },
              ),
              const Text('Share'),
            ],
          ),
        ),
      ],
    );
  }
}
