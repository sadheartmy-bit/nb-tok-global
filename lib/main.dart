import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'search_screen.dart';
import 'full_camera_screen.dart';
import 'extra_features.dart';
import 'comment_sheet.dart';import 'settings_screen.dart';

import 'video_speed_engine.dart';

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
  bool isLiked, isSaved, isReposted;
  List<String> comments;
  List<String> likedBy;

  Post({this.id, required this.user, required this.caption, required this.url, this.effect = 'Normal', this.songName = 'Original Sound 🎤', this.isImage = false, this.isWelcome = false, this.likes = 0, this.saves = 0, this.views = 1, this.isLiked = false, this.isSaved = false, this.isReposted = false, List<String>? comments, List<String>? likedBy}) : comments = comments ?? [], likedBy = likedBy ?? ['@nepal_lover', '@dubai_vlog'];

  factory Post.fromRow(Map<String, dynamic> r) => Post(id: r['id'], user: r['user_name'] ?? '@nbtok_user', caption: r['caption'] ?? 'NB Tok Global', url: r['media_url'] ?? '', effect: r['effect'] ?? 'Normal', songName: r['song_name'] ?? 'Original Sound 🎤', isImage: r['is_image'] ?? false, likes: r['likes'] ?? 0, saves: r['saves'] ?? 0, views: r['views'] ?? 1, isReposted: r['is_reposted'] ?? false, comments: List<String>.from(r['comments'] ?? []), likedBy: r['liked_by'] != null ? List<String>.from(r['liked_by']) : ['@nepal_lover', '@dubai_vlog']);

  Map<String, dynamic> toJson() => {'id': id, 'user_name': user, 'caption': caption, 'media_url': url, 'effect': effect, 'song_name': songName, 'is_image': isImage, 'likes': likes, 'saves': saves, 'views': views, 'is_reposted': isReposted, 'comments': comments, 'liked_by': likedBy};
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});
  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  final sb = Supabase.instance.client;
  int tab = 0, feedType = 1, profileSubTab = 0;
  String? profilePic;
  final picker = ImagePicker();
  List<Post> posts = [];
  List<String> followingUsers = ['@nbtok_official'];
  final List<String> followersUsers = ['@nepal_lover', '@dubai_vlog', '@kathmandu_star', '@pokhara_queen', '@everest_boy'];
  List<String> blockedUsers = [];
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
    blockedUsers = prefs.getStringList('blocked_users') ?? [];
    final cachedJson = prefs.getString('cached_posts_v1');
    if (pic != null && File(pic).existsSync()) profilePic = pic;
    if (cachedJson != null && cachedJson.isNotEmpty) {
      final list = (jsonDecode(cachedJson) as List).map((e) => Post.fromRow(Map<String, dynamic>.from(e))).toList();
      if (list.isNotEmpty && mounted) {
        setState(() { posts = list; loading = false; });
        if (!list[0].isImage && list[0].url.isNotEmpty) FastVideoCache.preloadNext(list[0].url);
      }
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

  Future<void> blockUser(String u) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => blockedUsers.add(u));
    await prefs.setStringList('blocked_users', blockedUsers);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Blocked $u 🚫')));
  }

  Future<void> fetchPublicPosts() async {
    try {
      final res = await sb.from('posts').select().order('id', ascending: false).timeout(const Duration(seconds: 8));
      final list = (res as List).map((e) => Post.fromRow(e)).toList();
      if (mounted) {
        setState(() {
          if (list.isNotEmpty) {
            posts = list;
            saveCache();
            if (list.length > 1 && !list[1].isImage) FastVideoCache.preloadNext(list[1].url);
          } else if (posts.isEmpty) {
            posts = [Post(user: '@nbtok_official', caption: 'Welcome to NB Tok Global! 🌍🔥', url: '', isWelcome: true)];
          }
          loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => loading = false);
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
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Post deleted 🗑️')));
  }

  void confirmDeletePost(Post p) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text('Delete this post?', style: TextStyle(color: Colors.white)),
        content: const Text('This video/photo will be permanently removed.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () { Navigator.pop(context); deletePostInCloud(p); },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
  Future<void> openCameraAndUpload({String? useSong, String? presetEffect, String? presetCaption}) async {
    final camRes = await Navigator.push(context, MaterialPageRoute(builder: (_) => const FullCameraScreen()));
    if (camRes == null || camRes is! Map || !mounted) return;
    final File capturedFile = camRes['file'];
    final bool isVideo = camRes['isVideo'] ?? true;
    final bool isFront = camRes['isFront'] ?? false;
    final String camSound = camRes['sound'] ?? 'Add Sound';
    final String finalInitialSong = useSong ?? (camSound == 'Add Sound' ? 'Original Sound 🎤' : camSound);

    final dir = await getApplicationDocumentsDirectory();
    final localPath = '${dir.path}/temp_${DateTime.now().millisecondsSinceEpoch}.${isVideo ? 'mp4' : 'jpg'}';
    await capturedFile.copy(localPath);
    if (!mounted) return;

    final Map<String, dynamic>? result = await Navigator.push(context, MaterialPageRoute(builder: (_) => PreviewPage(path: localPath, isVideo: isVideo, isFront: isFront, initialSong: finalInitialSong, initialEffect: presetEffect, initialCaption: presetCaption)));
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
        if (progress < 0.92) setStateDlg(() => progress += 0.04);
      });
      try {
        final fileName = 'public_${DateTime.now().millisecondsSinceEpoch}.${isVideo ? 'mp4' : 'jpg'}';
        await sb.storage.from('media').upload(fileName, File(localPath));
        final publicUrl = sb.storage.from('media').getPublicUrl(fileName);
        await sb.from('posts').insert({'user_name': '@nbtok_official', 'caption': result['caption'], 'media_url': publicUrl, 'is_image': !isVideo, 'effect': result['effect'], 'song_name': result['song'], 'likes': 1, 'saves': 0, 'comments': ['Awesome NB Tok! 🔥']});
        progTimer?.cancel();
        setStateDlg(() => progress = 1.0);
        await Future.delayed(const Duration(milliseconds: 300));
        if (mounted) Navigator.pop(context);
        setState(() => tab = 0);
        await fetchPublicPosts();
      } on SocketException catch (_) {
        progTimer?.cancel();
        setStateDlg(() => uploadError = 'No internet connection');
      } catch (e) {
        progTimer?.cancel();
        setStateDlg(() => uploadError = 'Upload failed. Check network.');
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
              Text('Uploading: $pct%', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            ] else ...[
              const Icon(Icons.wifi_off, color: Colors.redAccent, size: 40),
              const SizedBox(height: 8),
              Text(uploadError!, style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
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

  void openTemplatesMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => TemplatesSheet(
        onSelectTemplate: (song, effect, caption) => openCameraAndUpload(useSong: song, presetEffect: effect, presetCaption: caption),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final navIdx = tab == 0 ? 0 : (tab == 1 ? 3 : 4);
    final activePosts = posts.where((p) => !blockedUsers.contains(p.user)).toList();
    final visiblePosts = feedType == 0 ? activePosts.where((p) => followingUsers.contains(p.user)).toList() : activePosts;
    return Scaffold(
      backgroundColor: Colors.black,
      body: tab == 0
          ? Stack(children: [
              loading && visiblePosts.isEmpty
                  ? const Center(child: TikTokProSpinner())
                  : visiblePosts.isEmpty
                      ? const Center(child: Text('No posts from people you follow', style: TextStyle(color: Colors.white70)))
                      : RefreshIndicator(
                          onRefresh: fetchPublicPosts,
                          child: PageView.builder(
                            scrollDirection: Axis.vertical,
                            itemCount: visiblePosts.length,
                            onPageChanged: (idx) {
                              if (idx + 1 < visiblePosts.length && !visiblePosts[idx + 1].isImage) {
                                FastVideoCache.preloadNext(visiblePosts[idx + 1].url);
                              }
                            },
                            itemBuilder: (_, i) => PostView(
                              key: ValueKey('${visiblePosts[i].id}_$i'),
                              post: visiblePosts[i],
                              isFollowing: followingUsers.contains(visiblePosts[i].user),
                              onToggleFollow: () => toggleFollow(visiblePosts[i].user),
                              onUpdate: () => updatePostInCloud(visiblePosts[i]),
                              onUseSound: (song) => openCameraAndUpload(useSong: song),
                              onDuet: (post) => openCameraAndUpload(useSong: 'Duet: ${post.songName}', presetCaption: 'Duet with ${post.user} 🎬 #Duet #NBtok'),
                              onBlockUser: () => blockUser(visiblePosts[i].user),
                              onDelete: visiblePosts[i].user == '@nbtok_official' && !visiblePosts[i].isWelcome ? () => confirmDeletePost(visiblePosts[i]) : null,
                            ),
                          ),
                        ),
              SafeArea(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                IconButton(icon: const Icon(Icons.auto_awesome, color: Colors.amberAccent, size: 26), tooltip: 'Templates', onPressed: openTemplatesMenu),
                Row(children: [
                  GestureDetector(onTap: () => setState(() => feedType = 0), child: Text('Following', style: TextStyle(color: feedType == 0 ? Colors.white : Colors.white60, fontSize: 17, fontWeight: feedType == 0 ? FontWeight.bold : FontWeight.normal))),
                  const Text('  |  ', style: TextStyle(color: Colors.white38)),
                  GestureDetector(onTap: () => setState(() => feedType = 1), child: Text('For You', style: TextStyle(color: feedType == 1 ? Colors.white : Colors.white60, fontSize: 17, fontWeight: feedType == 1 ? FontWeight.bold : FontWeight.normal))),
                ]),
                IconButton(icon: const Icon(Icons.search, color: Colors.white, size: 28), onPressed: openSearchScreen),
              ]))),
            ])
          : (tab == 1 ? buildSavedGrid() : buildProfile()),
      bottomNavigationBar: BottomNavigationBar(type: BottomNavigationBarType.fixed, backgroundColor: Colors.black, selectedItemColor: Colors.white, unselectedItemColor: Colors.white60, currentIndex: navIdx, onTap: (i) { if (i == 0) setState(() => tab = 0); if (i == 1) openSearchScreen(); if (i == 2) openCameraAndUpload(); if (i == 3) setState(() => tab = 1); if (i == 4) setState(() => tab = 2); }, items: [
        const BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
        const BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Discover'),
        BottomNavigationBarItem(icon: Container(width: 46, height: 30, decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), gradient: const LinearGradient(colors: [Colors.cyanAccent, Colors.pinkAccent])), child: Container(margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)), child: const Icon(Icons.add, color: Colors.black))), label: 'Create'),
        const BottomNavigationBarItem(icon: Icon(Icons.bookmark), label: 'Saved'),
        const BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
      ]),
    );
  }

  Widget buildSavedGrid() {
    final savedList = posts.where((p) => p.isSaved).toList();
    return SafeArea(child: Column(children: [
      const SizedBox(height: 16),
      Text('Saved Posts (${savedList.length})', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
      const Divider(color: Colors.grey),
      Expanded(child: savedList.isEmpty ? const Center(child: Text('No saved posts yet', style: TextStyle(color: Colors.grey))) : GridView.builder(padding: const EdgeInsets.all(8), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 4, mainAxisSpacing: 4, childAspectRatio: 0.7), itemCount: savedList.length, itemBuilder: (_, i) => GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black), body: PostView(post: savedList[i], isFollowing: followingUsers.contains(savedList[i].user), onToggleFollow: () => toggleFollow(savedList[i].user), onUpdate: () => updatePostInCloud(savedList[i]), onUseSound: (s) => openCameraAndUpload(useSong: s), onDuet: (p) => openCameraAndUpload(useSong: 'Duet: ${p.songName}'), onBlockUser: () => blockUser(savedList[i].user))))), child: Container(color: Colors.grey[900], child: savedList[i].isImage ? Image.network(savedList[i].url, fit: BoxFit.cover) : const Icon(Icons.play_circle_fill, color: Colors.white, size: 40))))),
    ]));
  }
  Widget buildProfile() {
    final mine = posts.where((p) => p.user == '@nbtok_official').toList();
    final reposted = posts.where((p) => p.isReposted).toList();
    final saved = posts.where((p) => p.isSaved).toList();
    final activeGrid = profileSubTab == 0 ? mine : (profileSubTab == 1 ? reposted : saved);
    final totalDiamonds = mine.fold<int>(0, (sum, p) => sum + p.likes);
    final totalViews = mine.fold<int>(0, (sum, p) => sum + p.views);
    return SafeArea(child: Column(children: [
      const SizedBox(height: 12),
      GestureDetector(
        onTap: () => showModalBottomSheet(context: context, backgroundColor: Colors.grey[900], builder: (_) => SafeArea(child: Wrap(children: [
          ListTile(leading: const Icon(Icons.camera_alt, color: Colors.pinkAccent), title: const Text('Take Photo', style: TextStyle(color: Colors.white)), onTap: () { Navigator.pop(context); changeProfilePic(ImageSource.camera); }),
          ListTile(leading: const Icon(Icons.photo_library, color: Colors.blueAccent), title: const Text('Choose from Gallery', style: TextStyle(color: Colors.white)), onTap: () { Navigator.pop(context); changeProfilePic(ImageSource.gallery); }),
        ]))),
        child: CircleAvatar(radius: 42, backgroundColor: Colors.grey[800], backgroundImage: profilePic != null ? FileImage(File(profilePic!)) : null, child: profilePic == null ? const Icon(Icons.camera_alt, size: 32, color: Colors.white) : null),
      ),
      const SizedBox(height: 6),
      const Text('NB Tok User', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
      const Text('@nbtok_official', style: TextStyle(color: Colors.grey, fontSize: 13)),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FollowListScreen(title: 'Following', users: followingUsers, followingList: followingUsers, onToggleFollow: toggleFollow))), child: _statCol('${followingUsers.length}', 'Following')),
        GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FollowListScreen(title: 'Followers', users: followersUsers, followingList: followingUsers, onToggleFollow: toggleFollow))), child: _statCol('${followersUsers.length}', 'Followers')),
        _statCol('$totalDiamonds 💎', 'Diamonds'),
        _statCol('$totalViews', 'Views'),
      ]),
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: Colors.grey[900], borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.4))),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('💎 Creator Goal: 10,000 Diamonds', style: TextStyle(color: Colors.cyanAccent, fontSize: 12, fontWeight: FontWeight.bold)),
          Text('$totalDiamonds / 10,000', style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ]),
      ),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _profileTabBtn('Posts (${mine.length})', 0),
        _profileTabBtn('Reposts (${reposted.length})', 1),
        _profileTabBtn('Saved (${saved.length})', 2),
      ]),
      const Divider(color: Colors.grey, height: 10),
      Expanded(child: activeGrid.isEmpty ? const Center(child: Text('No posts yet', style: TextStyle(color: Colors.grey))) : GridView.builder(padding: const EdgeInsets.all(8), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 4, mainAxisSpacing: 4, childAspectRatio: 0.7), itemCount: activeGrid.length, itemBuilder: (_, i) => GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black), body: PostView(post: activeGrid[i], isFollowing: followingUsers.contains(activeGrid[i].user), onToggleFollow: () => toggleFollow(activeGrid[i].user), onUpdate: () => updatePostInCloud(activeGrid[i]), onUseSound: (s) => openCameraAndUpload(useSong: s), onDuet: (p) => openCameraAndUpload(useSong: 'Duet: ${p.songName}'), onBlockUser: () => blockUser(activeGrid[i].user), onDelete: activeGrid[i].user == '@nbtok_official' ? () { Navigator.pop(context); confirmDeletePost(activeGrid[i]); } : null)))), child: ColorFiltered(colorFilter: ColorFilter.matrix(effectsMap[activeGrid[i].effect] ?? effectsMap['Normal']!), child: Container(color: Colors.grey[900], child: activeGrid[i].isImage ? Image.network(activeGrid[i].url, fit: BoxFit.cover) : const Icon(Icons.play_circle_fill, color: Colors.white, size: 40)))))),
    ]));
  }

  Widget _profileTabBtn(String label, int idx) => GestureDetector(onTap: () => setState(() => profileSubTab = idx), child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: profileSubTab == idx ? Colors.pinkAccent : Colors.transparent, width: 2))), child: Text(label, style: TextStyle(color: profileSubTab == idx ? Colors.white : Colors.grey, fontWeight: profileSubTab == idx ? FontWeight.bold : FontWeight.normal))));

  Widget _statCol(String val, String label) => Column(children: [Text(val, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)), Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12))]);
}

