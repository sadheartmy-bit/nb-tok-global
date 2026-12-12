import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// 1. Smooth Follow / Followers List (Never closes when tapping Follow/Unfollow)
class FollowListScreen extends StatefulWidget {
  final String title;
  final List<String> users;
  final List<String> followingList;
  final Function(String) onToggleFollow;

  const FollowListScreen({
    super.key,
    required this.title,
    required this.users,
    required this.followingList,
    required this.onToggleFollow,
  });

  @override
  State<FollowListScreen> createState() => _FollowListScreenState();
}

class _FollowListScreenState extends State<FollowListScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text('${widget.title} (${widget.users.length})', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: widget.users.isEmpty
          ? Center(child: Text('No ${widget.title.toLowerCase()} yet', style: const TextStyle(color: Colors.grey)))
          : ListView.builder(
              itemCount: widget.users.length,
              itemBuilder: (_, i) {
                final u = widget.users[i];
                final isFollowing = widget.followingList.contains(u);
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.grey[850],
                    child: Text(u.replaceAll('@', '')[0].toUpperCase(), style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
                  ),
                  title: Text(u, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  subtitle: const Text('NB Tok Global Creator', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  trailing: u == '@nbtok_official'
                      ? null
                      : ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isFollowing ? Colors.white12 : Colors.pinkAccent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          onPressed: () {
                            setState(() {
                              widget.onToggleFollow(u);
                            });
                          },
                          child: Text(isFollowing ? 'Following' : 'Follow', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                );
              },
            ),
    );
  }
}

/// 2. TikTok-Style Ready-Made Video Templates (Pick Photos -> Auto Reel)
class TemplatesSheet extends StatelessWidget {
  final Function(String song, String effect, String caption) onSelectTemplate;

  const TemplatesSheet({super.key, required this.onSelectTemplate});

  static final List<Map<String, dynamic>> readyTemplates = [
    {
      'title': 'Beat Sync Photo Reel 🎵',
      'clips': '3-6 Photos',
      'duration': '15s',
      'song': 'Trending Beat Mix 2026 🔥',
      'effect': 'Vivid',
      'caption': 'Made with NB Tok Beat Sync Template ✨ #NBtok #Template',
      'colors': [Colors.pinkAccent, Colors.deepPurple],
      'icon': Icons.auto_awesome_motion,
    },
    {
      'title': 'Travel & Nature Memories 🌍',
      'clips': '4-8 Photos',
      'duration': '20s',
      'song': 'Himalayan Breeze Acoustic 🏔️',
      'effect': 'Warm',
      'caption': 'Unforgettable journey memories 🌍✨ #Travel #NBtok',
      'colors': [Colors.orangeAccent, Colors.redAccent],
      'icon': Icons.landscape_rounded,
    },
    {
      'title': 'Neon Glow Transition ⚡',
      'clips': '2-5 Photos',
      'duration': '12s',
      'song': 'Cyberpunk Night Bass ⚡',
      'effect': 'Cool',
      'caption': 'Glow up transition! ⚡🔥 #GlowUp #Viral',
      'colors': [Colors.cyanAccent, Colors.blueAccent],
      'icon': Icons.flash_on_rounded,
    },
    {
      'title': 'Classic Vintage Story 🎞️',
      'clips': '3-5 Photos',
      'duration': '15s',
      'song': 'Retro Lo-Fi Chill 🎧',
      'effect': 'Vintage',
      'caption': 'Old school vibes 🎞️✨ #Vintage #NBtok',
      'colors': [Colors.amber, Colors.brown],
      'icon': Icons.movie_filter_rounded,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(width: 42, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
          const Padding(
            padding: EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.movie_creation_outlined, color: Colors.amberAccent),
                SizedBox(width: 8),
                Text('Ready-Made Video Templates', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              itemCount: readyTemplates.length,
              itemBuilder: (ctx, i) {
                final t = readyTemplates[i];
                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(colors: List<Color>.from(t['colors']), begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(10)),
                            child: Text(t['duration'], style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                          Icon(t['icon'], color: Colors.white, size: 26),
                        ],
                      ),
                      const Spacer(),
                      Text(t['title'], style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text('${t['clips']} • ${t['effect']}', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black87,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          onPressed: () async {
                            final nav = Navigator.of(context);
                            final images = await ImagePicker().pickMultiImage();
                            if (images.isEmpty) return;
                            nav.pop();
                            nav.push(
                              MaterialPageRoute(
                                builder: (_) => ReadyTemplatePlayer(
                                  template: t,
                                  photos: images.map((e) => File(e.path)).toList(),
                                  onProceedToCamera: () => onSelectTemplate(t['song'], t['effect'], t['caption']),
                                ),
                              ),
                            );
                          },
                          child: const Text('Use Template', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 3. Live Animated Preview of User's Photos Inside the Selected Template
class ReadyTemplatePlayer extends StatefulWidget {
  final Map<String, dynamic> template;
  final List<File> photos;
  final VoidCallback onProceedToCamera;

  const ReadyTemplatePlayer({
    super.key,
    required this.template,
    required this.photos,
    required this.onProceedToCamera,
  });

  @override
  State<ReadyTemplatePlayer> createState() => _ReadyTemplatePlayerState();
}

class _ReadyTemplatePlayerState extends State<ReadyTemplatePlayer> {
  int _idx = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 1400), (_) {
      if (mounted) setState(() => _idx = (_idx + 1) % widget.photos.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(widget.template['title'], style: const TextStyle(color: Colors.white, fontSize: 16)),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent),
            onPressed: () {
              Navigator.pop(context);
              widget.onProceedToCamera();
            },
            child: const Text('Next', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(anim), child: child),
            ),
            child: Image.file(
              widget.photos[_idx],
              key: ValueKey(_idx),
              fit: BoxFit.contain,
              width: double.infinity,
              height: double.infinity,
            ),
          ),
          Positioned(
            bottom: 24,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.music_note, color: Colors.pinkAccent, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.template['song'],
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${_idx + 1}/${widget.photos.length}',
                    style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold),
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
