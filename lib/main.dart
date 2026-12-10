import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'search_screen.dart';
import 'full_camera_screen.dart';

const _projectId = 'rgcborrpqzsrqkgfyskt';
const supabaseUrl = 'https://$_projectId.supabase.co';
const supabaseKey = 'sb_publishable_XHnfKUGXYyOVETDb4QAFnA_v94JVSBp';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: MainApp()));
}

const Map<String, List<double>> effectsMap = {
  'Normal': [1.0,0,0,0,0, 0,1.0,0,0,0, 0,0,1.0,0,0, 0,0,0,1,0],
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
  int likes, saves, views;
  bool isLiked, isSaved;
  List<String> comments;

  Post({this.id, required this.user, required this.caption, required this.url, this.effect = 'Normal', this.songName = 'Original Voice 🎤', this.isImage = false, this.isWelcome = false, this.likes = 0, this.saves = 0, this.views = 1, this.isLiked = false, this.isSaved = false, List<String>? comments}) : comments = comments ?? [];

  factory Post.fromRow(Map<String, dynamic> r) => Post(id: r['id'], user: r['user_name'] ?? '@nbtok_user', caption: r['caption'] ?? 'NB Tok Global', url: r['media_url'] ?? '', effect: r['effect'] ?? 'Normal', songName: r['song_name'] ?? 'Original Voice 🎤', isImage: r['is_image'] ?? false, likes: r['likes'] ?? 0, saves: r['saves'] ?? 0, views: r['views'] ?? 1, comments: List<String>.from(r['comments'] ?? []));

  Map<String, dynamic> toJson() => {'id': id, 'user_name': user, 'caption': caption, 'media_url': url, 'effect': effect, 'song_name': songName, 'is_image': isImage, 'likes': likes, 'saves': saves, 'views': views, 'comments': comments};
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});
  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  final sb = Supabase.instance.client;
  int tab = 0, feedType = 1;
  String? profilePic, netAlert;
  final picker = ImagePicker();
  List<Post> posts = [];
  List<String> followingUsers = ['@nbtok_official'];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadCachedData();
    fetchPublicPosts();
  }

  Future<void> loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final pic = prefs.getString('profile_pic');
    followingUsers = prefs.getStringList('following_list') ?? ['@nbtok_official'];
    final cachedJson = prefs.getString('cached_posts_v1');
    if (pic != null && File(pic).existsSync()) profilePic = pic;
    if (cachedJson != null && cachedJson.isNotEmpty) {
      final list = (jsonDecode(cachedJson) as List).map((e) => Post.fromRow(Map<String, dynamic>.from(e))).toList();
      if (list.isNotEmpty && mounted) setState(() { posts = list; loading = false; });
    }
  }

  Future<void> saveCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cached_posts_v1', jsonEncode(posts.where((p) => !p.isWelcome).map((p) => p.toJson()).toList()));
  }

  Future<void> toggleFollow(String u) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => followingUsers.contains(u) ? followingUsers.remove(u) : followingUsers.add(u));
    await prefs.setStringList('following_list', followingUsers);
  }

  Future<void> fetchPublicPosts() async {
    setState(() => netAlert = 'Slow Internet — जाँच हुँदैछ...');
    try {
      final res = await sb.from('posts').select().order('id', ascending: false).timeout(const Duration(seconds: 8));
      final list = (res as List).map((e) => Post.fromRow(e)).toList();
      if (mounted) {
        setState(() {
          netAlert = null;
          if (list.isNotEmpty) { posts = list; saveCache(); }
          else if (posts.isEmpty) { posts = [Post(user: '@nbtok_official', caption: 'NB Tok Global मा स्वागत छ! 🇳🇵🌍', url: '', isWelcome: true)]; }
          loading = false;
        });
      }
    } on SocketException catch (_) {
      if (mounted) setState(() { netAlert = 'No Internet Connection'; loading = false; });
    } catch (_) {
      if (mounted) setState(() { netAlert = 'Slow Internet — सेभ पोस्ट देखाइँदैछ'; loading = false; });
    }
  }

  Future<void> updatePostInCloud(Post p) async {
    saveCache();
    if (p.id == null) return;
    try { await sb.from('posts').update({'likes': p.likes, 'saves': p.saves, 'comments': p.comments}).eq('id', p.id!); } catch (_) {}
  }

  Future<void> deletePostInCloud(Post p) async {
    setState(() => posts.remove(p));
    saveCache();
    if (p.id != null) { try { await sb.from('posts').delete().eq('id', p.id!); } catch (_) {} }
  }
  Future<void> openCameraAndUpload({String? useSong}) async {
    final camRes = await Navigator.push(context, MaterialPageRoute(builder: (_) => const FullCameraScreen()));
    if (camRes == null || camRes is! Map || !mounted) return;
    final File capturedFile = camRes['file'];
    final bool isVideo = camRes['isVideo'] ?? true;
    final String camSound = camRes['sound'] ?? 'Add Sound';
    final String finalInitialSong = useSong ?? (camSound == 'Add Sound' ? 'Original Voice 🎤' : camSound);

    final dir = await getApplicationDocumentsDirectory();
    final localPath = '${dir.path}/temp_${DateTime.now().millisecondsSinceEpoch}.${isVideo ? 'mp4' : 'jpg'}';
    await capturedFile.copy(localPath);
    if (!mounted) return;

    final Map<String, dynamic>? result = await Navigator.push(context, MaterialPageRoute(builder: (_) => PreviewPage(path: localPath, isVideo: isVideo, initialSong: finalInitialSong)));
    if (result != null && mounted) {
      await _uploadWithLiveProgress(localPath, isVideo, result);
    }
  }

  Future<void> _uploadWithLiveProgress(String localPath, bool isVideo, Map<String, dynamic> result) async {
    double progress = 0.05;
    String? uploadError;
    Timer? progTimer;
    late StateSetter setDlgState;

    void startUpload(StateSetter setStateDlg) async {
      setStateDlg(() { progress = 0.05; uploadError = null; });
      progTimer?.cancel();
      progTimer = Timer.periodic(const Duration(milliseconds: 250), (t) {
        if (progress < 0.92) {
          setStateDlg(() => progress += 0.04);
        }
      });
      try {
        final fileName = 'public_${DateTime.now().millisecondsSinceEpoch}.${isVideo ? 'mp4' : 'jpg'}';
        await sb.storage.from('media').upload(fileName, File(localPath));
        final publicUrl = sb.storage.from('media').getPublicUrl(fileName);
        await sb.from('posts').insert({'user_name': '@nbtok_official', 'caption': result['caption'], 'media_url': publicUrl, 'is_image': !isVideo, 'effect': result['effect'], 'song_name': result['song'], 'likes': 1, 'saves': 0, 'comments': ['दामी छ NB Tok! 🔥']});
        progTimer?.cancel();
        setStateDlg(() => progress = 1.0);
        await Future.delayed(const Duration(milliseconds: 300));
        if (mounted) Navigator.pop(context);
        setState(() => tab = 0);
        await fetchPublicPosts();
      } on SocketException catch (_) {
        progTimer?.cancel();
        setStateDlg(() => uploadError = 'No Internet Connection!');
      } catch (e) {
        progTimer?.cancel();
        setStateDlg(() => uploadError = 'Slow Internet / Upload Failed');
      }
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(builder: (ctx, setStateDlg) {
        setDlgState = setStateDlg;
        if (progress == 0.05 && uploadError == null && (progTimer == null || !progTimer!.isActive)) {
          Future.microtask(() => startUpload(setStateDlg));
        }
        final pct = (progress * 100).toInt();
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            if (uploadError == null) ...[
              LinearProgressIndicator(value: progress, color: Colors.pinkAccent, backgroundColor: Colors.white24, minHeight: 8),
              const SizedBox(height: 12),
              Text('अपलोड हुँदैछ: $pct%', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            ] else ...[
              const Icon(Icons.wifi_off, color: Colors.redAccent, size: 40),
              const SizedBox(height: 8),
              Text(uploadError!, style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('रद्द', style: TextStyle(color: Colors.grey))),
                ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent), onPressed: () => startUpload(setDlgState), child: const Text('Retry', style: TextStyle(color: Colors.white))),
              ]),
            ],
          ]),
        );
      }),
    );
  }

  Future<void> changeProfilePic(ImageSource src) async {
    final XFile? img = await picker.pickImage(source: src);
    if (img != null) {
      final dir = await getApplicationDocumentsDirectory();
      final path = '${dir.path}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await img.saveTo(path);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profile_pic', path);
      if (mounted) setState(() => profilePic = path);
    }
  }

  Future<void> openSearchScreen() async {
    final selectedSong = await Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen()));
    if (selectedSong != null && selectedSong is Map && mounted) openCameraAndUpload(useSong: '${selectedSong['trackName'] ?? 'Song'} - ${selectedSong['artistName'] ?? ''}');
  }

  @override
  Widget build(BuildContext context) {
    final navIdx = tab == 0 ? 0 : (tab == 1 ? 3 : 4);
    final visiblePosts = feedType == 0 ? posts.where((p) => followingUsers.contains(p.user)).toList() : posts;
    return Scaffold(
      backgroundColor: Colors.black,
      body: tab == 0
          ? Stack(children: [
              loading && visiblePosts.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: Colors.pinkAccent))
                  : visiblePosts.isEmpty
                      ? const Center(child: Text('तपाईंले Follow गर्नुभएकाको पोस्ट छैन', style: TextStyle(color: Colors.white70)))
                      : RefreshIndicator(onRefresh: fetchPublicPosts, child: PageView.builder(scrollDirection: Axis.vertical, itemCount: visiblePosts.length, itemBuilder: (_, i) => PostView(key: ValueKey('${visiblePosts[i].id}_$i'), post: visiblePosts[i], isFollowing: followingUsers.contains(visiblePosts[i].user), onToggleFollow: () => toggleFollow(visiblePosts[i].user), onUpdate: () => updatePostInCloud(visiblePosts[i]), onUseSound: (song) => openCameraAndUpload(useSong: song), onDelete: visiblePosts[i].user == '@nbtok_official' && !visiblePosts[i].isWelcome ? () => deletePostInCloud(visiblePosts[i]) : null))),
              SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
                Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const SizedBox(width: 32),
                  Row(children: [
                    GestureDetector(onTap: () => setState(() => feedType = 0), child: Text('Following', style: TextStyle(color: feedType == 0 ? Colors.white : Colors.white60, fontSize: 17, fontWeight: feedType == 0 ? FontWeight.bold : FontWeight.normal))),
                    const Text('  |  ', style: TextStyle(color: Colors.white38)),
                    GestureDetector(onTap: () => setState(() => feedType = 1), child: Text('For You', style: TextStyle(color: feedType == 1 ? Colors.white : Colors.white60, fontSize: 17, fontWeight: feedType == 1 ? FontWeight.bold : FontWeight.normal))),
                  ]),
                  IconButton(icon: const Icon(Icons.search, color: Colors.white, size: 28), onPressed: openSearchScreen),
                ])),
                if (netAlert != null) GestureDetector(onTap: fetchPublicPosts, child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12), color: netAlert!.contains('No Internet') ? Colors.redAccent : Colors.orange[800], child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.wifi_off, color: Colors.white, size: 14), const SizedBox(width: 6), Flexible(child: Text(netAlert!, style: const TextStyle(color: Colors.white, fontSize: 12), overflow: TextOverflow.ellipsis)), const Text(' (Retry)', style: TextStyle(color: Colors.yellowAccent, fontSize: 12, fontWeight: FontWeight.bold))]))),
              ])),
            ])
          : (tab == 1 ? buildSavedGrid() : buildProfile()),
      bottomNavigationBar: BottomNavigationBar(type: BottomNavigationBarType.fixed, backgroundColor: Colors.black, selectedItemColor: Colors.white, unselectedItemColor: Colors.white60, currentIndex: navIdx, onTap: (i) { if (i == 0) setState(() => tab = 0); if (i == 1) openSearchScreen(); if (i == 2) openCameraAndUpload(); if (i == 3) setState(() => tab = 1); if (i == 4) setState(() => tab = 2); }, items: [
        const BottomNavigationBarItem(icon: Icon(Icons.home), label: 'होम'),
        const BottomNavigationBarItem(icon: Icon(Icons.search), label: 'खोज्नुहोस्'),
        BottomNavigationBarItem(icon: Container(width: 46, height: 30, decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), gradient: const LinearGradient(colors: [Colors.cyanAccent, Colors.pinkAccent])), child: Container(margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)), child: const Icon(Icons.add, color: Colors.black))), label: 'क्यामेरा'),
        const BottomNavigationBarItem(icon: Icon(Icons.bookmark), label: 'सेभ'),
        const BottomNavigationBarItem(icon: Icon(Icons.person), label: 'प्रोफाइल'),
      ]),
    );
  }
  Widget buildSavedGrid() {
    final savedList = posts.where((p) => p.isSaved).toList();
    return SafeArea(child: Column(children: [
      const SizedBox(height: 16),
      Text('सेभ गरिएका पोस्टहरू (${savedList.length})', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
      const Divider(color: Colors.grey),
      Expanded(child: savedList.isEmpty ? const Center(child: Text('कुनै पोस्ट सेभ गरिएको छैन', style: TextStyle(color: Colors.grey))) : GridView.builder(padding: const EdgeInsets.all(8), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 4, mainAxisSpacing: 4, childAspectRatio: 0.7), itemCount: savedList.length, itemBuilder: (_, i) => GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black), body: PostView(post: savedList[i], isFollowing: followingUsers.contains(savedList[i].user), onToggleFollow: () => toggleFollow(savedList[i].user), onUpdate: () => updatePostInCloud(savedList[i]), onUseSound: (s) => openCameraAndUpload(useSong: s))))), child: Container(color: Colors.grey[900], child: savedList[i].isImage ? Image.network(savedList[i].url, fit: BoxFit.cover) : const Icon(Icons.play_circle_fill, color: Colors.white, size: 40))))),
    ]));
  }

  Widget buildProfile() {
    final mine = posts.where((p) => p.user == '@nbtok_official').toList();
    final totalLikes = mine.fold<int>(0, (sum, p) => sum + p.likes);
    final totalViews = mine.fold<int>(0, (sum, p) => sum + p.views);
    return SafeArea(child: Column(children: [
      const SizedBox(height: 20),
      GestureDetector(
        onTap: () => showModalBottomSheet(context: context, backgroundColor: Colors.grey[900], builder: (_) => SafeArea(child: Wrap(children: [
          ListTile(leading: const Icon(Icons.camera_alt, color: Colors.pinkAccent), title: const Text('क्यामेराबाट फोटो', style: TextStyle(color: Colors.white)), onTap: () { Navigator.pop(context); changeProfilePic(ImageSource.camera); }),
          ListTile(leading: const Icon(Icons.photo_library, color: Colors.blueAccent), title: const Text('ग्यालरीबाट फोटो', style: TextStyle(color: Colors.white)), onTap: () { Navigator.pop(context); changeProfilePic(ImageSource.gallery); }),
        ]))),
        child: CircleAvatar(radius: 48, backgroundColor: Colors.grey[800], backgroundImage: profilePic != null ? FileImage(File(profilePic!)) : null, child: profilePic == null ? const Icon(Icons.camera_alt, size: 36, color: Colors.white) : null),
      ),
      const SizedBox(height: 10),
      const Text('NB Tok User', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
      const Text('@nbtok_official', style: TextStyle(color: Colors.grey, fontSize: 14)),
      const SizedBox(height: 14),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [_statCol('${followingUsers.length}', 'Following'), _statCol('120', 'Followers'), _statCol('$totalLikes', 'Likes'), _statCol('$totalViews', 'Views')]),
      const Divider(color: Colors.grey, height: 24),
      Text('पब्लिक पोस्टहरू (${mine.length})', style: const TextStyle(color: Colors.white70)),
      Expanded(child: GridView.builder(padding: const EdgeInsets.all(8), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 4, mainAxisSpacing: 4, childAspectRatio: 0.7), itemCount: mine.length, itemBuilder: (_, i) => Stack(fit: StackFit.expand, children: [
        GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black), body: PostView(post: mine[i], isFollowing: false, onToggleFollow: () {}, onUpdate: () => updatePostInCloud(mine[i]), onUseSound: (s) => openCameraAndUpload(useSong: s), onDelete: () { Navigator.pop(context); deletePostInCloud(mine[i]); })))), child: ColorFiltered(colorFilter: ColorFilter.matrix(effectsMap[mine[i].effect] ?? effectsMap['Normal']!), child: Container(color: Colors.grey[900], child: mine[i].isImage ? Image.network(mine[i].url, fit: BoxFit.cover) : const Icon(Icons.play_circle_fill, color: Colors.white, size: 40)))),
        Positioned(top: 4, right: 4, child: GestureDetector(onTap: () => deletePostInCloud(mine[i]), child: Container(padding: const EdgeInsets.all(5), decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle), child: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18)))),
      ]))),
    ]));
  }

  Widget _statCol(String val, String label) => Column(children: [Text(val, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)), Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12))]);
}

