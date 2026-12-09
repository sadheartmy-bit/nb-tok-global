import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:share_plus/share_plus.dart';

void main() => runApp(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Feed(),
    ));

class Feed extends StatelessWidget {
  const Feed({super.key});
  @override
  Widget build(BuildContext context) {
    // यहाँ प्रत्यक्ष .mp4 भिडियो लिङ्कहरू राखिएको छ
    final urls = [
      'https://github.io',
      'https://github.io',
      'https://googleapis.com',
    ];
    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        scrollDirection: Axis.vertical,
        itemCount: urls.length,
        itemBuilder: (_, i) => Player(url: urls[i], idx: i + 1),
      ),
    );
  }
}

class Player extends StatefulWidget {
  final String url;
  final int idx;
  const Player({super.key, required this.url, required this.idx});
  @override
  State<Player> createState() => _PlayerState();
}

class _PlayerState extends State<Player> {
  late VideoPlayerController c;
  bool star = false;
  int stars = 1200;
  String err = '';
  final comments = ['दामी छ NB Tok! 🔥', 'कति राम्रो ❤️'];
  final tc = TextEditingController();

  @override
  void initState() {
    super.initState();
    c = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) {
        if (mounted) {
          setState(() {
            c.setVolume(1.0);
            c.play();
            c.setLooping(true);
          });
        }
      }).catchError((e) {
        if (mounted) setState(() => err = '$e');
      });
  }

  @override
  void dispose() {
    c.dispose();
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
                children: comments
                    .map((m) => ListTile(
                          title: Text(m, style: const TextStyle(color: Colors.white)),
                        ))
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
                      comments.add(tc.text);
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
      if (err.isNotEmpty)
        Center(child: Text('Error: $err', style: const TextStyle(color: Colors.red)))
      else if (c.value.isInitialized)
        GestureDetector(
          onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
          child: Center(
            child: AspectRatio(
              aspectRatio: c.value.aspectRatio,
              child: VideoPlayer(c),
            ),
          ),
        )
      else
        const Center(child: CircularProgressIndicator(color: Colors.amber)),
      Positioned(
        bottom: 30,
        left: 20,
        child: Text(
          '@nbtok_${widget.idx}\nNB Tok Global ⭐',
          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      Positioned(
        bottom: 40,
        right: 15,
        child: Column(children: [
          IconButton(
            icon: Icon(Icons.star_rounded, color: star ? Colors.amber : Colors.white, size: 42),
            onPressed: () => setState(() {
              star = !star;
              star ? stars++ : stars--;
            }),
          ),
          Text('$stars', style: const TextStyle(color: Colors.white)),
          IconButton(
            icon: const Icon(Icons.comment, color: Colors.white, size: 34),
            onPressed: commentBox,
          ),
          Text('${comments.length}', style: const TextStyle(color: Colors.white)),
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white, size: 34),
            onPressed: () => Share.share('NB Tok हेर्नुहोस्! ${widget.url}'),
          ),
        ]),
      ),
    ]);
  }
}
