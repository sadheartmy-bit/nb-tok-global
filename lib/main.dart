import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _projectId = 'rgcborrpqzsrqkgfyskt';
const supabaseUrl = 'https://$_projectId.supabase.co';
const supabaseKey = 'sb_publishable_XHnfKUGXYyOVETDb4QAFnA_v94JVSBp';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: MainApp()));
}

const Map<String, List<double>> effectsMap = {
  'Normal': [1.0,0,0,0,0, 0,1.0,0,0,0, 0,0,1.0,0,0, 0,0,0,1.0,0],
  'Warm':   [1.2,0,0,0,15, 0,1.05,0,0,5, 0,0,0.85,0,0, 0,0,0,1,0],
  'Cool':   [0.85,0,0,0,0, 0,1.0,0,0,5, 0,0,1.25,0,15, 0,0,0,1,0],
  'B&W':    [0.33,0.59,0.11,0,0, 0.33,0.59,0.11,0,0, 0.33,0.59,0.11,0,0, 0,0,0,1,0],
  'Vivid':  [1.3,0,0,0,0, 0,1.3,0,0,0, 0,0,1.3,0,0, 0,0,0,1,0],
  'Vintage':[0.9,0.4,0.2,0,0, 0.2,0.8,0.2,0,0, 0.1,0.3,0.6,0,0, 0,0,0,1,0],
};

class Post {
  final int? id;
  final String user, caption, url, effect, songName;
  final bool isImage, isWelcome;
  int likes, saves;
  bool isLiked, isSaved;
  List<String> comments;

  Post({
    this.id,
    required this.user,
    required this.caption,
    required this.url,
    this.effect = 'Normal',
    this.songName = 'Original Sound - NB Tok 🎵',
    this.isImage = false,
    this.isWelcome = false,
    this.likes = 0,
    this.saves = 0,
    this.isLiked = false,
    this.isSaved = false,
    List<String>? comments,
  }) : comments = comments ?? [];

