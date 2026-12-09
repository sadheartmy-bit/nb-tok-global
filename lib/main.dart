import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: MainApp()));

const Map<String, List<double>> effectsMap = {
  'Normal': [1.0,0,0,0,0, 0,1.0,0,0,0, 0,0,1.0,0,0, 0,0,0,1.0,0],
  'Warm':   [1.2,0,0,0,15, 0,1.05,0,0,5, 0,0,0.85,0,0, 0,0,0,1,0],
  'Cool':   [0.85,0,0,0,0, 0,1.0,0,0,5, 0,0,1.25,0,15, 0,0,0,1,0],
  'B&W':    [0.33,0.59,0.11,0,0, 0.33,0.59,0.11,0,0, 0.33,0.59,0.11,0,0, 0,0,0,1,0],
  'Vivid':  [1.3,0,0,0,0, 0,1.3,0,0,0, 0,0,1.3,0,0, 0,0,0,1,0],
  'Vintage':[0.9,0.4,0.2,0,0, 0.2,0.8,0.2,0,0, 0.1,0.3,0.6,0,0, 0,0,0,1,0],
};

class Post {
  final String user, caption, url, effect;
  final bool isLocal, isImage;
  Post({required this.user, required this.caption, required this.url, this.effect = 'Normal', this.isLocal = false, this.isImage = false});

  Map<String, dynamic> toJson() => {'user': user, 'caption': caption, 'url': url, 'effect': effect, 'isLocal': isLocal, 'isImage': isImage};
  factory Post.fromJson(Map<String, dynamic> j) => Post(
        user: j['user'] ?? '@nbtok',
        caption: j['caption'] ?? 'NB Tok Global ⭐',
        url: j['url'] ?? '',
        effect: j['effect'] ?? 'Normal',
        isLocal: j['isLocal'] ?? false,
        isImage: j['isImage'] ?? false,
      );
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});
  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  int tab = 0;
  String? profilePic;
  final picker = ImagePicker();
  List<Post> posts = [];

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final pic = prefs.getString('profile_pic');
    final raw = prefs.getString('saved_posts');
    setState(() {
      if (pic != null && File(pic).existsSync()) profilePic = pic;
      if (raw != null) {
        posts = (jsonDecode(raw) as List).map((e) => Post.fromJson(e)).where((p) => !p.isLocal || File(p.url).existsSync()).toList();
      }
      if (posts.isEmpty) {
        posts = [Post(user: '@nbtok_1', caption: 'NB Tok Global ⭐', url: 'https://github.io')];
      }
    });
  }

  Future<void> savePosts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_posts', jsonEncode(posts.map((e) => e.toJson()).toList()));
  }

  Future<String> saveFile(XFile f, String ext) async {
    final dir = await getApplicationDocumentsDirectory();
    final p = '${dir.path}/nb_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await f.saveTo(p);
    return p;
  }

  Future<void> pickMedia(ImageSource src, bool isVideo) async {
    final XFile? f = isVideo ? await picker.pickVideo(source: src) : await picker.pickImage(source: src, imageQuality: 85);
    if (f == null || !mounted) return;
    final path = await saveFile(f, isVideo ? 'mp4' : 'jpg');
    if (!mounted) return;
    final Post? created = await Navigator.push(context, MaterialPageRoute(builder: (_) => PreviewPage(path: path, isVideo: isVideo)));
    if (created != null) {
      setState(() {
        posts.insert(0, created);
        tab = 0;
      });
      await savePosts();
    }
  }

  void openCameraChoice() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (_) => SafeArea(
        child: Wrap(children: [
          ListTile(leading: const Icon(Icons.videocam, color: Colors.redAccent), title: const Text('भिडियो खिच्नुहोस् (Camera)', style: TextStyle(color: Colors.white)), onTap: () { Navigator.pop(context); pickMedia(ImageSource.camera, true); }),
          ListTile(leading: const Icon(Icons.camera_alt, color: Colors.cyanAccent), title: const Text('फोटो खिच्नुहोस् (Camera)', style: TextStyle(color: Colors.white)), onTap: () { Navigator.pop(context); pickMedia(ImageSource.camera, false); }),
        ]),
      ),
    );
  }

  void openGalleryChoice() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (_) => SafeArea(
        child: Wrap(children: [
          ListTile(leading: const Icon(Icons.video_library, color: Colors.pinkAccent), title: const Text('ग्यालरीबाट भिडियो छान्नुहोस्', style: TextStyle(color: Colors.white)), onTap: () { Navigator.pop(context); pickMedia(ImageSource.gallery, true); }),
          ListTile(leading: const Icon(Icons.photo_library, color: Colors.greenAccent), title: const Text('ग्यालरीबाट फोटो छान्नुहोस्', style: TextStyle(color: Colors.white)), onTap: () { Navigator.pop(context); pickMedia(ImageSource.gallery, false); }),
        ]),
      ),
    );
  }

  Future<void> changeProfilePic(ImageSource src) async {
    final XFile? img = await picker.pickImage(source: src, imageQuality: 80);
    if (img != null) {
      final path = await saveFile(img, 'jpg');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profile_pic', path);
      if (mounted) setState(() => profilePic = path);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: tab == 0
          ? PageView.builder(scrollDirection: Axis.vertical, itemCount: posts.length, itemBuilder: (_, i) => PostView(key: ValueKey(posts[i].url), post: posts[i]))
          : buildProfile(),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.black,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white60,
        currentIndex: tab == 0 ? 0 : 3,
        onTap: (i) {
          if (i == 0) setState(() => tab = 0);
          if (i == 1) openCameraChoice();
          if (i == 2) openGalleryChoice();
          if (i == 3) setState(() => tab = 1);
        },
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'होम'),
          BottomNavigationBarItem(
            icon: Container(
              width: 46, height: 30,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), gradient: const LinearGradient(colors: [Color(0xFF00F2EA), Color(0xFFFF0050)])),
              child: Container(margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.videocam_rounded, color: Colors.black, size: 20)),
            ),
            label: 'क्यामेरा',
          ),
          const BottomNavigationBarItem(icon: Icon(Icons.photo_library_rounded, color: Color(0xFF00F2EA), size: 28), label: 'अपलोड'),
          const BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'प्रोफाइल'),
        ],
      ),
    );
  }

  Widget buildProfile() {
    final mine = posts.where((p) => p.user == '@nbtok_official').toList();
    return SafeArea(
      child: Column(children: [
        const SizedBox(height: 25),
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
            radius: 50,
            backgroundColor: Colors.grey[800],
            backgroundImage: profilePic != null ? FileImage(File(profilePic!)) : null,
            child: profilePic == null ? const Icon(Icons.camera_alt, size: 36, color: Colors.white) : null,
          ),
        ),
        const SizedBox(height: 10),
        const Text('NB Tok User', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const Text('@nbtok_official', style: TextStyle(color: Colors.grey)),
        const Divider(color: Colors.grey, height: 28),
        Text('मेरा पोस्टहरू (${mine.length})', style: const TextStyle(color: Colors.white, fontSize: 16)),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 4, mainAxisSpacing: 4),
            itemCount: mine.length,
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white)), body: PostView(post: mine[i])))),
              child: ColorFiltered(
                colorFilter: ColorFilter.matrix(effectsMap[mine[i].effect] ?? effectsMap['Normal']!),
                child: Container(
                  color: Colors.grey[900],
                  child: mine[i].isImage ? Image.file(File(mine[i].url), fit: BoxFit.cover) : const Center(child: Icon(Icons.play_circle_fill, color: Color(0xFF00F2EA), size: 42)),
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
  const PreviewPage({super.key, required this.path, required this.isVideo});
  @override
  State<PreviewPage> createState() => _PreviewPageState();
}

class _PreviewPageState extends State<PreviewPage> {
  VideoPlayerController? vc;
  final ctrl = TextEditingController();
  String effect = 'Normal';

  @override
  void initState() {
    super.initState();
    if (widget.isVideo) {
      vc = VideoPlayerController.file(File(widget.path))..initialize().then((_) { if (mounted) setState(() { vc!.play(); vc!.setLooping(true); }); });
    }
  }

  @override
  void dispose() { vc?.dispose(); ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('इफेक्ट र पोस्ट', style: TextStyle(color: Colors.white)),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF0050)),
            onPressed: () => Navigator.pop(context, Post(user: '@nbtok_official', caption: ctrl.text.trim().isEmpty ? 'NB Tok Global ⭐' : ctrl.text.trim(), url: widget.path, effect: effect, isLocal: true, isImage: !widget.isVideo)),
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
          height: 50,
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
          padding: const EdgeInsets.all(12),
          child: TextField(controller: ctrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'क्याप्सन...', hintStyle: TextStyle(color: Colors.grey), filled: true, fillColor: Color(0xFF1E1E1E))),
        ),
      ]),
    );
  }
}