class PreviewPage extends StatefulWidget {
  final String path; final bool isVideo; final String? initialSong;
  const PreviewPage({super.key, required this.path, required this.isVideo, this.initialSong});
  @override
  State<PreviewPage> createState() => _PreviewPageState();
}

class _PreviewPageState extends State<PreviewPage> {
  VideoPlayerController? vc;
  final ctrl = TextEditingController();
  late TextEditingController songCtrl;
  String effect = 'Normal';
  final List<String> quickTags = ['#NBtok', '#Nepal', '#Viral', '#Trending', '#FYP'];

  @override
  void initState() {
    super.initState();
    songCtrl = TextEditingController(text: widget.initialSong ?? 'Original Voice 🎤');
    if (widget.isVideo) { vc = VideoPlayerController.file(File(widget.path))..initialize().then((_) { setState(() {}); vc!.setLooping(true); vc!.play(); }); }
  }

  @override
  void dispose() { vc?.dispose(); ctrl.dispose(); songCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white), title: const Text('पब्लिक पोस्ट', style: TextStyle(color: Colors.white)), actions: [
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent), onPressed: () => Navigator.pop(context, {'caption': ctrl.text.trim().isEmpty ? 'NB Tok Global Video 🔥 #NBtok' : ctrl.text.trim(), 'effect': effect, 'song': songCtrl.text.trim().isEmpty ? 'Original Voice 🎤' : songCtrl.text.trim()}), child: const Text('पोस्ट गर्नुहोस्', style: TextStyle(color: Colors.white))),
      ]),
      body: Column(children: [
        Expanded(child: Center(child: ColorFiltered(colorFilter: ColorFilter.matrix(effectsMap[effect]!), child: widget.isVideo ? (vc != null && vc!.value.isInitialized ? AspectRatio(aspectRatio: vc!.value.aspectRatio, child: VideoPlayer(vc!)) : const CircularProgressIndicator()) : Image.file(File(widget.path))))),
        SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 10), children: effectsMap.keys.map((e) => Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(e), selected: effect == e, onSelected: (_) => setState(() => effect = e)))).toList())),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: TextField(controller: songCtrl, style: const TextStyle(color: Colors.pinkAccent), decoration: const InputDecoration(prefixIcon: Icon(Icons.music_note, color: Colors.pinkAccent), hintText: 'गीत वा Original Voice...', hintStyle: TextStyle(color: Colors.grey)))),
        Container(
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.grey[900], borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: ctrl, maxLines: 2, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(border: InputBorder.none, hintText: 'आकर्षक क्याप्सन र #Hashtag लेख्नुहोस्...', hintStyle: TextStyle(color: Colors.grey))),
            Wrap(spacing: 6, children: quickTags.map((tag) => ActionChip(backgroundColor: Colors.white12, label: Text(tag, style: const TextStyle(color: Colors.cyanAccent, fontSize: 12)), onPressed: () => setState(() => ctrl.text = '${ctrl.text} $tag'.trim()))).toList()),
          ]),
        ),
      ]),
    );
  }
}