  factory Post.fromRow(Map<String, dynamic> r) => Post(
        id: r['id'],
        user: r['user_name'] ?? '@nbtok_user',
        caption: r['caption'] ?? 'NB Tok Global ⭐',
        url: r['media_url'] ?? '',
        effect: r['effect'] ?? 'Normal',
        songName: r['song_name'] ?? 'Original Sound - NB Tok 🎵',
        isImage: r['is_image'] ?? false,
        likes: r['likes'] ?? 0,
        saves: r['saves'] ?? 0,
        comments: List<String>.from(r['comments'] ?? []),
      );
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});
  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  final sb = Supabase.instance.client;
  int tab = 0;
  String? profilePic;
  final picker = ImagePicker();
  List<Post> posts = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadProfilePic();
    fetchPublicPosts();
  }

  Future<void> loadProfilePic() async {
    final prefs = await SharedPreferences.getInstance();
    final pic = prefs.getString('profile_pic');
    if (pic != null && File(pic).existsSync() && mounted) {
      setState(() => profilePic = pic);
    }
  }

  Future<void> fetchPublicPosts() async {
    try {
      final res = await sb.from('posts').select().order('created_at', ascending: false);
      final list = (res as List).map((e) => Post.fromRow(e)).toList();
      if (mounted) {
        setState(() {
          posts = list.isEmpty
              ? [Post(user: '@nbtok_global', caption: 'स्वागत छ पब्लिक NB Tok मा! ⭐ पहिलो भिडियो पोस्ट गर्नुहोस्', url: 'welcome', isWelcome: true, likes: 1)]
              : list;
          loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          posts = [Post(user: '@nbtok_global', caption: 'स्वागत छ NB Tok मा! ⭐', url: 'welcome', isWelcome: true)];
          loading = false;
        });
      }
    }
  }

  Future<void> updatePostInCloud(Post p) async {
    if (p.id == null) return;
    await sb.from('posts').update({
      'likes': p.likes,
      'saves': p.saves,
      'comments': p.comments,
    }).eq('id', p.id!);
  }

  Future<void> pickMedia(ImageSource src, bool isVideo, {String? useSong}) async {
    final XFile? f = isVideo ? await picker.pickVideo(source: src) : await picker.pickImage(source: src, imageQuality: 80);
    if (f == null || !mounted) return;
    final dir = await getApplicationDocumentsDirectory();
    final localPath = '${dir.path}/temp_${DateTime.now().millisecondsSinceEpoch}.${isVideo ? 'mp4' : 'jpg'}';
    await f.saveTo(localPath);
    if (!mounted) return;

    final Map<String, dynamic>? result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PreviewPage(path: localPath, isVideo: isVideo, initialSong: useSong)),
    );

    if (result != null && mounted) {
      showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFF00F2EA))));
      try {
        final ext = isVideo ? 'mp4' : 'jpg';
        final fileName = 'public_${DateTime.now().millisecondsSinceEpoch}.$ext';
        await sb.storage.from('media').upload(fileName, File(localPath));
        final publicUrl = sb.storage.from('media').getPublicUrl(fileName);

        await sb.from('posts').insert({
          'user_name': '@nbtok_official',
          'caption': result['caption'],
          'media_url': publicUrl,
          'is_image': !isVideo,
          'effect': result['effect'],
          'song_name': result['song'],
          'likes': 1,
          'saves': 0,
          'comments': ['दामी छ NB Tok! 🔥'],
        });

        if (mounted) Navigator.pop(context);
        setState(() => tab = 0);
        await fetchPublicPosts();
      } catch (e) {
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload Error: $e'), backgroundColor: Colors.red));
        }
      }
    }
  }

  void openSourceSheet({String? useSong}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (_) => SafeArea(
        child: Wrap(children: [
          if (useSong != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text('🎵 गीत प्रयोग गर्दै: $useSong', style: const TextStyle(color: Color(0xFF00F2EA), fontWeight: FontWeight.bold)),
            ),
          ListTile(leading: const Icon(Icons.videocam, color: Colors.redAccent), title: const Text('क्यामेराबाट भिडियो खिच्नुहोस्', style: TextStyle(color: Colors.white)), onTap: () { Navigator.pop(context); pickMedia(ImageSource.camera, true, useSong: useSong); }),
          ListTile(leading: const Icon(Icons.camera_alt, color: Colors.cyanAccent), title: const Text('क्यामेराबाट फोटो खिच्नुहोस्', style: TextStyle(color: Colors.white)), onTap: () { Navigator.pop(context); pickMedia(ImageSource.camera, false, useSong: useSong); }),
          ListTile(leading: const Icon(Icons.video_library, color: Colors.pinkAccent), title: const Text('ग्यालरीबाट भिडियो छान्नुहोस्', style: TextStyle(color: Colors.white)), onTap: () { Navigator.pop(context); pickMedia(ImageSource.gallery, true, useSong: useSong); }),
          ListTile(leading: const Icon(Icons.photo_library, color: Colors.greenAccent), title: const Text('ग्यालरीबाट फोटो छान्नुहोस्', style: TextStyle(color: Colors.white)), onTap: () { Navigator.pop(context); pickMedia(ImageSource.gallery, false, useSong: useSong); }),
        ]),
      ),
    );
  }
  Future<void> changeProfilePic(ImageSource src) async {
    final XFile? img = await picker.pickImage(source: src, imageQuality: 80);
    if (img != null) {
      final dir = await getApplicationDocumentsDirectory();
      final path = '${dir.path}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await img.saveTo(path);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profile_pic', path);
      if (mounted) setState(() => profilePic = path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final navIdx = tab == 0 ? 0 : (tab == 1 ? 3 : 4);
    return Scaffold(
      backgroundColor: Colors.black,
      body: tab == 0
          ? (loading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF00F2EA)))
              : RefreshIndicator(
                  onRefresh: fetchPublicPosts,
                  child: PageView.builder(
                    scrollDirection: Axis.vertical,
                    itemCount: posts.length,
                    itemBuilder: (_, i) => PostView(
                      key: ValueKey('${posts[i].id}_${posts[i].url}'),
                      post: posts[i],
                      onUpdate: () => updatePostInCloud(posts[i]),
                      onUseSound: (song) => openSourceSheet(useSong: song),
                    ),
                  ),
                ))
          : (tab == 1 ? buildSavedGrid() : buildProfile()),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.black,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white60,
        currentIndex: navIdx,
        onTap: (i) {
          if (i == 0) { setState(() => tab = 0); fetchPublicPosts(); }
          if (i == 1) openSourceSheet();
          if (i == 2) openSourceSheet();
          if (i == 3) setState(() => tab = 1);
          if (i == 4) setState(() => tab = 2);
        },
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'होम'),
          const BottomNavigationBarItem(icon: Icon(Icons.photo_library_rounded, color: Color(0xFF00F2EA)), label: 'अपलोड'),
          BottomNavigationBarItem(
            icon: Container(
              width: 46, height: 30,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), gradient: const LinearGradient(colors: [Color(0xFF00F2EA), Color(0xFFFF0050)])),
              child: Container(margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.videocam_rounded, color: Colors.black, size: 20)),
            ),
            label: 'क्यामेरा',
          ),
          const BottomNavigationBarItem(icon: Icon(Icons.bookmark_rounded), label: 'सेभ'),
          const BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'प्रोफाइल'),
        ],
      ),
    );
  }

  Widget buildSavedGrid() {
    final savedList = posts.where((p) => p.isSaved).toList();
    return SafeArea(
      child: Column(children: [
        const SizedBox(height: 16),
        Text('सेभ गरिएका पोस्टहरू (${savedList.length})', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const Divider(color: Colors.grey),
        Expanded(
          child: savedList.isEmpty
              ? const Center(child: Text('कुनै पोस्ट सेभ गरिएको छैन', style: TextStyle(color: Colors.grey)))
              : GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 4, mainAxisSpacing: 4),
                  itemCount: savedList.length,
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white)), body: PostView(post: savedList[i], onUpdate: () => updatePostInCloud(savedList[i]), onUseSound: (s) => openSourceSheet(useSong: s))))),
                    child: Container(
                      color: Colors.grey[900],
                      child: savedList[i].isImage ? Image.network(savedList[i].url, fit: BoxFit.cover) : const Center(child: Icon(Icons.bookmark, color: Colors.amber, size: 36)),
                    ),
                  ),
                ),
        ),
      ]),
    );
  }

  Widget buildProfile() {
    final mine = posts.where((p) => p.user == '@nbtok_official').toList();
    return SafeArea(
      child: Column(children: [
        const SizedBox(height: 20),
        GestureDetector(
          onTap: () => showModalBottomSheet(
            context: context,
            backgroundColor: Colors.grey[900],
            builder: (_) => SafeArea(
              child: Wrap(children: [
                ListTile(leading: const Icon(Icons.camera_alt, color: Colors.cyanAccent), title: const Text('क्यामेराबाट फोटो', style: TextStyle(color: Colors.white)), onTap: () { Navigator.pop(context); changeProfilePic(ImageSource.camera); }),
                ListTile(leading: const Icon(Icons.photo_library, color: Colors.greenAccent), title: const Text('ग्यालरीबाट फोटो', style: TextStyle(color: Colors.white)), onTap: () { Navigator.pop(context); changeProfilePic(ImageSource.gallery); }),
              ]),
            ),
          ),
          child: CircleAvatar(
            radius: 48,
            backgroundColor: Colors.grey[800],
            backgroundImage: profilePic != null ? FileImage(File(profilePic!)) : null,
            child: profilePic == null ? const Icon(Icons.camera_alt, size: 36, color: Colors.white) : null,
          ),
        ),
        const SizedBox(height: 10),
        const Text('NB Tok User', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const Text('@nbtok_official', style: TextStyle(color: Colors.grey)),
        const Divider(color: Colors.grey, height: 24),
        Text('पब्लिक पोस्टहरू (${mine.length})', style: const TextStyle(color: Colors.white, fontSize: 16)),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 4, mainAxisSpacing: 4),
            itemCount: mine.length,
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white)), body: PostView(post: mine[i], onUpdate: () => updatePostInCloud(mine[i]), onUseSound: (s) => openSourceSheet(useSong: s))))),
              child: ColorFiltered(
                colorFilter: ColorFilter.matrix(effectsMap[mine[i].effect] ?? effectsMap['Normal']!),
                child: Container(
                  color: Colors.grey[900],
                  child: mine[i].isImage ? Image.network(mine[i].url, fit: BoxFit.cover) : const Center(child: Icon(Icons.play_circle_fill, color: Color(0xFF00F2EA), size: 42)),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class PreviewPage extends StatefulWidget {
  final String path;
  final bool isVideo;
  final String? initialSong;
  const PreviewPage({super.key, required this.path, required this.isVideo, this.initialSong});
  @override
  State<PreviewPage> createState() => _PreviewPageState();
}

class _PreviewPageState extends State<PreviewPage> {
  VideoPlayerController? vc;
  final ctrl = TextEditingController();
  late TextEditingController songCtrl;
  String effect = 'Normal';

  @override
  void initState() {
    super.initState();
    songCtrl = TextEditingController(text: widget.initialSong ?? 'Original Sound - @nbtok_official 🎵');
    if (widget.isVideo) {
      vc = VideoPlayerController.file(File(widget.path))..initialize().then((_) { if (mounted) setState(() { vc!.play(); vc!.setLooping(true); }); });
    }
  }

  @override
  void dispose() { vc?.dispose(); ctrl.dispose(); songCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('पब्लिक पोस्ट', style: TextStyle(color: Colors.white)),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF0050)),
            onPressed: () => Navigator.pop(context, {
              'caption': ctrl.text.trim().isEmpty ? 'NB Tok Global ⭐' : ctrl.text.trim(),
              'effect': effect,
              'song': songCtrl.text.trim(),
            }),
            child: const Text('POST गर्नुहोस्', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: Center(
            child: ColorFiltered(
              colorFilter: ColorFilter.matrix(effectsMap[effect]!),
              child: widget.isVideo ? (vc != null && vc!.value.isInitialized ? AspectRatio(aspectRatio: vc!.value.aspectRatio, child: VideoPlayer(vc!)) : const CircularProgressIndicator()) : Image.file(File(widget.path)),
            ),
          ),
        ),
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            children: effectsMap.keys.map((e) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(label: Text(e), selected: effect == e, selectedColor: const Color(0xFF00F2EA), onSelected: (_) => setState(() => effect = e)),
            )).toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: TextField(controller: songCtrl, style: const TextStyle(color: Color(0xFF00F2EA)), decoration: const InputDecoration(prefixIcon: Icon(Icons.music_note, color: Color(0xFF00F2EA)), hintText: 'गीतको नाम...', filled: true, fillColor: Color(0xFF1E1E1E))),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: TextField(controller: ctrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'क्याप्सन लेख्नुहोस्...', hintStyle: TextStyle(color: Colors.grey), filled: true, fillColor: Color(0xFF1E1E1E))),
        ),
      ]),
    );
  }
}

