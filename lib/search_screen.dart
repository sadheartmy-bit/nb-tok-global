import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _songController = TextEditingController();
  final TextEditingController _peopleController = TextEditingController();
  final _supabase = Supabase.instance.client;
  final AudioPlayer _audioPlayer = AudioPlayer();

  List<Map<String, dynamic>> _users = [];
  List<dynamic> _songs = [];
  List<Map<String, dynamic>> _favoriteSongs = [];
  bool _isLoading = false;
  String _selectedTab = 'Songs';
  String? _playingUrl;
  bool _isPlaying = false;

  final List<Map<String, String>> _quickCategories = [
    {'label': '🔥 Trending', 'query': 'Viral Trending Hits'},
    {'label': '😂 Laugh & Funny FX', 'query': 'Funny Laughing Sound Effects'},
    {'label': '🇳🇵 Nepali Hits', 'query': 'Nepali Trending Songs'},
    {'label': '🇮🇳 Hindi Viral', 'query': 'Bollywood Trending Hits'},
    {'label': '🌍 English Pop', 'query': 'Top Global Pop Hits'},
    {'label': '🎬 Dramatic FX', 'query': 'Epic Cinematic Sound Effects'},
  ];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _loadTrendingDefault();
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _playingUrl = null;
        });
      }
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _songController.dispose();
    _peopleController.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('favorite_songs_v1');
    if (raw != null && raw.isNotEmpty && mounted) {
      setState(() => _favoriteSongs = List<Map<String, dynamic>>.from(jsonDecode(raw)));
    }
  }

  Future<void> _toggleFavorite(dynamic song) async {
    final prefs = await SharedPreferences.getInstance();
    final mapSong = Map<String, dynamic>.from(song);
    final id = mapSong['trackId'] ?? mapSong['trackName'];
    final exists = _favoriteSongs.any((s) => (s['trackId'] ?? s['trackName']) == id);
    setState(() {
      if (exists) {
        _favoriteSongs.removeWhere((s) => (s['trackId'] ?? s['trackName']) == id);
      } else {
        _favoriteSongs.insert(0, mapSong);
      }
    });
    await prefs.setString('favorite_songs_v1', jsonEncode(_favoriteSongs));
  }

  bool _isFav(dynamic song) {
    final id = song['trackId'] ?? song['trackName'];
    return _favoriteSongs.any((s) => (s['trackId'] ?? s['trackName']) == id);
  }

  Future<void> _togglePlaySong(dynamic song) async {
    final previewUrl = song['previewUrl'];
    if (previewUrl == null || previewUrl.toString().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Audio preview not available for this track')),
      );
      return;
    }
    if (_playingUrl == previewUrl && _isPlaying) {
      await _audioPlayer.pause();
      setState(() => _isPlaying = false);
    } else {
      await _audioPlayer.stop();
      await _audioPlayer.play(UrlSource(previewUrl));
      setState(() {
        _playingUrl = previewUrl;
        _isPlaying = true;
      });
    }
  }

  Future<void> _loadTrendingDefault() async {
    setState(() => _isLoading = true);
    await Future.wait([
      _searchUsers(''),
      _searchGlobalSongs('Nepali Hindi English Trending Songs'),
    ]);
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _searchUsers(String query) async {
    try {
      final response = query.trim().isEmpty
          ? await _supabase.from('profiles').select().limit(15)
          : await _supabase
              .from('profiles')
              .select()
              .or('username.ilike.%$query%,full_name.ilike.%$query%')
              .limit(20);
      if (mounted) {
        setState(() => _users = List<Map<String, dynamic>>.from(response));
      }
    } catch (e) {
      debugPrint('User search error: $e');
    }
  }

  Future<void> _searchGlobalSongs(String query) async {
    final searchTerm = query.trim().isEmpty ? 'Trending Hits' : query.trim();
    final host = ['itunes', 'apple', 'com'].join('.');
    final url = Uri.https(host, '/search', {
      'term': searchTerm,
      'media': 'music',
      'limit': '30',
    });
    try {
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (mounted) setState(() => _songs = data['results'] ?? []);
      }
    } catch (e) {
      debugPrint('Song search error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayedSongs = _selectedTab == 'Favorites' ? _favoriteSongs : _songs;
    final isPeopleTab = _selectedTab == 'Users';
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        titleSpacing: 8,
        title: Container(
          height: 42,
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(25),
          ),
          child: TextField(
            controller: isPeopleTab ? _peopleController : _songController,
            onChanged: (val) async {
              setState(() => _isLoading = true);
              if (isPeopleTab) {
                await _searchUsers(val);
              } else {
                await _searchGlobalSongs(val);
              }
              if (mounted) setState(() => _isLoading = false);
            },
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: InputDecoration(
              hintText: isPeopleTab ? 'Search people by name or @username...' : 'Search songs, artists, or funny effects...',
              hintStyle: TextStyle(color: Colors.grey[500], fontSize: 13),
              prefixIcon: Icon(isPeopleTab ? Icons.person_search : Icons.music_note, color: Colors.pinkAccent),
              suffixIcon: (isPeopleTab ? _peopleController.text : _songController.text).isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.white54, size: 18),
                      onPressed: () {
                        if (isPeopleTab) {
                          _peopleController.clear();
                          _searchUsers('');
                        } else {
                          _songController.clear();
                          _searchGlobalSongs('Nepali Hindi English Trending Songs');
                        }
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: ['Songs', 'Favorites', 'Users'].map((tab) {
              final active = _selectedTab == tab;
              final label = tab == 'Songs'
                  ? 'Sounds 🎵'
                  : (tab == 'Favorites' ? 'Favorites ❤️ (${_favoriteSongs.length})' : 'People 👤');
              return GestureDetector(
                onTap: () => setState(() => _selectedTab = tab),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: active ? Colors.pinkAccent : Colors.transparent, width: 2.5),
                    ),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: active ? Colors.white : Colors.grey,
                      fontWeight: active ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          if (_selectedTab == 'Songs')
            SizedBox(
              height: 44,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                itemCount: _quickCategories.length,
                itemBuilder: (_, idx) {
                  final cat = _quickCategories[idx];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      backgroundColor: Colors.grey[900],
                      side: const BorderSide(color: Colors.white12),
                      label: Text(cat['label']!, style: const TextStyle(color: Colors.white, fontSize: 12)),
                      onPressed: () async {
                        _songController.text = cat['query']!;
                        setState(() => _isLoading = true);
                        await _searchGlobalSongs(cat['query']!);
                        if (mounted) setState(() => _isLoading = false);
                      },
                    ),
                  );
                },
              ),
            ),
          const Divider(color: Colors.white12, height: 1),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.pinkAccent))
                : isPeopleTab
                    ? (_users.isEmpty
                        ? const Center(child: Text('No users found', style: TextStyle(color: Colors.grey)))
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _users.length,
                            itemBuilder: (_, i) {
                              final user = _users[i];
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CircleAvatar(
                                  backgroundColor: Colors.pinkAccent,
                                  backgroundImage: user['avatar_url'] != null ? NetworkImage(user['avatar_url']) : null,
                                  child: user['avatar_url'] == null ? const Icon(Icons.person, color: Colors.white) : null,
                                ),
                                title: Text(user['full_name'] ?? 'NB Tok User', style: const TextStyle(color: Colors.white)),
                                subtitle: Text('@${user['username'] ?? 'user'}', style: const TextStyle(color: Colors.grey)),
                                trailing: ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent),
                                  onPressed: () {},
                                  child: const Text('Profile', style: TextStyle(color: Colors.white)),
                                ),
                              );
                            },
                          ))
                    : (displayedSongs.isEmpty
                        ? const Center(child: Text('No sounds found', style: TextStyle(color: Colors.grey)))
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: displayedSongs.length,
                            itemBuilder: (_, i) {
                              final song = displayedSongs[i];
                              final isThisPlaying = _playingUrl == song['previewUrl'] && _isPlaying;
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                onTap: () => _togglePlaySong(song),
                                leading: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        song['artworkUrl100'] ?? '',
                                        width: 52,
                                        height: 52,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => const Icon(Icons.music_note, color: Colors.white, size: 40),
                                      ),
                                    ),
                                    Container(
                                      width: 52,
                                      height: 52,
                                      decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(8)),
                                      child: Icon(
                                        isThisPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
                                        color: isThisPlaying ? Colors.pinkAccent : Colors.white,
                                        size: 30,
                                      ),
                                    ),
                                  ],
                                ),
                                title: Text(
                                  song['trackName'] ?? 'Unknown Sound',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isThisPlaying ? Colors.pinkAccent : Colors.white,
                                    fontWeight: isThisPlaying ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                                subtitle: Text(song['artistName'] ?? 'Sound Effect', maxLines: 1, style: const TextStyle(color: Colors.grey)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(_isFav(song) ? Icons.favorite : Icons.favorite_border, color: _isFav(song) ? Colors.pinkAccent : Colors.white70),
                                      onPressed: () => _toggleFavorite(song),
                                    ),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.pinkAccent), padding: const EdgeInsets.symmetric(horizontal: 10)),
                                      icon: const Icon(Icons.check_circle_outline, size: 15, color: Colors.pinkAccent),
                                      label: const Text('Use', style: TextStyle(color: Colors.pinkAccent)),
                                      onPressed: () async {
                                        await _audioPlayer.stop();
                                        if (context.mounted) Navigator.pop(context, song);
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                          )),
          ),
        ],
      ),
    );
  }
}
