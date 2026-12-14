import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

/// 2. TikTok-Style Auto-Play & Auto-Sound Unlimited Video Templates
class TemplatesSheet extends StatefulWidget {
  final Function(String song, String effect, String caption) onSelectTemplate;

  const TemplatesSheet({super.key, required this.onSelectTemplate});

  @override
  State<TemplatesSheet> createState() => _TemplatesSheetState();
}

class _TemplatesSheetState extends State<TemplatesSheet> {
  final ScrollController _scrollCtrl = ScrollController();
  final AudioPlayer _audioPlayer = AudioPlayer();
  VideoPlayerController? _demoVc;

  List<Map<String, dynamic>> _templates = [];
  int _activeIdx = 0;
  bool _loadingCloud = true;

  static final List<Map<String, dynamic>> _baseTemplates = [
    {
      'title': 'Beat Sync Viral Reel 🎵',
      'clips': 'Photo / Video',
      'duration': '15s',
      'song': 'Trending Beat Mix 2026 🔥',
      'videoUrl': 'https://googleapis.com',
      'effect': 'Vivid',
      'caption': 'Made with NB Tok Beat Sync Template ✨ #NBtok #Template',
      'colors': [Colors.pinkAccent, Colors.deepPurple],
    },
    {
      'title': 'Himalayan Nature Glow 🌍',
      'clips': 'Photo / Video',
      'duration': '20s',
      'song': 'Himalayan Breeze Acoustic 🏔️',
      'videoUrl': 'https://googleapis.com',
      'effect': 'Warm',
      'caption': 'Unforgettable journey memories 🌍✨ #Travel #NBtok',
      'colors': [Colors.orangeAccent, Colors.redAccent],
    },
    {
      'title': 'Neon Night Transition ⚡',
      'clips': 'Photo / Video',
      'duration': '15s',
      'song': 'Cyberpunk Night Bass ⚡',
      'videoUrl': 'https://googleapis.com',
      'effect': 'Neon',
      'caption': 'Glow up transition! ⚡🔥 #GlowUp #Viral',
      'colors': [Colors.cyanAccent, Colors.blueAccent],
    },
    {
      'title': 'Golden Sunset Cinema 🌅',
      'clips': 'Photo / Video',
      'duration': '15s',
      'song': 'Golden Hour Lo-Fi 🎧',
      'videoUrl': 'https://googleapis.com',
      'effect': 'Golden',
      'caption': 'Golden hour vibes 🌅✨ #GoldenHour #NBtok',
      'colors': [Colors.amber, Colors.deepOrange],
    },
    {
      'title': 'Classic Vintage Story 🎞️',
      'clips': 'Photo / Video',
      'duration': '15s',
      'song': 'Retro Lo-Fi Chill 🎧',
      'videoUrl': 'https://googleapis.com',
      'effect': 'Vintage',
      'caption': 'Old school vibes 🎞️✨ #Vintage #NBtok',
      'colors': [Colors.brown, Colors.black87],
    },
    {
      'title': 'Cool Aesthetic Mood ❄️',
      'clips': 'Photo / Video',
      'duration': '15s',
      'song': 'Chill Midnight Piano 🎹',
      'videoUrl': 'https://googleapis.com',
      'effect': 'Cool',
      'caption': 'Aesthetic mood ❄️✨ #Aesthetic #NBtok',
      'colors': [Colors.tealAccent, Colors.indigo],
    },
  ];

  @override
  void initState() {
    super.initState();
    _templates = List<Map<String, dynamic>>.from(_baseTemplates);
    _playTemplateAt(0);
    _fetchCloudTemplates();
    _scrollCtrl.addListener(() {
      if (_scrollCtrl.hasClients &&
          _scrollCtrl.position.pixels >= _scrollCtrl.position.maxScrollExtent - 200) {
        _appendMoreUnlimitedTemplates();
      }
    });
  }

