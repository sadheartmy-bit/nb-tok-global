import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:share_plus/share_plus.dart';
import 'package:image_picker/image_picker.dart';

void main() => runApp(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MainApp(),
    ));

class Post {
  final String user;
  final String url;
  final bool isLocal;
  final bool isImage;
  int stars;
  bool starred;
  List<String> comments;

  Post({
    required this.user,
    required this.url,
    this.isLocal = false,
    this.isImage = false,
    this.stars = 120,
    this.starred = false,
    List<String>? comments,
  }) : comments = comments ?? ['दामी छ NB Tok! 🔥', 'कति राम्रो ❤️'];
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});
  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  int tab = 0;
  String userName = 'NB Tok User';
  String userHandle = '@nbtok_official';
  File? profilePic;
  final picker = ImagePicker();

  final List<Post> posts = [
    Post(
      user: '@nbtok_1',
      url: 'https://googleapis.com',
      stars: 1250,
    ),
    Post(
      user: '@nbtok_2',
      url: 'https://googleapis.com',
      stars: 840,
    ),
    Post(
      user: '@nbtok_3',
      url: 'https://googleapis.com',
      stars: 2100,
    ),
  ];

  Future<void> uploadMedia(bool isVideo) async {
    final XFile? file = isVideo
        ? await picker.pickVideo(source: ImageSource.gallery)
        : await picker.pickImage(source: ImageSource.gallery);
    if (file != null) {
      setState(() {
        posts.insert(
          0,
          Post(
            user: userHandle,
            url: file.path,
            isLocal: true,
            isImage: !isVideo,
            stars: 1,
          ),
        );
        tab = 0;
      });
    }
  }

  void showUploadMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (_) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.videocam, color: Colors.amber),
            title: const Text('भिडियो अपलोड गर्नुहोस्', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              uploadMedia(true);
            },
          ),
          ListTile(
            leading: const Icon(Icons.image, color: Colors.amber),
            title: const Text('फोटो अपलोड गर्नुहोस्', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              uploadMedia(false);
            },
          ),
        ]),
      ),
    );
  }

  Future<void> pickProfilePic() async {
    final XFile? img = await picker.pickImage(source: ImageSource.gallery);
    if (img != null) setState(() => profilePic = File(img.path));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: tab == 0
          ? PageView.builder(
              scrollDirection: Axis.vertical,
              itemCount: posts.length,
              itemBuilder: (_, i) => PostView(post: posts[i]),
            )
          : buildProfile(),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.black,
        selectedItemColor: Colors.amber,
        unselectedItemColor: Colors.white70,
        currentIndex: tab,
        onTap: (i) {
          if (i == 1) {
            showUploadMenu();
          } else {
            setState(() => tab = i == 2 ? 1 : 0);
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'होम'),
          BottomNavigationBarItem(icon: Icon(Icons.add_box, size: 32), label: 'पोस्ट'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'प्रोफाइल'),
        ],
      ),
    );
  }

  Widget buildProfile() {
    final myPosts = posts.where((p) => p.user == userHandle).toList();
    return SafeArea(
      child: Column(children: [
        const SizedBox(height: 25),
        GestureDetector(
          onTap: pickProfilePic,
          child: CircleAvatar(
            radius: 48,
            backgroundColor: Colors.amber,
            backgroundImage: profilePic != null ? FileImage(profilePic!) : null,
            child: profilePic == null ? const Icon(Icons.camera_alt, size: 36, color: Colors.black) : null,
          ),
        ),
        const SizedBox(height: 10),
        Text(userName, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        Text(userHandle, style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 8),
        const Text('प्रोफाइल फोटो फेर्न गोलो आइकनमा थिच्नुहोस्', style: TextStyle(color: Colors.amber, fontSize: 12)),
        const Divider(color: Colors.grey, height: 30),
        Text('मेरा पोस्टहरू (${myPosts.length})', style: const TextStyle(color: Colors.white, fontSize: 16)),
        const SizedBox(height: 10),
        Expanded(
          child: myPosts.isEmpty
              ? const Center(child: Text('अहिलेसम्म कुनै पोस्ट छैन', style: TextStyle(color: Colors.grey)))
              : GridView.builder(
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
                          : const Center(child: Icon(Icons.play_circle_fill, color: Colors.amber, size: 40)),
                    );
                  },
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
  final tc = TextEditingController();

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
    tc.dispose();
    super.dispose();
  }

  void commentBox() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (_) => StatefulBuilder(
        builder: (_, setM) => Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            Expanded(
              child: ListView(
                children: widget.post.comments
                    .map((m) => ListTile(title: Text(m, style: const TextStyle(color: Colors.white))))
                    .toList(),
              ),
            ),
            Wrap(
              spacing: 10,
              children: ['🔥', '❤️', '😂', '⭐', '👏']
                  .map((s) => GestureDetector(
                        onTap: () => tc.text += s,
                        child: Text(s, style: const TextStyle(fontSize: 26)),
                      ))
                  .toList(),
            ),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: tc,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'कमेन्ट लेख्नुहोस्...',
                    hintStyle: TextStyle(color: Colors.grey),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.send, color: Colors.amber),
                onPressed: () {
                  if (tc.text.isNotEmpty) {
                    setM(() {
                      widget.post.comments.add(tc.text);
                      tc.clear();
                    });
                    setState(() {});
                  }
                },
              ),
            ]),
          ]),
        ),
      ),
    );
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
        const Center(child: CircularProgressIndicator(color: Colors.amber)),
      Positioned(
        bottom: 25,
        left: 16,
        child: Text(
          '${widget.post.user}\nNB Tok Global ⭐',
          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      Positioned(
        bottom: 30,
        right: 12,
        child: Column(children: [
          IconButton(
            icon: Icon(Icons.star_rounded, color: widget.post.starred ? Colors.amber : Colors.white, size: 42),
            onPressed: () => setState(() {
              widget.post.starred = !widget.post.starred;
              widget.post.starred ? widget.post.stars++ : widget.post.stars--;
            }),
          ),
          Text('${widget.post.stars}', style: const TextStyle(color: Colors.white)),
          IconButton(
            icon: const Icon(Icons.comment, color: Colors.white, size: 34),
            onPressed: commentBox,
          ),
          Text('${widget.post.comments.length}', style: const TextStyle(color: Colors.white)),
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white, size: 34),
            onPressed: () => Share.share('NB Tok Global हेर्नुहोस्! ${widget.post.url}'),
          ),
        ]),
      ),
    ]);
  }
}