class PreviewPage extends StatefulWidget {
  final String path; final bool isVideo; final bool isFront; final String? initialSong, initialEffect, initialCaption;
  const PreviewPage({super.key, required this.path, required this.isVideo, this.isFront = false, this.initialSong, this.initialEffect, this.initialCaption});
  @override
  State<PreviewPage> createState() => _PreviewPageState();
}

class _PreviewPageState extends State<PreviewPage> {
  VideoPlayerController? vc;
  late TextEditingController ctrl;
  late TextEditingController songCtrl;
  late String effect;
  final List<String> quickTags = ['#NBtok', '#Nepal', '#Viral', '#Trending', '#FYP'];

  @override
  void initState() {
    super.initState();
    ctrl = TextEditingController(text: widget.initialCaption ?? '');
    songCtrl = TextEditingController(text: widget.initialSong ?? 'Original Sound 🎤');
    effect = effectsMap.containsKey(widget.initialEffect) ? widget.initialEffect! : 'Normal';
    if (widget.isVideo) { vc = VideoPlayerController.file(File(widget.path))..initialize().then((_) { setState(() {}); vc!.setLooping(true); vc!.play(); }); }
  }

  @override
  void dispose() { vc?.dispose(); ctrl.dispose(); songCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final double mirrorAngle = widget.isFront ? math.pi : 0.0;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white), title: const Text('New Post', style: TextStyle(color: Colors.white)), actions: [
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent), onPressed: () => Navigator.pop(context, {'caption': ctrl.text.trim().isEmpty ? 'NB Tok Global Video 🔥 #NBtok' : ctrl.text.trim(), 'effect': effect, 'song': songCtrl.text.trim().isEmpty ? 'Original Sound 🎤' : songCtrl.text.trim()}), child: const Text('Post', style: TextStyle(color: Colors.white))),
      ]),
      body: Column(children: [
        Expanded(child: Center(child: Transform(alignment: Alignment.center, transform: Matrix4.identity()..rotateY(mirrorAngle), child: ColorFiltered(colorFilter: ColorFilter.matrix(effectsMap[effect]!), child: widget.isVideo ? (vc != null && vc!.value.isInitialized ? AspectRatio(aspectRatio: vc!.value.aspectRatio, child: VideoPlayer(vc!)) : const TikTokProSpinner()) : Image.file(File(widget.path), fit: BoxFit.contain))))),
        SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 10), children: effectsMap.keys.map((e) => Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(e), selected: effect == e, onSelected: (_) => setState(() => effect = e)))).toList())),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: TextField(controller: songCtrl, style: const TextStyle(color: Colors.pinkAccent), decoration: const InputDecoration(prefixIcon: Icon(Icons.music_note, color: Colors.pinkAccent), hintText: 'Song or Original Sound...', hintStyle: TextStyle(color: Colors.grey)))),
        Container(
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.grey[900], borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: ctrl, maxLines: 2, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(border: InputBorder.none, hintText: 'Write a caption and #Hashtag...', hintStyle: TextStyle(color: Colors.grey))),
            Wrap(spacing: 6, children: quickTags.map((tag) => ActionChip(backgroundColor: Colors.white12, label: Text(tag, style: const TextStyle(color: Colors.cyanAccent, fontSize: 12)), onPressed: () => setState(() => ctrl.text = '${ctrl.text} $tag'.trim()))).toList()),
          ]),
        ),
      ]),
    );
  }
}
class PostView extends StatefulWidget {
  final Post post; final bool isFollowing; final VoidCallback onToggleFollow, onUpdate, onBlockUser; final Function(String) onUseSound; final Function(Post) onDuet; final VoidCallback? onDelete;
  const PostView({super.key, required this.post, required this.isFollowing, required this.onToggleFollow, required this.onUpdate, required this.onUseSound, required this.onDuet, required this.onBlockUser, this.onDelete});
  @override
  State<PostView> createState() => _PostViewState();
}

