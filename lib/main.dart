import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MainApp(),
    ));

class Post {
  final String user;
  final String caption;
  final String url;
  final bool isLocal;
  final bool isImage;

  Post({
    required this.user,
    required this.caption,
    required this.url,
    this.isLocal = false,
    this.isImage = false,
  });

  Map<String, dynamic> toJson() => {
        'user': user,
        'caption': caption,
        'url': url,
        'isLocal': isLocal,
        'isImage': isImage,
      };

  factory Post.fromJson(Map<String, dynamic> j) => Post(
        user: j['user'] ?? '@nbtok',
        caption: j['caption'] ?? 'NB Tok Global ⭐',
        url: j['url'] ?? '',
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
  int tab = 0; // 0 = Home, 1 = Profile
  String? profilePicPath;
  final picker = ImagePicker();
  List<Post> posts = [];

  @override
  void initState() {
    super.initState();
    loadSavedData();
  }

  Future<void> loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPic = prefs.getString('profile_pic');
    final savedPosts = prefs.getString('saved_posts');

    setState(() {
      if (savedPic != null && File(savedPic).existsSync()) {
        profilePicPath = savedPic;
      }
      if (savedPosts != null) {
        final List decoded = jsonDecode(savedPosts);
        posts = decoded
            .map((e) => Post.fromJson(e))
            .where((p) => !p.isLocal || File(p.url).existsSync())
            .toList();
      }
      if (posts.isEmpty) {
        posts = [
          Post(
            user: '@nbtok_1',
            caption: 'NB Tok Global ⭐',
            url: 'https://github.io',
          ),
        ];
      }
    });
  }