class PostView extends StatefulWidget {
  final Post post;
  const PostView({super.key, required this.post});
  @override
  State<PostView> createState() => _PostViewState();
}

class _PostViewState extends State<PostView> {
  VideoPlayerController? c;
  String err = '';

  @override
  void initState() {
    super.initState();
    if (!widget.post.isImage) {
      c = widget.post.isLocal ? VideoPlayerController.file(File(widget.post.url)) : VideoPlayerController.networkUrl(Uri.parse(widget.post.url));
      c!.initialize().then((_) { if (mounted) setState(() { c!.play(); c!.setLooping(true); }); }).catchError((e) { if (mounted) setState(() => err = '$e'); });
    }
  }

  @override
  void dispose() { c?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      ColorFiltered(
        colorFilter: ColorFilter.matrix(effectsMap[widget.post.effect] ?? effectsMap['Normal']!),
        child: widget.post.isImage
            ? Center(child: Image.file(File(widget.post.url)))
            : err.isNotEmpty
                ? Center(child: Text('Error: $err', style: const TextStyle(color: Colors.red)))
                : (c != null && c!.value.isInitialized ? GestureDetector(onTap: () => setState(() => c!.value.isPlaying ? c!.pause() : c!.play()), child: Center(child: AspectRatio(aspectRatio: c!.value.aspectRatio, child: VideoPlayer(c!)))) : const Center(child: CircularProgressIndicator(color: Color(0xFF00F2EA)))),
      ),
      Positioned(bottom: 25, left: 16, child: Text('${widget.post.user}\n${widget.post.caption}', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))),
    ]);
  }
}