class PostView extends StatefulWidget {
  final Post post; final bool isFollowing; final VoidCallback onToggleFollow, onUpdate; final Function(String) onUseSound; final VoidCallback? onDelete;
  const PostView({super.key, required this.post, required this.isFollowing, required this.onToggleFollow, required this.onUpdate, required this.onUseSound, this.onDelete});
  @override
  State<PostView> createState() => _PostViewState();
}

class _PostViewState extends State<PostView> with SingleTickerProviderStateMixin {
  VideoPlayerController? c;
  late AnimationController discCtrl;
  final tc = TextEditingController();
  bool slowVideo = false;

  @override
  void initState() {
    super.initState();
    widget.post.views += 1;
    discCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
    if (!widget.post.isImage && !widget.post.isWelcome && widget.post.url.isNotEmpty) {
      Future.delayed(const Duration(seconds: 4), () { if (mounted && (c == null || !c!.value.isInitialized)) setState(() => slowVideo = true); });
      c = VideoPlayerController.networkUrl(Uri.parse(widget.post.url))..initialize().then((_) { if (mounted) { setState(() { slowVideo = false; }); c!.setLooping(true); c!.play(); } });
    }
  }

  @override
  void dispose() { c?.dispose(); discCtrl.dispose(); tc.dispose(); super.dispose(); }