class PostView extends StatefulWidget {
  final Post post;
  final VoidCallback onUpdate;
  final Function(String) onUseSound;
  const PostView({super.key, required this.post, required this.onUpdate, required this.onUseSound});
  @override
  State<PostView> createState() => _PostViewState();
}

class _PostViewState extends State<PostView> with SingleTickerProviderStateMixin {
  VideoPlayerController? c;
  late AnimationController discCtrl;
  final tc = TextEditingController();

  @override
  void initState() {
    super.initState();
    discCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
    if (!widget.post.isImage && !widget.post.isWelcome) {
      c = VideoPlayerController.networkUrl(Uri.parse(widget.post.url));
      c!.initialize().then((_) { if (mounted) setState(() { c!.play(); c!.setLooping(true); }); });
    }
  }

  @override
  void dispose() { c?.dispose(); discCtrl.dispose(); tc.dispose(); super.dispose(); }

  void openComments() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (_) => StatefulBuilder(
        builder: (_, setM) => Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            Expanded(child: ListView(children: widget.post.comments.map((m) => ListTile(title: Text(m, style: const TextStyle(color: Colors.white)))).toList())),
            Row(children: [
              Expanded(child: TextField(controller: tc, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'कमेन्ट लेख्नुहोस्...', hintStyle: TextStyle(color: Colors.grey)))),
              IconButton(icon: const Icon(Icons.send, color: Color(0xFF00F2EA)), onPressed: () {
                if (tc.text.trim().isNotEmpty) {
                  setM(() { widget.post.comments.add(tc.text.trim()); tc.clear(); });
                  setState(() {});
                  widget.onUpdate();
                }
              }),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      ColorFiltered(
        colorFilter: ColorFilter.matrix(effectsMap[widget.post.effect] ?? effectsMap['Normal']!),
        child: widget.post.isWelcome
            ? Container(
                decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1A002B), Color(0xFF002B36)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
                child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.public, size: 90, color: Color(0xFF00F2EA)), SizedBox(height: 16), Text('NB Tok Global Live 🌍', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold))])),
              )
            : widget.post.isImage
                ? Center(child: Image.network(widget.post.url))
                : (c != null && c!.value.isInitialized
                    ? GestureDetector(onTap: () => setState(() => c!.value.isPlaying ? c!.pause() : c!.play()), child: Center(child: AspectRatio(aspectRatio: c!.value.aspectRatio, child: VideoPlayer(c!))))
                    : const Center(child: CircularProgressIndicator(color: Color(0xFF00F2EA)))),
      ),
      Positioned(
        bottom: 20, left: 16, right: 80,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.post.user, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(widget.post.caption, style: const TextStyle(color: Colors.white, fontSize: 14)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => widget.onUseSound(widget.post.songName),
            child: Row(children: [
              const Icon(Icons.music_note, color: Color(0xFF00F2EA), size: 18),
              const SizedBox(width: 4),
              Expanded(child: Text(widget.post.songName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13))),
            ]),
          ),
        ]),
      ),
      Positioned(
        bottom: 20, right: 12,
        child: Column(children: [
          IconButton(
            icon: Icon(Icons.favorite_rounded, color: widget.post.isLiked ? const Color(0xFFFF0050) : Colors.white, size: 36),
            onPressed: () { setState(() { widget.post.isLiked = !widget.post.isLiked; widget.post.isLiked ? widget.post.likes++ : widget.post.likes--; }); widget.onUpdate(); },
          ),
          Text('${widget.post.likes}', style: const TextStyle(color: Colors.white, fontSize: 12)),
          const SizedBox(height: 8),
          IconButton(icon: const Icon(Icons.comment_rounded, color: Colors.white, size: 34), onPressed: openComments),
          Text('${widget.post.comments.length}', style: const TextStyle(color: Colors.white, fontSize: 12)),
          const SizedBox(height: 8),
          IconButton(
            icon: Icon(Icons.bookmark_rounded, color: widget.post.isSaved ? Colors.amber : Colors.white, size: 34),
            onPressed: () { setState(() { widget.post.isSaved = !widget.post.isSaved; widget.post.isSaved ? widget.post.saves++ : widget.post.saves--; }); widget.onUpdate(); },
          ),
          Text('${widget.post.saves}', style: const TextStyle(color: Colors.white, fontSize: 12)),
          const SizedBox(height: 8),
          IconButton(icon: const Icon(Icons.share_rounded, color: Colors.white, size: 34), onPressed: () => Share.share('NB Tok Global हेर्नुहोस्: ${widget.post.caption}')),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => widget.onUseSound(widget.post.songName),
            child: RotationTransition(
              turns: discCtrl,
              child: Container(
                width: 46, height: 46,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey[900], border: Border.all(color: const Color(0xFF00F2EA), width: 3)),
                child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 22),
              ),
            ),
          ),
        ]),
      ),
    ]);
  }
}