  Future<void> savePosts() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(posts.map((e) => e.toJson()).toList());
    await prefs.setString('saved_posts', encoded);
  }

  Future<String> savePermanent(XFile xfile, String ext) async {
    final dir = await getApplicationDocumentsDirectory();
    final path = '${dir.path}/nb_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await xfile.saveTo(path);
    return path;
  }

  Future<void> pickMedia(ImageSource source, bool isVideo) async {
    final XFile? file = isVideo
        ? await picker.pickVideo(source: source)
        : await picker.pickImage(source: source, imageQuality: 85);
    if (file == null || !mounted) return;

    final savedPath = await savePermanent(file, isVideo ? 'mp4' : 'jpg');
    if (!mounted) return;

    final Post? created = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PostPreviewScreen(filePath: savedPath, isVideo: isVideo),
      ),
    );

    if (created != null) {
      setState(() {
        posts.insert(0, created);
        tab = 0;
      });
      await savePosts();
    }
  }

  void showCameraOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (_) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.videocam_rounded, color: Colors.redAccent, size: 30),
            title: const Text('क्यामेराबाट भिडियो खिच्नुहोस्', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              pickMedia(ImageSource.camera, true);
            },
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt_rounded, color: Colors.cyanAccent, size: 30),
            title: const Text('क्यामेराबाट फोटो खिच्नुहोस्', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              pickMedia(ImageSource.camera, false);
            },
          ),
        ]),
      ),
    );
  }

  void showGalleryOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (_) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.video_library_rounded, color: Colors.pinkAccent, size: 30),
            title: const Text('ग्यालरीबाट भिडियो छान्नुहोस्', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              pickMedia(ImageSource.gallery, true);
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_rounded, color: Colors.greenAccent, size: 30),
            title: const Text('ग्यालरीबाट फोटो छान्नुहोस्', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              pickMedia(ImageSource.gallery, false);
            },
          ),
        ]),
      ),
    );
  }

  Future<void> setProfilePhoto(ImageSource source) async {
    final XFile? img = await picker.pickImage(source: source, imageQuality: 80);
    if (img != null) {
      final path = await savePermanent(img, 'jpg');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profile_pic', path);
      if (mounted) setState(() => profilePicPath = path);
    }
  }

  void showProfileOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (_) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.camera_alt, color: Colors.cyanAccent),
            title: const Text('क्यामेराबाट फोटो खिच्नुहोस्', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              setProfilePhoto(ImageSource.camera);
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library, color: Colors.greenAccent),
            title: const Text('ग्यालरीबाट फोटो छान्नुहोस्', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              setProfilePhoto(ImageSource.gallery);
            },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: tab == 0
          ? PageView.builder(
              scrollDirection: Axis.vertical,
              itemCount: posts.length,
              itemBuilder: (_, i) => PostView(key: ValueKey(posts[i].url), post: posts[i]),
            )
          : buildProfile(),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.black,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white60,
        currentIndex: tab == 0 ? 0 : 3,
        onTap: (i) {
          if (i == 0) {
            setState(() => tab = 0);
          } else if (i == 1) {
            showCameraOptions();
          } else if (i == 2) {
            showGalleryOptions();
          } else if (i == 3) {
            setState(() => tab = 1);
          }
        },
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'होम'),
          BottomNavigationBarItem(
            icon: Container(
              width: 46,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: const LinearGradient(
                  colors: [Color(0xFF00F2EA), Color(0xFFFF0050)],
                ),
              ),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.videocam_rounded, color: Colors.black, size: 20),
              ),
            ),
            label: 'क्यामेरा',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.add_photo_alternate_rounded, color: Color(0xFF00F2EA), size: 28),
            label: 'अपलोड',
          ),
          const BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'प्रोफाइल'),
        ],
      ),
    );
  }

  Widget buildProfile() {
    final myPosts = posts.where((p) => p.user == '@nbtok_official').toList();
    return SafeArea(
      child: Column(children: [
        const SizedBox(height: 25),
        GestureDetector(
          onTap: showProfileOptions,
          child: Stack(
            alignment: Alignment.bottomRight,
            children: [
              CircleAvatar(
                radius: 50,
                backgroundColor: Colors.grey[800],
                backgroundImage: profilePicPath != null ? FileImage(File(profilePicPath!)) : null,
                child: profilePicPath == null ? const Icon(Icons.person, size: 50, color: Colors.white) : null,
              ),
              const CircleAvatar(
                radius: 16,
                backgroundColor: Color(0xFF00F2EA),
                child: Icon(Icons.camera_alt, size: 18, color: Colors.black),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text('NB Tok User', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const Text('@nbtok_official', style: TextStyle(color: Colors.grey)),
        const Divider(color: Colors.grey, height: 28),
        Text('मेरा पोस्टहरू (${myPosts.length})', style: const TextStyle(color: Colors.white, fontSize: 16)),
        const SizedBox(height: 10),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
            ),
            itemCount: myPosts.length,
            itemBuilder: (_, i) {
              final p = myPosts[i];
              return Container(
                color: Colors.grey[900],
                child: p.isImage
                    ? Image.file(File(p.url), fit: BoxFit.cover)
                    : const Center(child: Icon(Icons.play_circle_fill, color: Color(0xFF00F2EA), size: 40)),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class PostPreviewScreen extends StatefulWidget {
  final String filePath;
  final bool isVideo;
  const PostPreviewScreen({super.key, required this.filePath, required this.isVideo});
  @override
  State<PostPreviewScreen> createState() => _PostPreviewScreenState();
}

class _PostPreviewScreenState extends State<PostPreviewScreen> {
  VideoPlayerController? vc;
  final captionCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.isVideo) {
      vc = VideoPlayerController.file(File(widget.filePath))
        ..initialize().then((_) {
          if (mounted) {
            setState(() {
              vc!.play();
              vc!.setLooping(true);
            });
          }
        });
    }
  }

  @override
  void dispose() {
    vc?.dispose();
    captionCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('नयाँ पोस्ट', style: TextStyle(color: Colors.white)),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF0050)),
              onPressed: () {
                Navigator.pop(
                  context,
                  Post(
                    user: '@nbtok_official',
                    caption: captionCtrl.text.trim().isEmpty ? 'NB Tok Global ⭐' : captionCtrl.text.trim(),
                    url: widget.filePath,
                    isLocal: true,
                    isImage: !widget.isVideo,
                  ),
                );
              },
              child: const Text('POST गर्नुहोस्', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: Center(
            child: widget.isVideo
                ? (vc != null && vc!.value.isInitialized
                    ? AspectRatio(aspectRatio: vc!.value.aspectRatio, child: VideoPlayer(vc!))
                    : const CircularProgressIndicator(color: Color(0xFF00F2EA)))
                : Image.file(File(widget.filePath), fit: BoxFit.contain),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: captionCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'क्याप्सन लेख्नुहोस्...',
              hintStyle: TextStyle(color: Colors.grey),
              filled: true,
              fillColor: Color(0xFF1E1E1E),
              border: OutlineInputBorder(),
            ),
          ),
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
      c = widget.post.isLocal
          ? VideoPlayerController.file(File(widget.post.url))
          : VideoPlayerController.networkUrl(Uri.parse(widget.post.url));
      c!.initialize().then((_) {
        if (mounted) {
          setState(() {
            c!.setVolume(1.0);
            c!.play();
            c!.setLooping(true);
          });
        }
      }).catchError((e) {
        if (mounted) setState(() => err = '$e');
      });
    }
  }

  @override
  void dispose() {
    c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      if (widget.post.isImage)
        Center(child: Image.file(File(widget.post.url), fit: BoxFit.contain))
      else if (err.isNotEmpty)
        Center(child: Text('Error: $err', style: const TextStyle(color: Colors.red)))
      else if (c != null && c!.value.isInitialized)
        GestureDetector(
          onTap: () => setState(() => c!.value.isPlaying ? c!.pause() : c!.play()),
          child: Center(child: AspectRatio(aspectRatio: c!.value.aspectRatio, child: VideoPlayer(c!))),
        )
      else
        const Center(child: CircularProgressIndicator(color: Color(0xFF00F2EA))),
      Positioned(
        bottom: 25,
        left: 16,
        child: Text(
          '${widget.post.user}\n${widget.post.caption}',
          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    ]);
  }
}