  void openComments() {
    showModalBottomSheet(context: context, backgroundColor: Colors.grey[900], builder: (_) => StatefulBuilder(builder: (_, setM) => Padding(padding: const EdgeInsets.all(12), child: Column(children: [
      Expanded(child: ListView(children: widget.post.comments.map((m) => ListTile(title: Text(m, style: const TextStyle(color: Colors.white)))).toList())),
      Row(children: [
        Expanded(child: TextField(controller: tc, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'कमेन्ट लेख्नुहोस्...', hintStyle: TextStyle(color: Colors.grey)))),
        IconButton(icon: const Icon(Icons.send, color: Colors.pinkAccent), onPressed: () { if (tc.text.trim().isNotEmpty) { setM(() { widget.post.comments.add(tc.text.trim()); tc.clear(); }); setState(() {}); widget.onUpdate(); } }),
      ]),
    ]))));
  }

  @override
  Widget build(BuildContext context) {
    final isOrig = widget.post.songName.contains('Original Voice');
    return Stack(fit: StackFit.expand, children: [
      ColorFiltered(colorFilter: ColorFilter.matrix(effectsMap[widget.post.effect] ?? effectsMap['Normal']!), child: widget.post.isWelcome
          ? Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0F2027), Color(0xFF2C5364)])), child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.public, size: 90, color: Colors.pinkAccent), SizedBox(height: 16), Text('NB Tok Global', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)), Text('तल + थिचेर पहिलो पब्लिक भिडियो हाल्नुहोस्!', style: TextStyle(color: Colors.white70))])))
          : widget.post.isImage ? Center(child: Image.network(widget.post.url, fit: BoxFit.contain)) : (c != null && c!.value.isInitialized ? GestureDetector(onTap: () => setState(() { c!.value.isPlaying ? c!.pause() : c!.play(); }), child: Center(child: AspectRatio(aspectRatio: c!.value.aspectRatio, child: VideoPlayer(c!)))) : Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const CircularProgressIndicator(color: Colors.pinkAccent), if (slowVideo) const Padding(padding: EdgeInsets.only(top: 12), child: Text('Slow / No Internet — भिडियो लोड हुँदैछ...', style: TextStyle(color: Colors.orangeAccent, fontSize: 13)))])))),
      Positioned(bottom: 20, left: 16, right: 80, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(widget.post.user, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(width: 8),
          if (widget.post.user != '@nbtok_official') GestureDetector(onTap: widget.onToggleFollow, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(color: widget.isFollowing ? Colors.white24 : Colors.pinkAccent, borderRadius: BorderRadius.circular(12)), child: Text(widget.isFollowing ? 'Following' : 'Follow', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)))),
        ]),
        const SizedBox(height: 4),
        Text(widget.post.caption, style: const TextStyle(color: Colors.white)),
        const SizedBox(height: 8),
        GestureDetector(onTap: () => widget.onUseSound(widget.post.songName), child: Row(children: [Icon(isOrig ? Icons.mic : Icons.music_note, color: Colors.white, size: 16), const SizedBox(width: 4), Expanded(child: Text(widget.post.songName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13)))])),
      ])),
      Positioned(bottom: 20, right: 12, child: Column(children: [
        IconButton(icon: Icon(Icons.favorite_rounded, color: widget.post.isLiked ? Colors.pinkAccent : Colors.white, size: 34), onPressed: () { setState(() { widget.post.isLiked = !widget.post.isLiked; widget.post.likes += widget.post.isLiked ? 1 : -1; }); widget.onUpdate(); }),
        Text('${widget.post.likes}', style: const TextStyle(color: Colors.white)),
        const SizedBox(height: 8),
        IconButton(icon: const Icon(Icons.comment_rounded, color: Colors.white, size: 32), onPressed: openComments),
        Text('${widget.post.comments.length}', style: const TextStyle(color: Colors.white)),
        const SizedBox(height: 8),
        IconButton(icon: Icon(Icons.bookmark_rounded, color: widget.post.isSaved ? Colors.amber : Colors.white, size: 32), onPressed: () { setState(() { widget.post.isSaved = !widget.post.isSaved; widget.post.saves += widget.post.isSaved ? 1 : -1; }); widget.onUpdate(); }),
        Text('${widget.post.saves}', style: const TextStyle(color: Colors.white)),
        const SizedBox(height: 8),
        IconButton(icon: const Icon(Icons.share_rounded, color: Colors.white, size: 30), onPressed: () => Share.share('NB Tok Global मा हेर्नुहोस्: ${widget.post.caption} ${widget.post.url}')),
        if (widget.onDelete != null) ...[
          const SizedBox(height: 8),
          IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 30), onPressed: widget.onDelete),
        ],
        const SizedBox(height: 14),
        GestureDetector(onTap: () => widget.onUseSound(widget.post.songName), child: RotationTransition(turns: discCtrl, child: Container(width: 46, height: 46, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey[900], border: Border.all(color: Colors.white54, width: 2)), child: Icon(isOrig ? Icons.mic : Icons.music_note, color: Colors.pinkAccent, size: 22)))),
      ])),
    ]);
  }
}