class _PostViewState extends State<PostView> with SingleTickerProviderStateMixin {
  VideoPlayerController? c;
  late AnimationController discCtrl;
  bool isBuffering = false;
  bool isPaused = false;

  @override
  void initState() {
    super.initState();
    widget.post.views += 1;
    discCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
    if (!widget.post.isImage && !widget.post.isWelcome && widget.post.url.isNotEmpty) {
      c = FastVideoCache.getController(widget.post.url);
      if (c!.value.isInitialized) {
        c!.setLooping(true);
        c!.play();
      } else {
        isBuffering = true;
        c!.initialize().then((_) {
          if (mounted) {
            setState(() => isBuffering = false);
            c!.setLooping(true);
            c!.play();
          }
        }).catchError((_) {
          if (mounted) setState(() => isBuffering = true);
        });
      }
      c!.addListener(_videoListener);
    }
  }

  void _videoListener() {
    if (!mounted || c == null) return;
    final buff = c!.value.isBuffering;
    if (buff != isBuffering) setState(() => isBuffering = buff);
  }

  @override
  void dispose() {
    c?.removeListener(_videoListener);
    discCtrl.dispose();
    super.dispose();
  }

  void openLikedByList() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Diamonds (${widget.post.likes} 💎)', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            const Divider(color: Colors.white12),
            if (widget.post.likedBy.isEmpty)
              const Padding(padding: EdgeInsets.all(20), child: Text('No Diamonds yet', style: TextStyle(color: Colors.grey)))
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: widget.post.likedBy.length,
                  itemBuilder: (_, i) => ListTile(
                    leading: const CircleAvatar(backgroundColor: Colors.cyanAccent, child: Icon(Icons.diamond, color: Colors.black, size: 18)),
                    title: Text(widget.post.likedBy[i], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    subtitle: const Text('NB Tok Creator', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void openComments() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RichCommentSheet(
        comments: widget.post.comments,
        onAddComment: (entry) {
          setState(() => widget.post.comments.add(entry));
          widget.onUpdate();
        },
      ),
    );
  }

  void openThreeDotMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            const Padding(padding: EdgeInsets.all(14), child: Center(child: Text('Options', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)))),
            ListTile(
              leading: const Icon(Icons.repeat_rounded, color: Colors.greenAccent),
              title: Text(widget.post.isReposted ? 'Remove Repost' : 'Repost 🔁', style: const TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                setState(() => widget.post.isReposted = !widget.post.isReposted);
                widget.onUpdate();
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.post.isReposted ? 'Reposted! 🔁' : 'Repost removed')));
              },
            ),
            ListTile(
              leading: const Icon(Icons.duo, color: Colors.cyanAccent),
              title: const Text('Duet / Use Sound 🎬', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                widget.onDuet(widget.post);
              },
            ),
            ListTile(
              leading: const Icon(Icons.share, color: Colors.white70),
              title: const Text('Share Link 🔗', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Share.share('Watch on NB Tok Global: ${widget.post.caption} ${widget.post.url}');
              },
            ),
            const Divider(color: Colors.white12),
            if (widget.post.user != '@nbtok_official') ...[
              ListTile(
                leading: const Icon(Icons.flag_outlined, color: Colors.orangeAccent),
                title: const Text('Report Post 🚩', style: TextStyle(color: Colors.orangeAccent)),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report submitted. Thank you! 🚩')));
                },
              ),
              ListTile(
                leading: const Icon(Icons.block, color: Colors.redAccent),
                title: Text('Block ${widget.post.user} 🚫', style: const TextStyle(color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(context);
                  widget.onBlockUser();
                },
              ),
            ],
            if (widget.onDelete != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                title: const Text('Delete Post 🗑️', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(context);
                  widget.onDelete!();
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOrig = widget.post.songName.contains('Original Sound');
    return Stack(fit: StackFit.expand, children: [
      ColorFiltered(colorFilter: ColorFilter.matrix(effectsMap[widget.post.effect] ?? effectsMap['Normal']!), child: widget.post.isWelcome
          ? Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0F2027), Color(0xFF2C5364)])), child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.public, size: 90, color: Colors.pinkAccent), SizedBox(height: 16), Text('NB Tok Global', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)), Text('Tap + below to post your first public video!', style: TextStyle(color: Colors.white70))])))
          : widget.post.isImage ? Center(child: Image.network(widget.post.url, fit: BoxFit.contain)) : (c != null && c!.value.isInitialized ? GestureDetector(
              onTap: () {
                setState(() {
                  if (c!.value.isPlaying) { c!.pause(); isPaused = true; }
                  else { c!.play(); isPaused = false; }
                });
              },
              child: Stack(alignment: Alignment.center, children: [
                Center(child: AspectRatio(aspectRatio: c!.value.aspectRatio, child: VideoPlayer(c!))),
                if (isPaused)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 64),
                  ),
              ]),
            ) : const SizedBox.shrink())),
      if (!widget.post.isWelcome)
        TikTokNetIndicator(
          isVideoBuffering: !widget.post.isImage && (c == null || !c!.value.isInitialized || isBuffering),
          onInternetRestored: () {
            if (!widget.post.isImage && widget.post.url.isNotEmpty) {
              setState(() {
                c = FastVideoCache.getController(widget.post.url);
                c!.initialize().then((_) {
                  if (mounted) { setState(() => isBuffering = false); c!.setLooping(true); c!.play(); }
                });
              });
            }
          },
        ),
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
        IconButton(icon: Icon(widget.post.isLiked ? Icons.diamond : Icons.diamond_outlined, color: widget.post.isLiked ? Colors.cyanAccent : Colors.white, size: 32), onPressed: () { setState(() { widget.post.isLiked = !widget.post.isLiked; widget.post.likes += widget.post.isLiked ? 1 : -1; if (widget.post.isLiked) { if (!widget.post.likedBy.contains('@nbtok_official')) widget.post.likedBy.insert(0, '@nbtok_official'); } else { widget.post.likedBy.remove('@nbtok_official'); } }); widget.onUpdate(); }),
        GestureDetector(onTap: openLikedByList, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), child: Text('${widget.post.likes}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold, decoration: TextDecoration.underline)))),
        IconButton(icon: const Icon(Icons.comment_rounded, color: Colors.white, size: 30), onPressed: openComments),
        Text('${widget.post.comments.length}', style: const TextStyle(color: Colors.white, fontSize: 12)),
        IconButton(icon: Icon(widget.post.isSaved ? Icons.bookmark_rounded : Icons.bookmark_outlined, color: widget.post.isSaved ? Colors.amber : Colors.white, size: 30), onPressed: () { setState(() { widget.post.isSaved = !widget.post.isSaved; widget.post.saves += widget.post.isSaved ? 1 : -1; }); widget.onUpdate(); }),
        Text('${widget.post.saves}', style: const TextStyle(color: Colors.white, fontSize: 12)),
        IconButton(icon: const Icon(Icons.more_horiz_rounded, color: Colors.white, size: 32), onPressed: openThreeDotMenu),
        const SizedBox(height: 8),
        GestureDetector(onTap: () => widget.onUseSound(widget.post.songName), child: RotationTransition(turns: discCtrl, child: Container(width: 44, height: 44, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey[900], border: Border.all(color: Colors.white54, width: 2)), child: Icon(isOrig ? Icons.mic : Icons.music_note, color: Colors.pinkAccent, size: 20)))),
      ])),
    ]);
  }
}