  Future<void> _fetchCloudTemplates() async {
    try {
      final res = await Supabase.instance.client
          .from('posts')
          .select()
          .eq('is_image', false)
          .order('likes', ascending: false)
          .limit(15);
      final List<Map<String, dynamic>> cloudList = [];
      for (final r in (res as List)) {
        final vUrl = r['media_url']?.toString() ?? '';
        if (vUrl.isNotEmpty) {
          final rawSong = (r['song_name']?.toString() ?? 'Trending Sound 🎵').split('||URL||')[0];
          cloudList.add({
            'title': '${r['user_name'] ?? 'Creator'} Style 🎬',
            'clips': 'Photo / Video',
            'duration': '15s',
            'song': rawSong,
            'videoUrl': vUrl,
            'effect': r['effect'] ?? 'Vivid',
            'caption': r['caption'] ?? 'Trending on NB Tok 🔥 #NBtok',
            'colors': [Colors.pinkAccent, Colors.cyanAccent],
          });
        }
      }
      if (mounted && cloudList.isNotEmpty) {
        setState(() {
          _templates.insertAll(1, cloudList);
          _loadingCloud = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingCloud = false);
    }
  }

  void _appendMoreUnlimitedTemplates() {
    final int batch = (_templates.length ~/ _baseTemplates.length) + 1;
    final more = _baseTemplates.map((t) {
      final copy = Map<String, dynamic>.from(t);
      copy['title'] = '${t['title']} #$batch';
      return copy;
    }).toList();
    setState(() => _templates.addAll(more));
  }

  Future<void> _playTemplateAt(int index) async {
    if (index < 0 || index >= _templates.length) return;
    setState(() => _activeIdx = index);
    final url = _templates[index]['videoUrl']?.toString() ?? '';
    if (url.isEmpty) return;

    final oldVc = _demoVc;
    _demoVc = null;
    await oldVc?.dispose();

    try {
      final nextVc = VideoPlayerController.networkUrl(Uri.parse(url));
      await nextVc.initialize();
      await nextVc.setLooping(true);
      await nextVc.setVolume(1.0);
      await nextVc.play();
      if (mounted && _activeIdx == index) {
        setState(() => _demoVc = nextVc);
      } else {
        await nextVc.dispose();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _audioPlayer.dispose();
    _demoVc?.dispose();
    super.dispose();
  }
  void _useSelectedTemplate(Map<String, dynamic> t) async {
    await _demoVc?.pause();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF161616),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Use "${t['title']}"', style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('Effect: ${t['effect']} • Sound: ${t['song']}', style: const TextStyle(color: Colors.cyanAccent, fontSize: 12)),
              const SizedBox(height: 14),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Colors.pinkAccent, child: Icon(Icons.photo_library, color: Colors.white)),
                title: const Text('Select Photos from Gallery', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: const Text('Auto-create animated template video with music', style: TextStyle(color: Colors.white60, fontSize: 12)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final images = await ImagePicker().pickMultiImage();
                  if (images.isEmpty || !mounted) return;
                  final nav = Navigator.of(context);
                  nav.pop();
                  nav.push(
                    MaterialPageRoute(
                      builder: (_) => ReadyTemplatePlayer(
                        template: t,
                        photos: images.map((e) => File(e.path)).toList(),
                        onProceedToCamera: () => widget.onSelectTemplate(t['song'], t['effect'], t['caption']),
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFF00F2EA), child: Icon(Icons.videocam, color: Colors.black)),
                title: const Text('Record Video with This Template', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: const Text('Apply template effect & sound directly in camera', style: TextStyle(color: Colors.white60, fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                  widget.onSelectTemplate(t['song'], t['effect'], t['caption']);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.84,
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(width: 42, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(children: [
                  Icon(Icons.auto_awesome, color: Colors.amberAccent, size: 22),
                  SizedBox(width: 8),
                  Text('Trending Templates (Auto-Play)', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ]),
                if (_loadingCloud)
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.pinkAccent)),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.64,
              ),
              itemCount: _templates.length,
              itemBuilder: (ctx, i) {
                final t = _templates[i];
                final bool isPlayingThis = _activeIdx == i && _demoVc != null && _demoVc!.value.isInitialized;
                return GestureDetector(
                  onTap: () => _playTemplateAt(i),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _activeIdx == i ? Colors.pinkAccent : Colors.white12, width: _activeIdx == i ? 2 : 1),
                      gradient: LinearGradient(colors: List<Color>.from(t['colors']), begin: Alignment.topLeft, end: Alignment.bottomRight),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (isPlayingThis)
                          FittedBox(
                            fit: BoxFit.cover,
                            child: SizedBox(
                              width: _demoVc!.value.size.width,
                              height: _demoVc!.value.size.height,
                              child: VideoPlayer(_demoVc!),
                            ),
                          ),
                        Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.black54, Colors.transparent, Colors.black87],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(10)),
                                    child: Text(t['duration'], style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                  ),
                                  Icon(
                                    isPlayingThis ? Icons.volume_up_rounded : Icons.play_circle_fill,
                                    color: isPlayingThis ? const Color(0xFF00F2EA) : Colors.white,
                                    size: 24,
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Text(t['title'], maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 3),
                              Row(children: [
                                const Icon(Icons.music_note, color: Colors.cyanAccent, size: 13),
                                const SizedBox(width: 3),
                                Expanded(child: Text(t['song'], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 11))),
                              ]),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFFF0050),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                  ),
                                  onPressed: () => _useSelectedTemplate(t),
                                  child: const Text('Use Template', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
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
