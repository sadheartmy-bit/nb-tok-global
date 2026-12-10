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
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _peopleController = TextEditingController();
  final _supabase = Supabase.instance.client;
  final AudioPlayer _audioPlayer = AudioPlayer();

  List<Map<String, dynamic>> _users = [];
  List<dynamic> _songs = [];
  List<Map<String, dynamic>> _favoriteSongs = [];
  bool _isLoading = false;
  String _selectedTab = 'All';
  String? _playingUrl;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _loadTrendingDefault();
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() { _isPlaying = false; _playingUrl = null; });
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _searchController.dispose();
    _peopleController.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('favorite_songs_v1');
    if (raw != null && raw.isNotEmpty && mounted) {
      setState(() {
        _favoriteSongs = List<Map<String, dynamic>>.from(jsonDecode(raw));
      });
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
        const SnackBar(content: Text('यो गीतको अडियो प्रीभ्यू उपलब्ध छैन')),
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
      _searchGlobalSongs('Nepali Hindi Trending Songs'),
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
      'limit': '25',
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
  void _onSearchChanged(String value) async {
    setState(() => _isLoading = true);
    await Future.wait([
      _searchUsers(value),
      _searchGlobalSongs(value),
    ]);
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final displayedSongs = _selectedTab == 'Favorites' ? _favoriteSongs : _songs;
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
            controller: _searchController,
            onChanged: _onSearchChanged,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: InputDecoration(
              hintText: 'गीत वा कलाकार खोज्नुहोस् 🎵...',
              hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
              prefixIcon: const Icon(Icons.search, color: Colors.white70),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.white54, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        _loadTrendingDefault();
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Songs', 'Favorites', 'Users'].map((tab) {
                final active = _selectedTab == tab;
                final label = tab == 'All'
                    ? 'सबै'
                    : (tab == 'Songs'
                        ? 'गीतहरू 🎵'
                        : (tab == 'Favorites'
                            ? 'Favorites ❤️ (${_favoriteSongs.length})'
                            : 'मानिसहरू 👤'));
                return GestureDetector(
                  onTap: () => setState(() => _selectedTab = tab),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: active ? Colors.pinkAccent : Colors.transparent,
                          width: 2.5,
                        ),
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
          ),
          const Divider(color: Colors.white12, height: 1),
          if (_selectedTab == 'Users')
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white24),
                ),
                child: TextField(
                  controller: _peopleController,
                  onChanged: (val) => _searchUsers(val),
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'मान्छे खोज्नुहोस् (नाम वा @username)...',
                    hintStyle: TextStyle(color: Colors.grey, fontSize: 13),
                    prefixIcon: Icon(Icons.person_search, color: Colors.cyanAccent, size: 20),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.pinkAccent))
                : ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      if ((_selectedTab == 'All' || _selectedTab == 'Users') && _users.isNotEmpty) ...[
                        const Text('प्रयोगकर्ताहरू (People)',
                            style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        ..._users.map((user) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: Colors.pinkAccent,
                                backgroundImage: user['avatar_url'] != null
                                    ? NetworkImage(user['avatar_url'])
                                    : null,
                                child: user['avatar_url'] == null
                                    ? const Icon(Icons.person, color: Colors.white)
                                    : null,
                              ),
                              title: Text(user['full_name'] ?? 'NB Tok User',
                                  style: const TextStyle(color: Colors.white)),
                              subtitle: Text('@${user['username'] ?? 'user'}',
                                  style: const TextStyle(color: Colors.grey)),
                              trailing: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.pinkAccent,
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                ),
                                onPressed: () {},
                                child: const Text('हेर्नुहोस्', style: TextStyle(color: Colors.white)),
                              ),
                            )),
                        const SizedBox(height: 16),
                      ],
                      if (_selectedTab != 'Users') ...[
                        Text(
                          _selectedTab == 'Favorites'
                              ? 'तपाईंको मनपर्ने गीतहरू ❤️'
                              : 'गीतमा टच गरेर सुन्नुहोस् 🎧',
                          style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        if (displayedSongs.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 30),
                            child: Center(
                              child: Text('कुनै गीत भेटिएन', style: TextStyle(color: Colors.grey)),
                            ),
                          ),
                        ...displayedSongs.map((song) {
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
                                    errorBuilder: (_, __, ___) =>
                                        const Icon(Icons.music_note, color: Colors.white, size: 40),
                                  ),
                                ),
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: Colors.black45,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    isThisPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
                                    color: isThisPlaying ? Colors.pinkAccent : Colors.white,
                                    size: 30,
                                  ),
                                ),
                              ],
                            ),
                            title: Text(
                              song['trackName'] ?? 'Unknown Song',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isThisPlaying ? Colors.pinkAccent : Colors.white,
                                fontWeight: isThisPlaying ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            subtitle: Text(
                              song['artistName'] ?? 'Unknown Artist',
                              maxLines: 1,
                              style: const TextStyle(color: Colors.grey),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    _isFav(song) ? Icons.favorite : Icons.favorite_border,
                                    color: _isFav(song) ? Colors.pinkAccent : Colors.white70,
                                  ),
                                  onPressed: () => _toggleFavorite(song),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: Colors.pinkAccent),
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                  ),
                                  icon: const Icon(Icons.videocam, size: 15, color: Colors.pinkAccent),
                                  label: const Text('Use', style: TextStyle(color: Colors.pinkAccent)),
                                  onPressed: () async {
                                    await _audioPlayer.stop();
                                    if (context.mounted) Navigator.pop(context, song);
                                  },
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
